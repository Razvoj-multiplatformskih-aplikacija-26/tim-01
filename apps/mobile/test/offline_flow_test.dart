import 'dart:async';

import 'package:device_guide_mobile/app.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> pumpUntil(WidgetTester tester, bool Function() condition, String description) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    await tester.pump(const Duration(milliseconds: 50));
    if (condition()) return;
  }
  fail('UI did not reach: $description');
}

void main() {
  for (final failDraftCleanup in [false, true]) {
    testWidgets('offline draft and queued detail work even when draft cleanup fails: $failDraftCleanup', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const viewer = ReviewViewer(id: UserId('mobile-4'), role: UserRole.mobile);
      // SQLite, retries and restart persistence are covered by offline_data's VM
      // tests. This widget test exercises UI/Bloc behavior through the Dart port.
      final repository = _TestOfflineStore()..failDraftCleanup = failDraftCleanup;
      try {
        await tester.pumpWidget(DeviceGuideMobileApp(repository: repository, viewer: viewer));
        await pumpUntil(tester, () => find.text('Bez veze sa serverom').evaluate().isNotEmpty, 'offline status');
        expect(find.text('Bez veze sa serverom'), findsOneWidget);
        await tester.tap(find.text('Pogledaj recenzije'));
        await pumpUntil(
          tester,
          () => find.text('Još nema recenzija.').evaluate().isNotEmpty,
          'empty local review list',
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text('Nova recenzija'));
        await pumpUntil(tester, () => find.byType(TextFormField).evaluate().length == 2, 'new review form');
        await tester.pump(const Duration(milliseconds: 300));
        await tester.enterText(find.byType(TextFormField).first, 'Sačuvano iskustvo bez interneta');
        await tester.enterText(
          find.byType(TextFormField).last,
          'Ovo iskustvo sa uređajem je dovoljno detaljno da proveri čuvanje bez mreže.',
        );
        await tester.ensureVisible(find.text('Sačuvaj nacrt'));
        await tester.tap(find.text('Sačuvaj nacrt'));
        await pumpUntil(
          tester,
          () => find.text('Nacrt je sačuvan na ovom uređaju.').evaluate().isNotEmpty,
          'saved draft',
        );
        await tester.pump(const Duration(seconds: 4));
        await pumpUntil(
          tester,
          () => find.text('Nacrt je sačuvan na ovom uređaju.').evaluate().isEmpty,
          'dismissed draft snackbar',
        );
        await tester.pageBack();
        await pumpUntil(
          tester,
          () => find.byType(TextFormField).evaluate().isEmpty && find.text('Nova recenzija').evaluate().isNotEmpty,
          'returned review list',
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text('Nova recenzija'));
        await pumpUntil(tester, () {
          final fields = find.byType(TextFormField);
          return fields.evaluate().isNotEmpty &&
              tester.widget<TextFormField>(fields.first).controller!.text == 'Sačuvano iskustvo bez interneta';
        }, 'restored draft');
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          tester.widget<TextFormField>(find.byType(TextFormField).first).controller!.text,
          'Sačuvano iskustvo bez interneta',
        );
        await tester.ensureVisible(find.text('Pošalji na proveru'));
        await tester.tap(find.text('Pošalji na proveru'));
        await pumpUntil(
          tester,
          () =>
              find.byType(TextFormField).evaluate().isEmpty &&
              find.text('Sačuvano iskustvo bez interneta').evaluate().isNotEmpty,
          'queued review in list',
        );
        expect(find.text('Recenzije'), findsWidgets);
        expect(find.text('Sačuvano iskustvo bez interneta'), findsOneWidget);
        await pumpUntil(tester, () => find.text('Čeka slanje').evaluate().isNotEmpty, 'pending label in list');
        expect(find.text('Čeka slanje'), findsOneWidget);
        await tester.tap(find.text('Sačuvano iskustvo bez interneta'));
        await pumpUntil(tester, () => find.text('Izmena čeka slanje').evaluate().isNotEmpty, 'pending detail');
        expect(find.text('Detalj recenzije'), findsOneWidget);
        expect(find.text('Izmena čeka slanje'), findsOneWidget);
        expect(repository.pending, hasLength(1));
        expect(repository._drafts.containsKey('new'), failDraftCleanup);
        expect(find.text('Recenzija je poslata na proveru.'), findsNothing);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await repository.dispose();
      }
    }, timeout: const Timeout(Duration(seconds: 45)));
  }

  testWidgets('a late draft read never overwrites text already entered by the user', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final draft = Completer<ReviewDraft?>();
    final repository = _TestOfflineStore()..delayedDraft = draft;
    try {
      await tester.pumpWidget(DeviceGuideMobileApp(repository: repository));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pogledaj recenzije'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nova recenzija'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'Moj novi tekst');
      draft.complete(
        const ReviewDraft(
          id: 'new',
          deviceId: DeviceId('airwrap-id'),
          title: 'Stari nacrt',
          body: 'Stari tekst',
          rating: 3,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<TextFormField>(find.byType(TextFormField).first).controller!.text, 'Moj novi tekst');
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await repository.dispose();
    }
  });

  testWidgets('a durable rejection is visible away from reviews and opens its reason', (tester) async {
    final repository = _TestOfflineStore();
    repository.rejected.add(
      RejectedReviewOperation(
        operationId: 'rejected-1',
        entityId: 'review-1',
        kind: 'editReview',
        message: 'Recenziju je urednik već objavio.',
        rejectedAt: DateTime.utc(2026, 12, 17),
        originalPayload: const {},
      ),
    );
    try {
      await tester.pumpWidget(DeviceGuideMobileApp(repository: repository));
      await tester.pumpAndSettle();
      expect(find.textContaining('Server je odbio izmenu: Recenziju je urednik već objavio.'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.receipt_long_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Slanje i obaveštenja'), findsOneWidget);
      expect(find.text('Recenziju je urednik već objavio.'), findsOneWidget);
      await tester.tap(find.text('U redu'));
      await tester.pumpAndSettle();
      expect(find.text('Nema odbijenih izmena.'), findsOneWidget);
      expect(find.textContaining('Server je odbio izmenu:'), findsNothing);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await repository.dispose();
    }
  });
}

final class _TestOfflineStore implements OfflineReviewStore {
  var failDraftCleanup = false;
  Completer<ReviewDraft?>? delayedDraft;
  final _reviews = <Review>[];
  final _drafts = <String, ReviewDraft>{};
  final pending = <PendingReviewOperation>[];
  final rejected = <RejectedReviewOperation>[];
  final _reviewsChanged = StreamController<List<Review>>.broadcast();
  final _syncChanged = StreamController<ReviewSyncState>.broadcast();

  ReviewSyncState get _status => ReviewSyncState(
    phase: ReviewSyncPhase.offline,
    pending: List.unmodifiable(pending),
    rejected: List.unmodifiable(rejected),
  );

  @override
  Future<List<Review>> loadReviews() async => List.unmodifiable(_reviews);

  @override
  Stream<List<Review>> watchReviews() async* {
    yield List.unmodifiable(_reviews);
    yield* _reviewsChanged.stream;
  }

  @override
  Stream<Review?> watchReview(ReviewId id) => watchReviews().map((reviews) {
    for (final review in reviews) {
      if (review.id == id) return review;
    }
    return null;
  });

  @override
  Stream<ReviewSyncState> watchSyncState() async* {
    yield _status;
    yield* _syncChanged.stream;
  }

  @override
  Stream<Set<String>> watchFavoriteIds() => Stream.value(const <String>{});

  @override
  Future<Result<Review>> addReview(Review review) async {
    _reviews.add(review);
    pending.add(
      PendingReviewOperation(
        operationId: 'test-operation',
        entityId: review.id.value,
        kind: 'createReview',
        attempts: 0,
        createdAt: review.submittedAt,
      ),
    );
    _reviewsChanged.add(List.unmodifiable(_reviews));
    _syncChanged.add(_status);
    return Success(review);
  }

  @override
  Future<void> sync({bool force = false}) async {}

  @override
  Future<void> saveDraft(ReviewDraft draft) async {
    _drafts[draft.id] = draft;
  }

  @override
  Future<ReviewDraft?> loadDraft(String id) async => delayedDraft == null ? _drafts[id] : await delayedDraft!.future;

  @override
  Future<void> deleteDraft(String id) async {
    if (failDraftCleanup) throw StateError('Draft cleanup failed');
    _drafts.remove(id);
  }

  @override
  Future<Result<Review>> editReview({
    required ReviewId id,
    required String title,
    required String body,
    required int rating,
  }) async => const Failure(ReviewActionNotAllowed());

  @override
  Future<Result<Review>> reportReview({
    required ReviewId id,
    required UserId reporterId,
    required DateTime now,
  }) async => const Failure(ReviewActionNotAllowed());

  @override
  Future<Result<Review>> changeReviewStatus({required ReviewId id, required ReviewStatus status}) async =>
      const Failure(ReviewActionNotAllowed());

  @override
  Future<void> setFavorite(DeviceId id, bool selected) async {}

  @override
  Future<void> dismissRejection(String operationId) async {
    rejected.removeWhere((item) => item.operationId == operationId);
    _syncChanged.add(_status);
  }

  @override
  Future<void> clearPrivateCache() async {
    _reviews.clear();
    _drafts.clear();
  }

  @override
  Future<void> dispose() async {
    await _reviewsChanged.close();
    await _syncChanged.close();
  }
}
