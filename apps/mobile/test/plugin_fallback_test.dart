import 'package:device_guide_export/device_guide_export.dart';
import 'package:device_guide_mobile/app.dart';
import 'package:device_guide_mobile/data/memory_review_repository.dart';
import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('guest sees unavailable PDF export and can continue browsing', (tester) async {
    // Widget tests do not run the application's generated plugin registrant.
    // Install the real web adapter that DeviceGuideExportWeb registers there.
    final originalPlatform = DeviceGuideExportPlatform.instance;
    if (kIsWeb) UnsupportedDeviceGuideExport.registerWith();
    addTearDown(() => DeviceGuideExportPlatform.instance = originalPlatform);
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = MemoryReviewRepository([], latency: Duration.zero, viewer: const ReviewViewer());

    // Use the actual plugin adapter, without replacing its channel or result.
    // Chrome has no native PDF implementation and must take its fallback path.
    await tester.pumpWidget(
      DeviceGuideMobileApp(
        repository: repository,
        viewer: const ReviewViewer(),
        exporter: const NativeDeviceGuideExport(),
      ),
    );
    await tester.pumpAndSettle();
    final exportButton = find.text('Sačuvaj vodič (PDF)').first;
    await tester.ensureVisible(exportButton);
    await tester.tap(exportButton);
    // The actual channel can complete through the engine outside fake async.
    // Give that reply a bounded amount of real time on both VM and Chrome.
    final unavailable = find.text('Čuvanje PDF vodiča je dostupno u Android aplikaciji.');
    for (var attempt = 0; attempt < 30 && unavailable.evaluate().isEmpty; attempt++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pumpAndSettle();

    expect(unavailable, findsOneWidget);
    expect(find.text('Čuvanje…'), findsNothing);
    expect(find.text('PDF vodič je sačuvan na izabranoj lokaciji.'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Recenzije'));
    await tester.pumpAndSettle();
    expect(find.text('Još nema recenzija.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
