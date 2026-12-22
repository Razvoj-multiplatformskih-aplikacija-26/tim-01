import 'package:domain/domain.dart';
import 'package:flutter/services.dart';

export 'package:domain/domain.dart' show DeviceGuideDocument, DeviceGuideExport, ExportResult;

/// The mobile composition root uses this adapter through [DeviceGuideExport].
final class NativeDeviceGuideExport implements DeviceGuideExport {
  const NativeDeviceGuideExport();

  @override
  Future<ExportResult> exportDeviceGuide(DeviceGuideDocument document) =>
      DeviceGuideExportPlatform.instance.exportDeviceGuide(document);
}

/// Registration selects the native channel or an explicit platform fallback.
abstract class DeviceGuideExportPlatform implements DeviceGuideExport {
  static DeviceGuideExportPlatform instance = ChannelDeviceGuideExport();
}

/// MethodChannel contract: one export request, followed by its final outcome.
///
/// The Android implementation creates PDF bytes itself using PdfDocument. A
/// `saved` reply is sent only after the selected document has been written.
final class ChannelDeviceGuideExport extends DeviceGuideExportPlatform {
  ChannelDeviceGuideExport({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('rs.raf.rma/device_guide_export');

  final MethodChannel _channel;

  @override
  Future<ExportResult> exportDeviceGuide(DeviceGuideDocument document) async {
    try {
      final response = await _channel.invokeMethod<Object?>('exportDeviceGuide', {
        'title': document.title,
        'category': document.category,
        'description': document.description,
        'tips': List<String>.of(document.tips),
        'fileName': document.fileName,
      });
      return switch (response) {
        'saved' => ExportResult.saved,
        'cancelled' => ExportResult.cancelled,
        'permission_denied' => ExportResult.permissionDenied,
        'unsupported' => ExportResult.unsupported,
        'failed' => ExportResult.failed,
        _ => ExportResult.unknown,
      };
    } on MissingPluginException {
      // Defensive fallback for hosts which do not register Flutter plugins.
      return ExportResult.unsupported;
    } on PlatformException catch (error) {
      return switch (error.code) {
        'permission_denied' => ExportResult.permissionDenied,
        'unsupported' => ExportResult.unsupported,
        'cancelled' => ExportResult.cancelled,
        _ => ExportResult.failed,
      };
    }
  }
}

/// Explicit registration for iOS and desktop targets without native support.
final class UnsupportedDeviceGuideExport extends DeviceGuideExportPlatform {
  static void registerWith() {
    DeviceGuideExportPlatform.instance = UnsupportedDeviceGuideExport();
  }

  @override
  Future<ExportResult> exportDeviceGuide(DeviceGuideDocument document) async => ExportResult.unsupported;
}
