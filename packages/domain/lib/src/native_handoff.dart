/// The guide a user chooses to keep as a portable document on their device.
///
/// This contract contains no Flutter or operating-system types. Clients choose
/// an adapter and can supply an unsupported adapter on other platforms.
final class DeviceGuideDocument {
  const DeviceGuideDocument({
    required this.title,
    required this.category,
    required this.description,
    this.tips = const [],
    this.fileName = 'vodic-za-uredjaj.pdf',
  });

  final String title;
  final String category;
  final String description;
  final List<String> tips;
  final String fileName;
}

enum ExportResult { saved, cancelled, permissionDenied, unsupported, failed, unknown }

/// A device capability. The domain does not choose the platform or PDF engine.
abstract interface class DeviceGuideExport {
  Future<ExportResult> exportDeviceGuide(DeviceGuideDocument document);
}
