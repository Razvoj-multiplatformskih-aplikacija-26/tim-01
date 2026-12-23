import 'package:client_ui/client_ui.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../data/demo_devices.dart';
import 'offline_scope.dart';

final class CatalogScreen extends StatelessWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vodič za uređaje'), actions: const [SessionMenuButton()]),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: demoDevices.length + 1,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pronađite odgovarajući uređaj', style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 8),
                    const Text('Pogledajte uređaje u katalogu i iskustva drugih korisnika.'),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => context.go('/reviews'),
                      icon: const Icon(Icons.reviews_outlined),
                      label: const Text('Pogledaj recenzije'),
                    ),
                  ],
                ),
              ),
            );
          }
          final device = demoDevices[index - 1];
          return _DeviceCard(device: device);
        },
      ),
    );
  }
}

final class _DeviceCard extends StatefulWidget {
  const _DeviceCard({required this.device});
  final Device device;
  @override
  State<_DeviceCard> createState() => _DeviceCardState();
}

final class _DeviceCardState extends State<_DeviceCard> {
  var _exporting = false;

  Future<void> _export() async {
    setState(() => _exporting = true);
    final device = widget.device;
    ExportResult result;
    try {
      result = await context.read<DeviceGuideExport>().exportDeviceGuide(
        DeviceGuideDocument(
          title: device.name,
          category: device.category,
          description: device.description,
          fileName: '${device.id.value}-vodic.pdf',
          tips: const [
            'Pre upotrebe pročitajte uputstvo proizvođača za tačan model.',
            'Uređaj isključite iz napajanja pre održavanja.',
            'Čišćenje i zamenu filtera radite prema uputstvu proizvođača.',
          ],
        ),
      );
    } on Object {
      result = ExportResult.failed;
    }
    if (!mounted) return;
    setState(() => _exporting = false);
    final message = switch (result) {
      ExportResult.saved => 'PDF vodič je sačuvan na izabranoj lokaciji.',
      ExportResult.cancelled => 'Čuvanje je otkazano. Možete nastaviti sa radom.',
      ExportResult.permissionDenied => 'Pristup izabranoj lokaciji nije dozvoljen. Izaberite drugu lokaciju.',
      ExportResult.unsupported => 'Čuvanje PDF vodiča je dostupno u Android aplikaciji.',
      ExportResult.failed || ExportResult.unknown => 'Vodič nije sačuvan. Pokušajte ponovo.',
    };
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final device = widget.device;
    final store = OfflineScope.of(context);
    final viewer = context.read<ReviewViewer>();
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.air)),
            title: Text(device.name),
            subtitle: Text('${device.category}\n${device.description}'),
            isThreeLine: true,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              spacing: 8,
              children: [
                if (store != null && viewer.id != null)
                  StreamBuilder<Set<String>>(
                    stream: store.watchFavoriteIds(),
                    builder: (context, snapshot) {
                      final selected = snapshot.data?.contains(device.id.value) == true;
                      return StreamBuilder<ReviewSyncState>(
                        stream: store.watchSyncState(),
                        builder: (context, sync) {
                          final pending =
                              sync.data?.pending.any((operation) => operation.entityId == device.id.value) == true;
                          return TextButton.icon(
                            onPressed: pending
                                ? null
                                : () async {
                                    try {
                                      await store.setFavorite(device.id, !selected);
                                    } on Object {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Izmena nije sačuvana. Pokušajte ponovo.')),
                                        );
                                      }
                                    }
                                  },
                            icon: Icon(selected ? Icons.favorite : Icons.favorite_border),
                            label: Text(
                              pending
                                  ? 'Omiljeni · čeka slanje'
                                  : selected
                                  ? 'Omiljeni uređaj'
                                  : 'Sačuvaj omiljeni',
                            ),
                          );
                        },
                      );
                    },
                  ),
                TextButton.icon(
                  onPressed: _exporting ? null : _export,
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: Text(_exporting ? 'Čuvanje…' : 'Sačuvaj vodič (PDF)'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
