@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:api_client/api_client.dart';
import 'package:api_contract/api_contract.dart';
import 'package:domain/domain.dart';
import 'package:drift/drift.dart' show ApplyInterceptor, QueryExecutor, QueryExecutorUser, QueryInterceptor, SqlDialect;
import 'package:drift/native.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:offline_data/offline_data.dart';
import 'package:test/test.dart';

const viewer = ReviewViewer(id: UserId('mobile-1'), role: UserRole.mobile);
final instant = DateTime.utc(2026, 12, 17, 12);

Json reviewJson({String title = 'Originalni naslov', int version = 1}) => {
  'id': 'review-1',
  'deviceId': 'airwrap',
  'authorId': 'mobile-1',
  'title': title,
  'body': 'Ovo je dovoljno dugačak tekst iskustva sa uređajem.',
  'rating': 5,
  'status': 'pending',
  'submittedAt': instant.toIso8601String(),
  'statusAt': instant.toIso8601String(),
  'version': version,
};

Review newReview() => createPendingReview(
  id: const ReviewId('ignored-local-counter'),
  deviceId: const DeviceId('airwrap'),
  authorId: viewer.id!,
  title: 'Dobra recenzija',
  body: 'Ovo je dovoljno dugačak tekst iskustva sa uređajem.',
  rating: 5,
  submittedAt: instant,
).valueOrNull!;

void main() {
  late Directory directory;
  late File file;
  final resources = <(OfflineReviewRepository, OfflineDatabase, ReviewApi)>[];

  Future<OfflineReviewRepository> open(
    FakeServer server, {
    ReviewViewer owner = viewer,
    String Function()? newId,
    QueryExecutor? executor,
    bool autoSync = false,
  }) async {
    final database = OfflineDatabase(executor ?? NativeDatabase(file));
    final api = ReviewApi(Uri.parse('http://localhost'), clientName: 'mobile', transport: MockClient(server.handle));
    final repository = OfflineReviewRepository(
      database: database,
      api: api,
      viewer: owner,
      autoSync: autoSync,
      clock: () => instant,
      newId: newId,
    );
    resources.add((repository, database, api));
    await repository.loadReviews();
    return repository;
  }

  Future<void> close(OfflineReviewRepository repository) async {
    final resource = resources.singleWhere((item) => identical(item.$1, repository));
    resources.remove(resource);
    await resource.$1.dispose();
    await resource.$2.close();
    resource.$3.close();
  }

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('device-guide-offline-test-');
    file = File('${directory.path}/reviews.sqlite');
  });

  tearDown(() async {
    for (final resource in resources.toList()) {
      await close(resource.$1);
    }
    await directory.delete(recursive: true);
  });

  test('cached stream survives failed refresh and process restart', () async {
    final server = FakeServer()..reviews = [reviewJson()];
    var repository = await open(server);
    await repository.sync();
    final lastRefresh = (await repository.watchSyncState().first).lastRefresh;
    expect(lastRefresh, instant);
    server.online = false;
    await repository.sync(force: true);
    expect((await repository.watchReviews().first).single.title.value, 'Originalni naslov');
    expect((await repository.watchSyncState().first).phase, ReviewSyncPhase.offline);
    expect((await repository.watchSyncState().first).lastRefresh, lastRefresh);
    await close(repository);
    repository = await open(server);
    expect((await repository.watchReview(const ReviewId('review-1')).first)!.title.value, 'Originalni naslov');
    expect((await repository.watchSyncState().first).lastRefresh, lastRefresh);
    expect(server.postRequests, isEmpty);
  });

  test('database open failure reaches query consumers without uncaught background failures', () async {
    final database = OfflineDatabase(_FailingExecutor());
    final api = ReviewApi(
      Uri.parse('http://localhost'),
      clientName: 'mobile',
      transport: MockClient(FakeServer().handle),
    );
    final repository = OfflineReviewRepository(database: database, api: api, viewer: viewer);
    await expectLater(repository.loadReviews(), throwsStateError);
    await expectLater(repository.watchReviews().first, throwsStateError);
    await repository.sync(force: true);
    await repository.dispose();
    await database.close();
    api.close();
  });

  test('queued create survives restart and lost response; retry preserves key and has one effect', () async {
    final server = FakeServer()..online = false;
    var repository = await open(server);
    final result = await repository.addReview(newReview());
    expect(result.isSuccess, isTrue);
    final localId = result.valueOrNull!.id;
    final pending = (await repository.watchSyncState().first).pending.single;
    expect((await repository.watchReviews().first).single.id, localId);
    await close(repository);

    repository = await open(server);
    expect((await repository.watchSyncState().first).pending.single.operationId, pending.operationId);
    server.online = true;
    server.loseNextResponse = true;
    await repository.sync(force: true);
    expect(server.effects, 1);
    expect((await repository.watchSyncState().first).pending, hasLength(1));
    await close(repository);

    repository = await open(server);
    await repository.sync(force: true);
    expect(server.postRequests, hasLength(2));
    expect(server.postRequests[0], server.postRequests[1]);
    expect(server.effects, 1);
    expect((await repository.watchSyncState().first).pending, isEmpty);
    expect((await repository.loadReviews()).single.id, localId);
    expect((await repository.watchSyncState().first).phase, ReviewSyncPhase.idle);
  });

  test('restart automatically drains the saved outbox without a manual refresh', () async {
    final server = FakeServer()..online = false;
    var repository = await open(server);
    await repository.addReview(newReview());
    final operationId = (await repository.watchSyncState().first).pending.single.operationId;
    await close(repository);
    server.online = true;
    repository = await open(server, autoSync: true);
    await repository
        .watchSyncState()
        .firstWhere((state) => state.pending.isEmpty && state.phase == ReviewSyncPhase.idle && server.effects == 1)
        .timeout(const Duration(seconds: 5));
    expect(server.postRequests, hasLength(1));
    expect((jsonDecode(server.postRequests.single) as Json)['operationId'], operationId);
    expect((await repository.loadReviews()).single.title.value, 'Dobra recenzija');
  });

  test('logout while an edit reads the cache cannot recreate private rows or enqueue a late edit', () async {
    final server = FakeServer()..reviews = [reviewJson()];
    final pausedRead = _PauseReviewRead();
    final repository = await open(server, executor: NativeDatabase(file).interceptWith(pausedRead));
    await repository.sync();
    pausedRead.armed = true;
    final editing = repository.editReview(
      id: const ReviewId('review-1'),
      title: 'Izmena tokom odjave',
      body: 'Ovaj tekst ne sme vratiti privatni keš posle završene odjave.',
      rating: 4,
    );
    await pausedRead.selected.future.timeout(const Duration(seconds: 5));
    await repository.clearPrivateCache();
    pausedRead.release.complete();
    final result = await editing;
    expect(result.isSuccess, isFalse);
    expect(await repository.loadReviews(), isEmpty);
    expect((await repository.watchSyncState().first).pending, isEmpty);
    expect(server.postRequests, isEmpty);
  });

  test('different concurrent edit rolls back to server and retains rejected text after restart', () async {
    final server = FakeServer()..reviews = [reviewJson()];
    var repository = await open(server);
    await repository.sync();
    server.online = false;
    final result = await repository.editReview(
      id: const ReviewId('review-1'),
      title: 'Moj offline naslov',
      body: 'Ovo je dovoljno dugačak izmenjen tekst iskustva sa uređajem.',
      rating: 4,
    );
    expect(result.isSuccess, isTrue);
    expect((await repository.loadReviews()).single.title.value, 'Moj offline naslov');
    server.reviews = [reviewJson(title: 'Izmena na drugom uređaju', version: 2)];
    server.conflict = true;
    server.online = true;
    await repository.sync(force: true);
    expect((await repository.loadReviews()).single.title.value, 'Izmena na drugom uređaju');
    final state = await repository.watchSyncState().first;
    expect(state.pending, isEmpty);
    expect(state.rejected.single.message, contains('drugom uređaju'));
    expect(state.rejected.single.originalPayload['title'], 'Moj offline naslov');
    final attempts = server.postRequests.length;
    await close(repository);
    repository = await open(server);
    await repository.sync(force: true);
    expect((await repository.watchSyncState().first).rejected.single.originalPayload['title'], 'Moj offline naslov');
    expect(server.postRequests.length, attempts);
  });

  test('a missing review is removed on rejection even when the next refresh fails', () async {
    final server = FakeServer()..reviews = [reviewJson()];
    var repository = await open(server);
    await repository.sync();
    await repository.editReview(
      id: const ReviewId('review-1'),
      title: 'Moja neposlata izmena',
      body: 'Ovo je dovoljno dugačak tekst za proveru odbijene izmene.',
      rating: 4,
    );
    server.rejectMissingReview = true;
    await repository.sync(force: true);
    expect(await repository.loadReviews(), isEmpty);
    final state = await repository.watchSyncState().first;
    expect(state.pending, isEmpty);
    expect(state.rejected.single.message, contains('više nije dostupna'));
    expect(state.rejected.single.originalPayload['title'], 'Moja neposlata izmena');
    await close(repository);
    repository = await open(server);
    expect(await repository.loadReviews(), isEmpty);
    expect((await repository.watchSyncState().first).rejected, hasLength(1));
    expect(server.postRequests, hasLength(1));
  });

  test('logout removes private cache and drafts but keeps the original owner outbox isolated', () async {
    final server = FakeServer()..reviews = [reviewJson()];
    var repository = await open(server);
    await repository.sync();
    await repository.saveDraft(
      const ReviewDraft(id: 'new', deviceId: DeviceId('airwrap'), title: 'x', body: 'y', rating: 1),
    );
    server.online = false;
    await repository.addReview(newReview());
    final pendingId = (await repository.watchSyncState().first).pending.single.operationId;
    await repository.clearPrivateCache();
    await close(repository);
    final other = await open(
      server,
      owner: const ReviewViewer(id: UserId('mobile-2'), role: UserRole.mobile),
    );
    expect(await other.loadReviews(), isEmpty);
    expect(await other.loadDraft('new'), isNull);
    expect((await other.watchSyncState().first).pending, isEmpty);
    await other.sync(force: true);
    expect(server.postRequests, isEmpty);
    await close(other);
    repository = await open(server);
    expect((await repository.watchSyncState().first).pending.single.operationId, pendingId);
    expect((await repository.loadReviews()).single.title.value, 'Dobra recenzija');
    expect(await repository.loadDraft('new'), isNull);
  });

  test('draft and favorite survive restart; pending favorite is shown immediately', () async {
    final server = FakeServer()..online = false;
    var repository = await open(server);
    await repository.saveDraft(
      const ReviewDraft(id: 'new', deviceId: DeviceId('airwrap'), title: 'a', body: '', rating: 2),
    );
    await repository.setFavorite(const DeviceId('airwrap'), true);
    expect(await repository.watchFavoriteIds().first, {'airwrap'});
    await close(repository);
    repository = await open(server);
    expect((await repository.loadDraft('new'))!.title, 'a');
    expect(await repository.watchFavoriteIds().first, {'airwrap'});
    server.online = true;
    await repository.sync(force: true);
    expect((await repository.watchSyncState().first).pending, isEmpty);
    expect(await repository.watchFavoriteIds().first, {'airwrap'});
  });

  test('logout removes rejected text while rejection survives an ordinary restart', () async {
    final server = FakeServer()..reviews = [reviewJson()];
    var repository = await open(server);
    await repository.sync();
    await repository.editReview(
      id: const ReviewId('review-1'),
      title: 'Privatni odbijeni naslov',
      body: 'Ovo je privatni tekst pokušane izmene koji treba obrisati pri odjavi.',
      rating: 3,
    );
    server.reviews = [reviewJson(title: 'Serverova izmena', version: 2)];
    server.conflict = true;
    await repository.sync(force: true);
    expect((await repository.watchSyncState().first).rejected, hasLength(1));
    await close(repository);
    repository = await open(server);
    expect((await repository.watchSyncState().first).rejected, hasLength(1));
    await repository.clearPrivateCache();
    expect((await repository.watchSyncState().first).rejected, isEmpty);
    await close(repository);
    repository = await open(server);
    expect((await repository.watchSyncState().first).rejected, isEmpty);
  });

  test('expiry pauses queue and attempt schedule survives restart', () async {
    final server = FakeServer()..online = false;
    var repository = await open(server);
    await repository.addReview(newReview());
    server.online = true;
    server.expired = true;
    await repository.sync(force: true);
    final state = await repository.watchSyncState().first;
    expect(state.phase, ReviewSyncPhase.authenticationRequired);
    expect(state.pending.single.attempts, 1);
    expect(state.pending.single.nextAttemptAt, instant.add(const Duration(seconds: 5)));
    await repository.sync(force: true); // Only a fresh login/new repository resumes authentication.
    expect(server.postRequests, hasLength(1));
    await close(repository);
    repository = await open(server);
    expect((await repository.watchSyncState().first).pending.single.attempts, 1);
    server.expired = false;
    await repository.sync(); // Not yet due; snapshot still refreshes the cache.
    expect(server.postRequests, hasLength(1));
    await repository.sync(force: true);
    expect((await repository.watchSyncState().first).pending, isEmpty);
  });
  test('same timestamp keeps enqueue order and a transient failure holds later operations', () async {
    final server = FakeServer();
    final ids = ['ffffffff-ffff-4fff-8fff-ffffffffffff', '00000000-0000-4000-8000-000000000000'].iterator;
    final repository = await open(
      server,
      newId: () {
        ids.moveNext();
        return ids.current;
      },
    );
    await repository.setFavorite(const DeviceId('first'), true);
    await repository.setFavorite(const DeviceId('second'), true);
    expect((await repository.watchSyncState().first).pending.map((item) => item.entityId), ['first', 'second']);
    server.failNextStatus = 503;
    await repository.sync(force: true);
    expect((await repository.watchSyncState().first).rejected, isEmpty);
    expect(server.postRequests, hasLength(1));
    await repository.sync(); // First operation is waiting for its persisted retry deadline.
    expect(server.postRequests, hasLength(1));
    expect((await repository.watchSyncState().first).pending, hasLength(2));
    await repository.sync(force: true);
    expect(server.postRequests.map((request) => (jsonDecode(request) as Json)['entityId']), [
      'first',
      'first',
      'second',
    ]);
    expect((await repository.watchSyncState().first).pending, isEmpty);
  });

  test('logout during request preserves outbox and discards late server response', () async {
    final server = FakeServer();
    final repository = await open(server);
    await repository.addReview(newReview());
    final sent = Completer<void>();
    final release = Completer<void>();
    server.beforeReply = () async {
      sent.complete();
      await release.future;
    };
    final syncing = repository.sync(force: true);
    await sent.future;
    await repository.clearPrivateCache();
    release.complete();
    await syncing;
    expect(await repository.loadReviews(), isEmpty);
    expect((await repository.watchSyncState().first).pending, hasLength(1));
    expect(server.effects, 1);
  });
}

final class _PauseReviewRead extends QueryInterceptor {
  bool armed = false;
  final selected = Completer<void>();
  final release = Completer<void>();

  @override
  Future<List<Map<String, Object?>>> runSelect(QueryExecutor executor, String statement, List<Object?> args) async {
    final rows = await executor.runSelect(statement, args);
    if (armed && statement.contains('FROM "cached_reviews"')) {
      armed = false;
      selected.complete();
      await release.future;
    }
    return rows;
  }
}

final class _FailingExecutor extends QueryExecutor {
  @override
  SqlDialect get dialect => SqlDialect.sqlite;

  @override
  Future<bool> ensureOpen(QueryExecutorUser user) async => throw StateError('database unavailable');

  @override
  Future<void> close() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => throw StateError('unexpected database call');
}

final class FakeServer {
  var online = true;
  var loseNextResponse = false;
  var conflict = false;
  var expired = false;
  var rejectMissingReview = false;
  var effects = 0;
  int? failNextStatus;
  Future<void> Function()? beforeReply;
  List<Json> reviews = [];
  final favorites = <String>{};
  final postRequests = <String>[];
  final responses = <String, Json>{};

  Future<http.Response> handle(http.Request request) async {
    if (!online) throw http.ClientException('offline');
    if (request.method == 'GET') return response(200, {'reviews': reviews, 'favorites': favorites.toList()});
    postRequests.add(request.body);
    if (failNextStatus case final status?) {
      failNextStatus = null;
      return response(status, {'code': 'maintenance'});
    }
    final operation = jsonDecode(request.body) as Json;
    if (rejectMissingReview) {
      reviews = [];
      online = false;
      return response(404, {'code': 'review_not_found'});
    }
    if (expired) return response(401, {'code': 'session_expired'});
    if (conflict) {
      return response(409, {
        'code': 'sync_conflict',
        'details': {'server': reviews.single},
      });
    }
    final key = operation['operationId'] as String;
    var result = responses[key];
    if (result == null) {
      final payload = operation['payload'] as Json;
      final id = operation['entityId'] as String;
      if (operation['kind'] == 'setFavorite') {
        if (payload['selected'] as bool) {
          favorites.add(id);
        } else {
          favorites.remove(id);
        }
        result = {
          'operationId': key,
          'favorite': {'deviceId': id, 'selected': payload['selected']},
        };
      } else {
        final saved = {...reviewJson(), ...payload, 'id': id, 'version': 2};
        reviews = [...reviews.where((review) => review['id'] != id), saved];
        result = {'operationId': key, 'review': saved};
      }
      responses[key] = result;
      effects++;
    }
    if (loseNextResponse) {
      loseNextResponse = false;
      throw http.ClientException('response lost after server commit');
    }
    await beforeReply?.call();
    return response(200, result);
  }

  http.Response response(int status, Json json) =>
      http.Response(jsonEncode(json), status, headers: {'content-type': 'application/json; charset=utf-8'});
}
