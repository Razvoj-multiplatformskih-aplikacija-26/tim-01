import 'package:domain/domain.dart';
import 'package:flutter/material.dart';

final class OfflineScope extends InheritedWidget {
  const OfflineScope({required this.store, required super.child, super.key});
  final OfflineReviewStore? store;
  static OfflineReviewStore? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OfflineScope>()?.store;
  @override
  bool updateShouldNotify(OfflineScope oldWidget) => store != oldWidget.store;
}

final class OfflineSyncBanner extends StatelessWidget {
  const OfflineSyncBanner({required this.store, required this.onOpen, super.key});
  final OfflineReviewStore store;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => StreamBuilder<ReviewSyncState>(
    stream: store.watchSyncState(),
    builder: (context, snapshot) {
      final state = snapshot.hasError
          ? const ReviewSyncState(
              phase: ReviewSyncPhase.offline,
              message: 'Lokalni podaci nisu dostupni. Ponovo pokrenite aplikaciju.',
            )
          : snapshot.data ?? const ReviewSyncState(phase: ReviewSyncPhase.syncing);
      final label = switch (state.phase) {
        ReviewSyncPhase.idle => 'Server dostupan',
        ReviewSyncPhase.syncing => 'Provera veze / sinhronizacija…',
        ReviewSyncPhase.offline => 'Bez veze sa serverom',
        ReviewSyncPhase.authenticationRequired => 'Potrebna je ponovna prijava',
      };
      final time = state.lastRefresh?.toLocal();
      final rejection = state.rejected.firstOrNull?.message;
      final last = time == null
          ? 'Još nije osveženo'
          : 'Osveženo ${time.day}.${time.month}. ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
      return Material(
        color: state.phase == ReviewSyncPhase.offline
            ? Theme.of(context).colorScheme.errorContainer
            : Theme.of(context).colorScheme.surfaceContainerHighest,
        child: SafeArea(
          bottom: false,
          child: ListTile(
            dense: true,
            leading: Icon(state.phase == ReviewSyncPhase.offline ? Icons.cloud_off_outlined : Icons.sync),
            title: Text(label),
            subtitle: Text(
              '$last · Čeka: ${state.pending.length} · Odbijeno: ${state.rejected.length}${state.message == null ? '' : '\n${state.message}'}${rejection == null ? '' : '\nServer je odbio izmenu: $rejection'}',
            ),
            trailing: Semantics(
              label: 'Red slanja i obaveštenja',
              button: true,
              child: IconButton(onPressed: onOpen, icon: const Icon(Icons.receipt_long_outlined)),
            ),
            onTap: onOpen,
          ),
        ),
      );
    },
  );
}

final class PendingReviewLabel extends StatelessWidget {
  const PendingReviewLabel({required this.id, super.key});
  final ReviewId id;
  @override
  Widget build(BuildContext context) {
    final store = OfflineScope.of(context);
    if (store == null) return const SizedBox.shrink();
    return StreamBuilder<ReviewSyncState>(
      stream: store.watchSyncState(),
      builder: (context, snapshot) => snapshot.data?.isPending(id) == true
          ? const Padding(
              padding: EdgeInsets.all(8),
              child: Text('Čeka slanje', style: TextStyle(fontWeight: FontWeight.bold)),
            )
          : const SizedBox.shrink(),
    );
  }
}
