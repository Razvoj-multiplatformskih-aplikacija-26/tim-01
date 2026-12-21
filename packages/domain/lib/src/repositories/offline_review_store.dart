import '../identifiers.dart';
import '../review/review.dart';
import 'review_repository.dart';

/// The mobile UI depends on this port, never on SQLite or a platform API.
abstract interface class OfflineReviewStore implements ReviewRepository, ReviewEditingRepository {
  Stream<List<Review>> watchReviews();
  Stream<Review?> watchReview(ReviewId id);
  Stream<ReviewSyncState> watchSyncState();
  Stream<Set<String>> watchFavoriteIds();
  Future<void> sync({bool force = false});
  Future<void> setFavorite(DeviceId id, bool selected);
  Future<void> saveDraft(ReviewDraft draft);
  Future<ReviewDraft?> loadDraft(String id);
  Future<void> deleteDraft(String id);
  Future<void> dismissRejection(String operationId);

  /// Suspends network work and removes private cached data, drafts and rejection
  /// history. Only the outbox is retained under its original owner's scope.
  Future<void> clearPrivateCache();
  Future<void> dispose();
}

enum ReviewSyncPhase { idle, syncing, offline, authenticationRequired }

final class ReviewSyncState {
  const ReviewSyncState({
    this.phase = ReviewSyncPhase.idle,
    this.lastRefresh,
    this.message,
    this.pending = const [],
    this.rejected = const [],
  });

  final ReviewSyncPhase phase;
  final DateTime? lastRefresh;
  final String? message;
  final List<PendingReviewOperation> pending;
  final List<RejectedReviewOperation> rejected;

  bool isPending(ReviewId id) => pending.any((item) => item.entityId == id.value);
}

final class PendingReviewOperation {
  const PendingReviewOperation({
    required this.operationId,
    required this.entityId,
    required this.kind,
    required this.attempts,
    required this.createdAt,
    this.nextAttemptAt,
  });

  final String operationId;
  final String entityId;
  final String kind;
  final int attempts;
  final DateTime createdAt;
  final DateTime? nextAttemptAt;
}

final class RejectedReviewOperation {
  const RejectedReviewOperation({
    required this.operationId,
    required this.entityId,
    required this.kind,
    required this.message,
    required this.rejectedAt,
    required this.originalPayload,
  });

  final String operationId;
  final String entityId;
  final String kind;
  final String message;
  final DateTime rejectedAt;

  /// Preserves the user's attempted text so it can be copied into a new draft.
  final Map<String, Object?> originalPayload;
}

final class ReviewDraft {
  const ReviewDraft({
    required this.id,
    required this.deviceId,
    required this.title,
    required this.body,
    required this.rating,
  });

  final String id;
  final DeviceId deviceId;
  final String title;
  final String body;
  final int rating;
}
