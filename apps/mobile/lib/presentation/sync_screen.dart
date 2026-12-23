import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'offline_scope.dart';

final class SyncScreen extends StatelessWidget {
  const SyncScreen({super.key});

  String _kind(String kind) => switch (kind) {
    'createReview' => 'Nova recenzija',
    'editReview' => 'Izmena recenzije',
    'setFavorite' => 'Omiljeni uređaj',
    _ => 'Izmena',
  };

  @override
  Widget build(BuildContext context) {
    final store = OfflineScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Slanje i obaveštenja')),
      body: store == null
          ? const Center(child: Text('Ovaj režim nema red slanja.'))
          : StreamBuilder<ReviewSyncState>(
              stream: store.watchSyncState(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('Red slanja trenutno nije dostupan. Ponovo pokrenite aplikaciju.'));
                }
                final state = snapshot.data ?? const ReviewSyncState();
                return ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const Text(
                      'Izmene ostaju sačuvane posle zatvaranja aplikacije. Pri odjavi neposlate izmene ostaju vezane za vaš nalog i nastavljaju se posle ponovne prijave. Šalju se automatski dok ste prijavljeni na svoj nalog.',
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: state.phase == ReviewSyncPhase.syncing ? null : () => store.sync(force: true),
                      icon: const Icon(Icons.sync),
                      label: const Text('Pokušaj ponovo'),
                    ),
                    const SizedBox(height: 20),
                    Text('Čeka slanje (${state.pending.length})', style: Theme.of(context).textTheme.titleLarge),
                    if (state.pending.isEmpty) const Text('Sve izmene su poslate.'),
                    for (final operation in state.pending)
                      ListTile(
                        leading: const Icon(Icons.schedule),
                        title: Text(_kind(operation.kind)),
                        subtitle: Text('${operation.entityId}\nPokušaja: ${operation.attempts}'),
                      ),
                    const Divider(height: 32),
                    Text('Odbijene izmene (${state.rejected.length})', style: Theme.of(context).textTheme.titleLarge),
                    if (state.rejected.isEmpty) const Text('Nema odbijenih izmena.'),
                    for (final rejection in state.rejected)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_kind(rejection.kind), style: Theme.of(context).textTheme.titleMedium),
                              Text(rejection.message),
                              const Text(
                                'Prikaz je vraćen na stanje servera. Sačuvajte tekst za novi nacrt ili pregledajte osveženu recenziju.',
                              ),
                              if (rejection.originalPayload['title'] case final String title) ...[
                                const SizedBox(height: 8),
                                Text('Vaš naslov: $title'),
                                Text('Vaš tekst: ${rejection.originalPayload['body'] ?? ''}'),
                                TextButton.icon(
                                  onPressed: () async {
                                    await Clipboard.setData(
                                      ClipboardData(text: '$title\n${rejection.originalPayload['body'] ?? ''}'),
                                    );
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('Tekst je kopiran. Možete ga uneti u novi nacrt.'),
                                        ),
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.copy),
                                  label: const Text('Kopiraj moj tekst'),
                                ),
                              ],
                              TextButton(
                                onPressed: () => store.dismissRejection(rejection.operationId),
                                child: const Text('U redu'),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
    );
  }
}
