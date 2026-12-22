import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:api_client/api_client.dart';
import 'package:api_contract/api_contract.dart';
import 'package:api_mapping/api_mapping.dart';
import 'package:domain/domain.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'database.dart' hide ReviewDraft;

/// Android's local source of truth. HTTP responses are committed to SQLite
/// before any screen can observe them. All queries are scoped to one identity.
final class OfflineReviewRepository implements OfflineReviewStore {
  OfflineReviewRepository({
    required this.database,
    required this.api,
    required this.viewer,
    this.autoSync = true,
    DateTime Function()? clock,
    String Function()? newId,
  }) : _clock = clock ?? DateTime.now,
       _newId = newId ?? const Uuid().v4 {
    _ready = _initialize();
    if (autoSync) {
      _timer = Timer.periodic(const Duration(seconds: 15), (_) => _triggerSync());
      _triggerSync();
    }
  }

  final OfflineDatabase database;
  final ReviewApi api;
  final ReviewViewer viewer;
  final bool autoSync;
  final DateTime Function() _clock;
  final String Function() _newId;
  late final Future<void> _ready;
  Timer? _timer;
  Future<void>? _syncing;
  var _stopped = false;
  var _authenticationPaused = false;

  String get userScope => viewer.id?.value ?? 'guest';
  bool get _canWrite => viewer.id != null && canSubmitReview(viewer.role) && !_stopped && !_authenticationPaused;

  void _triggerSync() {
    // A failed database open remains visible to load/watch consumers. A
    // background probe must not report the same failure as an uncaught error.
    unawaited(sync().catchError((Object error, StackTrace stackTrace) {}));
  }

  Future<void> _initialize() async {
    await database
        .into(database.syncMetadata)
        .insertOnConflictUpdate(
          SyncMetadataCompanion.insert(
            scope: userScope,
            phase: const Value('offline'),
            message: const Value('Prikazani su podaci sa uređaja. Veza se proverava pri osvežavanju.'),
          ),
        );
    await database.transaction(() async {
      final operations = await _pendingQuery().get();
      for (final operation in operations) {
        await _restoreOptimistic(operation);
      }
    });
  }

  SimpleSelectStatement<$CachedReviewsTable, CachedReview> _reviewQuery() =>
      database.select(database.cachedReviews)..where((row) => row.scope.equals(userScope));

  SimpleSelectStatement<$PendingOperationsTable, PendingOperation> _pendingQuery() =>
      database.select(database.pendingOperations)
        ..where((row) => row.scope.equals(userScope))
        ..orderBy([(row) => OrderingTerm.asc(row.sequence)]);

  @override
  Future<List<Review>> loadReviews() async {
    await _ready;
    return _visibleReviews(await _reviewQuery().get());
  }

  List<Review> _visibleReviews(List<CachedReview> rows) {
    final reviews = rows
        .map((row) => reviewFromJson(_json(row.displayJson)))
        .where((review) => canViewReview(review, viewer.id, viewer.role))
        .toList();
    reviews.sort((left, right) => right.submittedAt.compareTo(left.submittedAt));
    return List.unmodifiable(reviews);
  }

  @override
  Stream<List<Review>> watchReviews() async* {
    await _ready;
    yield* _reviewQuery().watch().map(_visibleReviews);
  }

  @override
  Stream<Review?> watchReview(ReviewId id) => watchReviews().map((reviews) {
    for (final review in reviews) {
      if (review.id == id) return review;
    }
    return null;
  });

  @override
  Stream<Set<String>> watchFavoriteIds() async* {
    await _ready;
    final query = database.select(database.cachedFavorites)
      ..where((row) => row.scope.equals(userScope) & row.selected.equals(true));
    yield* query.watch().map((rows) => Set.unmodifiable(rows.map((row) => row.deviceId)));
  }

  @override
  Stream<ReviewSyncState> watchSyncState() async* {
    await _ready;
    // readsFrom makes outbox and durable inbox changes invalidate this query,
    // even if no metadata field changed in the same transaction.
    yield* database
        .customSelect(
          'SELECT * FROM sync_metadata WHERE scope = ?',
          variables: [Variable.withString(userScope)],
          readsFrom: {database.syncMetadata, database.pendingOperations, database.rejectedOperations},
        )
        .watch()
        .asyncMap((rows) async {
          final metadata = rows.firstOrNull;
          final pending = await _pendingQuery().get();
          final rejectedQuery = database.select(database.rejectedOperations)
            ..where((row) => row.scope.equals(userScope))
            ..orderBy([(row) => OrderingTerm.desc(row.rejectedAt)]);
          final rejected = await rejectedQuery.get();
          return ReviewSyncState(
            phase: ReviewSyncPhase.values.byName(metadata?.read<String>('phase') ?? 'idle'),
            lastRefresh: metadata?.readNullable<DateTime>('last_refresh')?.toUtc(),
            message: metadata?.readNullable<String>('message'),
            pending: List.unmodifiable(
              pending.map(
                (row) => PendingReviewOperation(
                  operationId: row.operationId,
                  entityId: row.entityId,
                  kind: row.kind,
                  attempts: row.attempts,
                  createdAt: row.createdAt.toUtc(),
                  nextAttemptAt: row.nextAttemptAt?.toUtc(),
                ),
              ),
            ),
            rejected: List.unmodifiable(
              rejected.map(
                (row) => RejectedReviewOperation(
                  operationId: row.operationId,
                  entityId: row.entityId,
                  kind: row.kind,
                  message: row.message,
                  rejectedAt: row.rejectedAt.toUtc(),
                  originalPayload: _json(row.originalPayload),
                ),
              ),
            ),
          );
        });
  }

  @override
  Future<Result<Review>> addReview(Review review) async {
    await _ready;
    if (!_canWrite || review.authorId != viewer.id) return const Failure(ForbiddenReviewAction());
    final validated = createPendingReview(
      id: ReviewId(_newId()),
      deviceId: review.deviceId,
      authorId: viewer.id!,
      title: review.title.value,
      body: review.body.value,
      rating: review.rating.value,
      submittedAt: _clock(),
    );
    if (validated case Failure<Review>()) return validated;
    final optimistic = validated.valueOrNull!;
    final enqueueError = await _enqueue(
      kind: 'createReview',
      entityId: optimistic.id.value,
      payload: reviewCreationToDto(optimistic).toJson(),
      optimistic: reviewToJson(optimistic),
    );
    if (enqueueError != null) return Failure(enqueueError);
    return Success(optimistic);
  }

  @override
  Future<Result<Review>> editReview({
    required ReviewId id,
    required String title,
    required String body,
    required int rating,
  }) async {
    await _ready;
    if (!_canWrite) return const Failure(ForbiddenReviewAction());
    final row = await (_reviewQuery()..where((row) => row.id.equals(id.value))).getSingleOrNull();
    if (row == null) return const Failure(ReviewNotFound());
    if (await _hasPending(id.value)) return const Failure(ReviewActionNotAllowed());
    final existing = reviewFromJson(_json(row.displayJson));
    final result = editPendingReview(
      existing,
      actorId: viewer.id!,
      role: viewer.role!,
      title: title,
      body: body,
      rating: rating,
    );
    if (result case Failure<Review>()) return result;
    final enqueueError = await _enqueue(
      kind: 'editReview',
      entityId: id.value,
      payload: reviewEditToDto(
        title: result.valueOrNull!.title.value,
        body: result.valueOrNull!.body.value,
        rating: rating,
      ).toJson(),
      baseVersion: (_json(row.serverJson!)['version'] as int?) ?? 1,
      optimistic: reviewToJson(result.valueOrNull!),
    );
    if (enqueueError != null) return Failure(enqueueError);
    return result;
  }

  Future<bool> _hasPending(String entityId) async =>
      (await (_pendingQuery()..where((row) => row.entityId.equals(entityId))).get()).isNotEmpty;

  Future<DomainError?> _enqueue({
    required String kind,
    required String entityId,
    required Json payload,
    Json? optimistic,
    int? baseVersion,
  }) async {
    // The key and entire immutable wire request are persisted atomically with
    // the optimistic UI row, before the first network attempt is scheduled.
    final operationId = _newId();
    final request = <String, Object?>{
      'operationId': operationId,
      'kind': kind,
      'entityId': entityId,
      'baseVersion': ?baseVersion,
      'payload': payload,
    };
    final error = await database.transaction<DomainError?>(() async {
      // Authentication may have been retired while an edit awaited its reads.
      // Check inside the transaction so logout cannot be followed by a late
      // optimistic write that recreates private data after the cache was erased.
      if (!_canWrite) return const ForbiddenReviewAction();
      if (await _hasPending(entityId)) return const ReviewActionNotAllowed();
      final operation = PendingOperationsCompanion.insert(
        scope: userScope,
        operationId: operationId,
        kind: kind,
        entityId: entityId,
        requestJson: jsonEncode(request),
        optimisticJson: Value(optimistic == null ? null : jsonEncode(optimistic)),
        createdAt: _clock().toUtc(),
      );
      await database.into(database.pendingOperations).insert(operation);
      final stored = await (_pendingQuery()..where((row) => row.operationId.equals(operationId))).getSingle();
      await _restoreOptimistic(stored);
      return null;
    });
    if (error == null && autoSync) _triggerSync();
    return error;
  }

  Future<void> _restoreOptimistic(PendingOperation operation) async {
    if (operation.kind == 'setFavorite') {
      final payload = _json(operation.requestJson)['payload'] as Json;
      final existing = await (database.select(
        database.cachedFavorites,
      )..where((row) => row.scope.equals(userScope) & row.deviceId.equals(operation.entityId))).getSingleOrNull();
      await database
          .into(database.cachedFavorites)
          .insertOnConflictUpdate(
            CachedFavoritesCompanion.insert(
              scope: userScope,
              deviceId: operation.entityId,
              selected: payload['selected'] as bool,
              serverSelected: Value(existing?.serverSelected ?? false),
            ),
          );
      return;
    }
    if (operation.optimisticJson case final optimistic?) {
      final existing = await (_reviewQuery()..where((row) => row.id.equals(operation.entityId))).getSingleOrNull();
      await database
          .into(database.cachedReviews)
          .insertOnConflictUpdate(
            CachedReviewsCompanion.insert(
              scope: userScope,
              id: operation.entityId,
              serverJson: Value(existing?.serverJson),
              displayJson: optimistic,
            ),
          );
    }
  }

  @override
  Future<void> setFavorite(DeviceId id, bool selected) async {
    await _ready;
    if (!_canWrite) throw const ForbiddenReviewAction();
    if (await _hasPending(id.value)) throw const ReviewActionNotAllowed();
    final error = await _enqueue(kind: 'setFavorite', entityId: id.value, payload: {'selected': selected});
    if (error != null) throw error;
  }

  @override
  Future<Result<Review>> reportReview({required ReviewId id, required UserId reporterId, required DateTime now}) async {
    await _ready;
    if (!_canWrite || reporterId != viewer.id) return const Failure(ForbiddenReviewAction());
    final result = await HttpReviewRepository(api).reportReview(id: id, reporterId: reporterId, now: now);
    if (result.isSuccess) await sync(force: true);
    return result;
  }

  @override
  Future<Result<Review>> changeReviewStatus({required ReviewId id, required ReviewStatus status}) async =>
      const Failure(ForbiddenReviewAction());

  @override
  Future<void> sync({bool force = false}) async {
    try {
      await _ready;
    } on Object {
      // The screen's database stream reports initialization failure. This
      // method is also called by lifecycle callbacks which do not await it.
      return;
    }
    if (_stopped || _authenticationPaused) return;
    final active = _syncing;
    if (active != null) return active;
    final work = _performSync(force: force);
    _syncing = work;
    try {
      await work;
    } on Object {
      // Storage failures are exposed by the local queries. No second unhandled
      // future should escape an automatic/lifecycle/manual refresh trigger.
    } finally {
      _syncing = null;
    }
  }

  Future<void> _performSync({required bool force}) async {
    await _setState(ReviewSyncPhase.syncing);
    try {
      if (_canWrite) {
        final operations = await _pendingQuery().get();
        for (final operation in operations) {
          if (_stopped) return;
          final due = operation.nextAttemptAt;
          if (!force && due != null && due.isAfter(_clock())) break;
          await _sendOperation(operation);
        }
      }
      if (_stopped) return;
      final snapshot = await api.syncSnapshot();
      if (_stopped) return;
      await database.transaction(() async {
        if (_stopped) return;
        await _replaceSnapshot(snapshot);
        await _setState(ReviewSyncPhase.idle, refreshed: _clock().toUtc());
      });
    } on ApiProblem catch (problem) {
      if (_stopped) return;
      final expired = problem.error.code == 'session_expired';
      if (expired) _authenticationPaused = true;
      await _setState(
        expired ? ReviewSyncPhase.authenticationRequired : ReviewSyncPhase.offline,
        message: expired
            ? 'Prijava je istekla. Neposlate izmene su sačuvane za ovaj nalog. Prijavite se ponovo.'
            : 'Server nije dostupan. Sačuvani podaci i neposlate izmene ostaju na uređaju.',
      );
    } on Object {
      if (!_stopped) {
        await _setState(
          ReviewSyncPhase.offline,
          message: 'Osvežavanje nije uspelo. Sačuvani podaci su i dalje dostupni. Pokušajte ponovo.',
        );
      }
    }
  }

  Future<void> _sendOperation(PendingOperation operation) async {
    final attempt = operation.attempts + 1;
    final seconds = math.min(300, 5 * math.pow(2, math.min(attempt - 1, 6)).toInt());
    await (database.update(
      database.pendingOperations,
    )..where((row) => row.scope.equals(userScope) & row.operationId.equals(operation.operationId))).write(
      PendingOperationsCompanion(
        attempts: Value(attempt),
        nextAttemptAt: Value(_clock().toUtc().add(Duration(seconds: seconds))),
      ),
    );
    if (_stopped) return;
    try {
      final response = await api.sendSyncOperation(_json(operation.requestJson));
      if (_stopped) return;
      await database.transaction(() async {
        if (_stopped) return;
        if (response['review'] case final Map<String, Object?> review) await _storeServerReview(review);
        if (response['favorite'] case final Map<String, Object?> favorite) {
          await database
              .into(database.cachedFavorites)
              .insertOnConflictUpdate(
                CachedFavoritesCompanion.insert(
                  scope: userScope,
                  deviceId: favorite['deviceId'] as String,
                  selected: favorite['selected'] as bool,
                  serverSelected: Value(favorite['selected'] as bool),
                ),
              );
        }
        await _deleteOperation(operation.operationId);
      });
    } on ApiProblem catch (problem) {
      if (_stopped) return;
      // Authentication and transport failures retain the immutable request.
      // Every other server error is a final business/protocol rejection.
      if ((problem.statusCode ?? 0) >= 500 ||
          problem.statusCode == 408 ||
          problem.statusCode == 429 ||
          const {
            'session_expired',
            'server_unavailable',
            'unknown_server_error',
            'idempotency_key_in_use',
          }.contains(problem.error.code)) {
        rethrow;
      }
      await database.transaction(() async {
        if (_stopped) return;
        final server = problem.error.details['server'];
        if (server is Map<String, Object?>) {
          await _storeServerReview(server);
        } else if (operation.kind != 'setFavorite' && problem.error.code == 'review_not_found') {
          // A 404 is itself authoritative. Restoring the old cached row would
          // resurrect a removed review if the following snapshot also fails.
          await (database.delete(
            database.cachedReviews,
          )..where((row) => row.scope.equals(userScope) & row.id.equals(operation.entityId))).go();
        } else if (operation.kind == 'setFavorite') {
          final favorite = await (database.select(
            database.cachedFavorites,
          )..where((row) => row.scope.equals(userScope) & row.deviceId.equals(operation.entityId))).getSingleOrNull();
          if (favorite != null) {
            await (database.update(database.cachedFavorites)
                  ..where((row) => row.scope.equals(userScope) & row.deviceId.equals(operation.entityId)))
                .write(CachedFavoritesCompanion(selected: Value(favorite.serverSelected)));
          }
        } else {
          final review = await (_reviewQuery()..where((row) => row.id.equals(operation.entityId))).getSingleOrNull();
          if (review?.serverJson case final original?) {
            await (database.update(database.cachedReviews)
                  ..where((row) => row.scope.equals(userScope) & row.id.equals(operation.entityId)))
                .write(CachedReviewsCompanion(displayJson: Value(original)));
          } else {
            await (database.delete(
              database.cachedReviews,
            )..where((row) => row.scope.equals(userScope) & row.id.equals(operation.entityId))).go();
          }
        }
        await database
            .into(database.rejectedOperations)
            .insertOnConflictUpdate(
              RejectedOperationsCompanion.insert(
                scope: userScope,
                operationId: operation.operationId,
                entityId: operation.entityId,
                kind: operation.kind,
                message: _rejectionMessage(problem.error.code),
                originalPayload: jsonEncode(_json(operation.requestJson)['payload']),
                rejectedAt: _clock().toUtc(),
              ),
            );
        await _deleteOperation(operation.operationId);
      });
    }
  }

  Future<void> _deleteOperation(String operationId) => (database.delete(
    database.pendingOperations,
  )..where((row) => row.scope.equals(userScope) & row.operationId.equals(operationId))).go().then((_) {});

  Future<void> _storeServerReview(Json review) => database
      .into(database.cachedReviews)
      .insertOnConflictUpdate(
        CachedReviewsCompanion.insert(
          scope: userScope,
          id: review['id'] as String,
          serverJson: Value(jsonEncode(review)),
          displayJson: jsonEncode(review),
        ),
      )
      .then((_) {});

  Future<void> _replaceSnapshot(Json snapshot) async {
    await (database.delete(database.cachedReviews)..where((row) => row.scope.equals(userScope))).go();
    final reviews = snapshot['reviews'] as List<Object?>;
    for (final item in reviews) {
      await _storeServerReview(item as Json);
    }
    await (database.delete(database.cachedFavorites)..where((row) => row.scope.equals(userScope))).go();
    for (final deviceId in (snapshot['favorites'] as List<Object?>? ?? const [])) {
      await database
          .into(database.cachedFavorites)
          .insert(
            CachedFavoritesCompanion.insert(
              scope: userScope,
              deviceId: deviceId as String,
              selected: true,
              serverSelected: const Value(true),
            ),
          );
    }
    for (final operation in await _pendingQuery().get()) {
      await _restoreOptimistic(operation);
    }
  }

  Future<void> _setState(ReviewSyncPhase phase, {String? message, DateTime? refreshed}) async {
    await (database.update(database.syncMetadata)..where((row) => row.scope.equals(userScope))).write(
      SyncMetadataCompanion(
        phase: Value(phase.name),
        message: Value(message),
        lastRefresh: refreshed == null ? const Value.absent() : Value(refreshed),
      ),
    );
  }

  @override
  Future<void> saveDraft(ReviewDraft draft) async {
    await _ready;
    if (!_canWrite) throw const ForbiddenReviewAction();
    await database.transaction(() async {
      if (!_canWrite) throw const ForbiddenReviewAction();
      await database
          .into(database.reviewDrafts)
          .insertOnConflictUpdate(
            ReviewDraftsCompanion.insert(
              scope: userScope,
              id: draft.id,
              payload: jsonEncode({
                'deviceId': draft.deviceId.value,
                'title': draft.title,
                'body': draft.body,
                'rating': draft.rating,
              }),
            ),
          );
    });
  }

  @override
  Future<ReviewDraft?> loadDraft(String id) async {
    await _ready;
    final row = await (database.select(
      database.reviewDrafts,
    )..where((row) => row.scope.equals(userScope) & row.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
    final data = _json(row.payload);
    return ReviewDraft(
      id: id,
      deviceId: DeviceId(data['deviceId'] as String),
      title: data['title'] as String,
      body: data['body'] as String,
      rating: data['rating'] as int,
    );
  }

  @override
  Future<void> deleteDraft(String id) async {
    await _ready;
    if (_stopped) return;
    await (database.delete(
      database.reviewDrafts,
    )..where((row) => row.scope.equals(userScope) & row.id.equals(id))).go();
  }

  @override
  Future<void> dismissRejection(String operationId) async {
    await _ready;
    if (_stopped) return;
    await (database.delete(
      database.rejectedOperations,
    )..where((row) => row.scope.equals(userScope) & row.operationId.equals(operationId))).go();
  }

  @override
  Future<void> clearPrivateCache() async {
    _stopped = true;
    _timer?.cancel();
    await _ready;
    await database.transaction(() async {
      await (database.delete(database.cachedReviews)..where((row) => row.scope.equals(userScope))).go();
      await (database.delete(database.cachedFavorites)..where((row) => row.scope.equals(userScope))).go();
      await (database.delete(database.reviewDrafts)..where((row) => row.scope.equals(userScope))).go();
      await (database.delete(database.rejectedOperations)..where((row) => row.scope.equals(userScope))).go();
      await (database.delete(database.syncMetadata)..where((row) => row.scope.equals(userScope))).go();
    });
  }

  @override
  Future<void> dispose() async {
    _stopped = true;
    _timer?.cancel();
    try {
      await _ready;
      await _syncing;
    } on Object {
      // A failed open is already reported to load/watch. Disposal must still
      // finish so the app can close its executor and offer a fresh session.
    }
  }

  static Json _json(String json) => jsonDecode(json) as Json;

  static String _rejectionMessage(String code) => switch (code) {
    'sync_conflict' => 'Recenzija je u međuvremenu promenjena na drugom uređaju. Prikazana je serverska verzija. Pročitajte je pa ponovite izmenu.',
    'review_action_not_allowed' || 'invalid_review_transition' =>
      'Recenzija više nije na proveri i ne može da se izmeni. Prikazano je stanje sa servera.',
    'forbidden_review_action' => 'Nemate pravo da menjate ovu recenziju. Prikazano je stanje sa servera.',
    'review_not_found' => 'Recenzija više nije dostupna na serveru. Tekst pokušane izmene je sačuvan u obaveštenju.',
    'review_title_too_short' ||
    'review_title_too_long' ||
    'review_body_too_short' ||
    'review_body_too_long' ||
    'rating_out_of_range' => 'Server je odbio unos jer ne ispunjava važeća pravila za naslov, tekst ili ocenu. Sačuvani tekst možete ispraviti i poslati ponovo.',
    _ => 'Server je odbio izmenu. Ona se više neće automatski slati. Sačuvani tekst možete pregledati i ponovo uneti.',
  };
}
