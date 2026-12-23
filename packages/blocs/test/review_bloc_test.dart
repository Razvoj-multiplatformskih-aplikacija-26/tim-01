import 'dart:async';

import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

void main() {
  final now = DateTime.utc(2026, 10, 18, 12);

  Review seedReview() {
    return createPendingReview(
      id: const ReviewId('seed'),
      deviceId: const DeviceId('device-1'),
      authorId: const UserId('user-1'),
      title: 'Početna recenzija',
      body: 'Tekst početne recenzije ima dovoljno znakova za pravilo domena.',
      rating: 4,
      submittedAt: now,
    ).valueOrNull!;
  }

  ReviewBloc createBloc(_FakeRepository repository) {
    var next = 1;
    return ReviewBloc(
      repository: repository,
      failureController: repository,
      idGenerator: () => ReviewId('new-${next++}'),
      clock: () => now,
    );
  }

  test('loads data through loading and ready states', () async {
    final bloc = createBloc(_FakeRepository([seedReview()]));
    final states = bloc.stream.take(2).toList();

    bloc.add(const ReviewsRequested());

    expect(await states, [const ReviewsLoading(), isA<ReviewsReady>()]);
    await bloc.close();
  });

  test('a late local read cannot overwrite a newer database stream update', () async {
    final repository = _StreamingRepository([seedReview()]);
    final delayed = Completer<List<Review>>();
    repository.delayedLoad = delayed;
    final bloc = createBloc(repository);
    try {
      final loading = bloc.stream.firstWhere((state) => state is ReviewsLoading);
      bloc.add(const ReviewsRequested());
      await loading;
      final updated = seedReview().copyWith(title: ReviewTitle.parse('Novija verzija iz baze').valueOrNull!);
      final ready = bloc.stream.firstWhere((state) => state is ReviewsReady);
      repository.updates.add([updated]);
      await ready;
      delayed.complete([]);
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state, isA<ReviewsReady>());
      expect((bloc.state as ReviewsReady).reviews.single.title.value, 'Novija verzija iz baze');
    } finally {
      await bloc.close();
      await repository.updates.close();
    }
  });

  test('empty repository emits loading and empty states', () async {
    final bloc = createBloc(_FakeRepository([]));
    final states = bloc.stream.take(2).toList();

    bloc.add(const ReviewsRequested());

    expect(await states, [const ReviewsLoading(), const ReviewsEmpty()]);
    await bloc.close();
  });

  test('failure demo exposes retry state', () async {
    final bloc = createBloc(_FakeRepository([seedReview()]));
    final states = bloc.stream.take(2).toList();

    bloc.add(const ReviewFailureDemoRequested());

    expect(await states, [const ReviewsLoading(), isA<ReviewsFailure>()]);
    await bloc.close();
  });

  test('submission creates a pending review and reloads the list', () async {
    final bloc = createBloc(_FakeRepository([seedReview()]));
    final states = bloc.stream.take(2).toList();

    bloc.add(
      const ReviewSubmitted(
        deviceId: DeviceId('device-2'),
        authorId: UserId('user-2'),
        title: 'Nova recenzija',
        body: 'Nova recenzija takođe ima dovoljno znakova da prođe pravilo domena.',
        rating: 5,
      ),
    );

    final emitted = await states;
    expect(emitted.first, const ReviewsLoading());
    expect((emitted.last as ReviewsReady).reviews, hasLength(2));
    await bloc.close();
  });

  test('a rejected action reloads changed data and keeps the rejection reason', () async {
    final repository = _FakeRepository([seedReview()]);
    final bloc = createBloc(repository);
    final ready = bloc.stream.firstWhere((state) => state is ReviewsReady);
    bloc.add(const ReviewsRequested());
    await ready;

    repository.reviews.clear();
    final states = bloc.stream.take(2).toList();
    bloc.add(const ReviewReported(id: ReviewId('seed'), reporterId: UserId('user-2')));

    expect(await states, [const ReviewsLoading(), const ReviewsEmpty(actionError: ReviewNotFound())]);
    await bloc.close();
  });

  test('a saved review remains confirmed if the following load fails', () async {
    final repository = _FakeRepository([])..failNextRequest();
    final bloc = createBloc(repository);
    final states = bloc.stream.take(2).toList();
    bloc.add(
      const ReviewSubmitted(
        deviceId: DeviceId('device-2'),
        authorId: UserId('user-2'),
        title: 'Nova recenzija',
        body: 'Nova recenzija takođe ima dovoljno znakova da prođe pravilo domena.',
        rating: 5,
      ),
    );

    final emitted = await states;
    expect(emitted.first, const ReviewsLoading());
    expect(
      emitted.last,
      isA<ReviewsFailure>().having((state) => state.lastAction, 'lastAction', ReviewAction.submitted),
    );
    expect(repository.reviews, hasLength(1));
    await bloc.close();
  });
}

final class _StreamingRepository extends _FakeRepository implements OfflineReviewStore {
  _StreamingRepository(super.seed);
  final updates = StreamController<List<Review>>.broadcast();
  Completer<List<Review>>? delayedLoad;

  @override
  Future<List<Review>> loadReviews() => delayedLoad?.future ?? super.loadReviews();
  @override
  Stream<List<Review>> watchReviews() => updates.stream;
  @override
  Stream<Review?> watchReview(ReviewId id) =>
      updates.stream.map((rows) => rows.where((row) => row.id == id).firstOrNull);
  @override
  Stream<ReviewSyncState> watchSyncState() => Stream.value(const ReviewSyncState());
  @override
  Stream<Set<String>> watchFavoriteIds() => Stream.value(const {});
  @override
  Future<void> sync({bool force = false}) async {}
  @override
  Future<Result<Review>> editReview({
    required ReviewId id,
    required String title,
    required String body,
    required int rating,
  }) async => const Failure(ReviewActionNotAllowed());
  @override
  Future<void> setFavorite(DeviceId id, bool selected) async {}
  @override
  Future<void> saveDraft(ReviewDraft draft) async {}
  @override
  Future<ReviewDraft?> loadDraft(String id) async => null;
  @override
  Future<void> deleteDraft(String id) async {}
  @override
  Future<void> dismissRejection(String operationId) async {}
  @override
  Future<void> clearPrivateCache() async {}
  @override
  Future<void> dispose() async {}
}

final class _FakeRepository implements ReviewRepository, RequestFailureController {
  _FakeRepository(Iterable<Review> seed) : reviews = List<Review>.of(seed);

  final List<Review> reviews;
  var fail = false;

  @override
  void failNextRequest() => fail = true;

  @override
  Future<List<Review>> loadReviews() async {
    if (fail) {
      fail = false;
      throw StateError('demo');
    }
    return List<Review>.unmodifiable(reviews);
  }

  @override
  Future<Result<Review>> addReview(Review review) async {
    reviews.add(review);
    return Success(review);
  }

  @override
  Future<Result<Review>> reportReview({required ReviewId id, required UserId reporterId, required DateTime now}) async {
    final index = reviews.indexWhere((review) => review.id == id);
    if (index < 0) return const Failure(ReviewNotFound());
    final result = registerReviewReport(reviews[index], reporterId: reporterId, now: now);
    final updated = result.valueOrNull;
    if (updated != null) reviews[index] = updated;
    return result;
  }

  @override
  Future<Result<Review>> changeReviewStatus({required ReviewId id, required ReviewStatus status}) async {
    final index = reviews.indexWhere((review) => review.id == id);
    if (index < 0) return const Failure(ReviewNotFound());
    final result = applyReviewStatus(reviews[index], status);
    final updated = result.valueOrNull;
    if (updated != null) reviews[index] = updated;
    return result;
  }
}
