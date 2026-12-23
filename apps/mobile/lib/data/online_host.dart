import 'package:api_client/api_client.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

import '../app.dart';

/// Browser composition is online-only and never opens the native SQLite cache.
final class MobileSessionLifecycle {
  Future<void> clearPrivateCache() async {}
  Future<void> discardSavedOwner(HttpReviewRepository remote, ReviewViewer viewer) async {}
}

/// Keeps the same composition interface as the Android offline host.
final class MobileOfflineHost extends StatelessWidget {
  const MobileOfflineHost({required this.remote, required this.viewer, required this.lifecycle, super.key});
  final HttpReviewRepository remote;
  final ReviewViewer viewer;
  final MobileSessionLifecycle lifecycle;

  @override
  Widget build(BuildContext context) => DeviceGuideMobileApp(repository: remote, viewer: viewer);
}
