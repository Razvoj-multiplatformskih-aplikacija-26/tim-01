import 'dart:async';

import 'package:device_guide_export/device_guide_export.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('rs.raf.rma/device_guide_export');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const document = DeviceGuideDocument(
    title: 'Sušilo za kosu',
    category: 'Fenovi',
    description: 'Brzo sušenje i nežno oblikovanje kose.',
    tips: ['Očistite filter nakon upotrebe.'],
    fileName: 'moj-vodic.pdf',
  );

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    DeviceGuideExportPlatform.instance = ChannelDeviceGuideExport();
  });

  test('passes the complete guide to the native PDF exporter', () async {
    MethodCall? received;
    messenger.setMockMethodCallHandler(channel, (call) async {
      received = call;
      return 'saved';
    });

    final outcome = await const NativeDeviceGuideExport().exportDeviceGuide(document);

    expect(outcome, ExportResult.saved);
    expect(received?.method, 'exportDeviceGuide');
    expect(received?.arguments, {
      'title': document.title,
      'category': document.category,
      'description': document.description,
      'tips': document.tips,
      'fileName': document.fileName,
    });
  });

  test('waits for the native result before reporting success', () async {
    final response = Completer<String>();
    messenger.setMockMethodCallHandler(channel, (_) => response.future);
    var finished = false;
    final export = const NativeDeviceGuideExport().exportDeviceGuide(document).then((value) {
      finished = true;
      return value;
    });
    await Future<void>.delayed(Duration.zero);
    expect(finished, isFalse);
    response.complete('saved');
    expect(await export, ExportResult.saved);
  });

  for (final entry in {
    'cancelled': ExportResult.cancelled,
    'permission_denied': ExportResult.permissionDenied,
    'unsupported': ExportResult.unsupported,
    'failed': ExportResult.failed,
    'new-native-outcome': ExportResult.unknown,
  }.entries) {
    test('preserves the native ${entry.key} outcome', () async {
      messenger.setMockMethodCallHandler(channel, (_) async => entry.key);
      expect(await const NativeDeviceGuideExport().exportDeviceGuide(document), entry.value);
    });
  }

  test('a permission denial differs from a general native failure', () async {
    messenger.setMockMethodCallHandler(channel, (_) async {
      throw PlatformException(code: 'permission_denied');
    });
    expect(await const NativeDeviceGuideExport().exportDeviceGuide(document), ExportResult.permissionDenied);
    messenger.setMockMethodCallHandler(channel, (_) async {
      throw PlatformException(code: 'write_failed');
    });
    expect(await const NativeDeviceGuideExport().exportDeviceGuide(document), ExportResult.failed);
  });

  test('a host without a channel receiver reports unsupported', () async {
    expect(await const NativeDeviceGuideExport().exportDeviceGuide(document), ExportResult.unsupported);
  });

  test('desktop and iOS fallback does not contact a native channel', () async {
    messenger.setMockMethodCallHandler(channel, (_) async => throw StateError('Unexpected native call'));
    UnsupportedDeviceGuideExport.registerWith();
    expect(await const NativeDeviceGuideExport().exportDeviceGuide(document), ExportResult.unsupported);
  });
}
