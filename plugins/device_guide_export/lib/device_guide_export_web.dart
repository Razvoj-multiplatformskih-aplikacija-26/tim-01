import 'package:flutter_web_plugins/flutter_web_plugins.dart';

import 'device_guide_export.dart';

/// Web has a deliberate fallback instead of a channel without a receiver.
final class DeviceGuideExportWeb {
  static void registerWith(Registrar registrar) {
    UnsupportedDeviceGuideExport.registerWith();
  }
}
