import 'dart:async';
import 'dart:io';

import 'package:api_client/api_client.dart';
import 'package:domain/domain.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:offline_data/offline_data.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../app.dart';

/// The gate calls this before removing a session, including expiry and offline logout.
final class MobileSessionLifecycle {
  Future<void> Function()? leave;
  Future<void> clearPrivateCache() async => leave?.call();

  Future<void> discardSavedOwner(HttpReviewRepository remote, ReviewViewer viewer) async {
    final database = _openDatabase();
    final repository = OfflineReviewRepository(database: database, api: remote.api, viewer: viewer, autoSync: false);
    try {
      await repository.clearPrivateCache();
    } finally {
      await repository.dispose();
      await database.close();
    }
  }
}

OfflineDatabase _openDatabase() => OfflineDatabase(
  LazyDatabase(() async {
    final directory = await getApplicationSupportDirectory();
    sqlite.sqlite3.tempDirectory = (await getTemporaryDirectory()).path;
    return NativeDatabase.createInBackground(File(p.join(directory.path, 'device-guide-kt3.sqlite')));
  }),
);

final class MobileOfflineHost extends StatefulWidget {
  const MobileOfflineHost({required this.remote, required this.viewer, required this.lifecycle, super.key});
  final HttpReviewRepository remote;
  final ReviewViewer viewer;
  final MobileSessionLifecycle lifecycle;

  @override
  State<MobileOfflineHost> createState() => _MobileOfflineHostState();
}

final class _MobileOfflineHostState extends State<MobileOfflineHost> with WidgetsBindingObserver {
  late final OfflineDatabase _database;
  late final OfflineReviewRepository _repository;
  late final Future<void> Function() _leave;
  Future<void>? _leaving;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _database = _openDatabase();
    _repository = OfflineReviewRepository(database: _database, api: widget.remote.api, viewer: widget.viewer);
    _leave = () => _leaving ??= _repository.clearPrivateCache().catchError((Object error, StackTrace stackTrace) {
      _leaving = null;
      Error.throwWithStackTrace(error, stackTrace);
    });
    widget.lifecycle.leave = _leave;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_repository.sync(force: true));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (identical(widget.lifecycle.leave, _leave)) widget.lifecycle.leave = null;
    unawaited(_disposeStorage());
    super.dispose();
  }

  Future<void> _disposeStorage() async {
    try {
      await _leaving;
    } on Object {
      // Session cleanup failures are reported by the gate. Still close the
      // retired connection when a failed open or logout removes this widget.
    }
    try {
      await _repository.dispose();
    } on Object {
      // No UI remains to receive an error from this retired repository.
    }
    try {
      await _database.close();
    } on Object {
      // Closing a connection that never opened may repeat the open error.
    }
  }

  @override
  Widget build(BuildContext context) => DeviceGuideMobileApp(repository: _repository, viewer: widget.viewer);
}
