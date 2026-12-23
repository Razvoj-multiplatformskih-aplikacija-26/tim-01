import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:device_guide_export/device_guide_export.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'presentation/app_theme.dart';
import 'presentation/offline_scope.dart';
import 'router.dart';

final class DeviceGuideMobileApp extends StatefulWidget {
  const DeviceGuideMobileApp({
    required this.repository,
    this.failureController,
    this.exporter = const NativeDeviceGuideExport(),
    this.viewer = const ReviewViewer(id: UserId('mobile-user'), role: UserRole.mobile),
    super.key,
  });

  final ReviewRepository repository;
  final ReviewViewer viewer;
  final RequestFailureController? failureController;
  final DeviceGuideExport exporter;

  @override
  State<DeviceGuideMobileApp> createState() => _DeviceGuideMobileAppState();
}

final class _DeviceGuideMobileAppState extends State<DeviceGuideMobileApp> {
  late final GoRouter _router = createMobileRouter();
  var _nextReviewNumber = 100;

  ReviewId _nextReviewId() => ReviewId('review-${_nextReviewNumber++}');

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.repository is OfflineReviewStore ? widget.repository as OfflineReviewStore : null;
    return RepositoryProvider<DeviceGuideExport>.value(
      value: widget.exporter,
      child: OfflineScope(
        store: store,
        child: RepositoryProvider<ReviewViewer>.value(
          value: widget.viewer,
          child: BlocProvider(
            create: (_) => ReviewBloc(
              repository: widget.repository,
              failureController: widget.failureController,
              idGenerator: _nextReviewId,
              clock: DateTime.now,
            )..add(const ReviewsRequested()),
            child: MaterialApp.router(
              title: 'Vodič za uređaje',
              debugShowCheckedModeBanner: false,
              theme: buildMobileTheme(),
              builder: (context, child) => store == null
                  ? child!
                  : Column(
                      children: [
                        OfflineSyncBanner(store: store, onOpen: () => _router.push('/sync')),
                        Expanded(child: child!),
                      ],
                    ),
              routerConfig: _router,
            ),
          ),
        ),
      ),
    );
  }
}
