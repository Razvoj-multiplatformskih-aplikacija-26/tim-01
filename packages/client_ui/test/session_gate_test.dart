import 'dart:async';
import 'dart:convert';

import 'package:client_ui/client_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const token = 'stored-native-token';

  http.Response sessionResponse({String role = 'mobile'}) => http.Response(
    jsonEncode({
      'user': {'id': 'mobile-4', 'email': 'mobile4@example.test', 'role': role},
      'expiresAt': DateTime.now().toUtc().add(const Duration(hours: 1)).toIso8601String(),
    }),
    200,
  );

  Widget gate(
    http.Client transport,
    SessionTokenStore tokens, {
    SessionTokenStore? profiles,
    Future<void> Function()? leaving,
    Future<void> Function()? discarding,
    Future<void> Function(String owner)? discardingOwner,
    VoidCallback? onHostDisposed,
  }) => ReviewSessionGate(
    mobile: true,
    apiBaseUrl: 'http://localhost:8080',
    theme: ThemeData(),
    transport: transport,
    tokenStore: tokens,
    sessionStore: profiles,
    onLeavingSession: leaving,
    onDiscardingCachedSession: discardingOwner != null
        ? (_, viewer) => discardingOwner(viewer.id!.value)
        : discarding == null
        ? null
        : (_, _) => discarding(),
    builder: (repository, viewer) => _HostProbe(
      onDispose: onHostDisposed,
      child: MaterialApp(
        home: Scaffold(
          appBar: AppBar(actions: const [SessionMenuButton()]),
          body: Text('Korisnik: ${viewer.id?.value}'),
        ),
      ),
    ),
  );

  testWidgets('expiry disables login until old owner cleanup and token removal finish', (tester) async {
    final cleanup = Completer<void>();
    final tokens = _Tokens(token);
    final response = jsonDecode(sessionResponse().body) as Map<String, Object?>;
    response['expiresAt'] = DateTime.now().add(const Duration(seconds: 2)).toUtc().toIso8601String();
    await tester.pumpWidget(
      gate(MockClient((_) async => http.Response(jsonEncode(response), 200)), tokens, leaving: () => cleanup.future),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Korisnik: mobile-4'), findsNothing);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Prijavi se')).onPressed, isNull);
    cleanup.complete();
    await tester.pumpAndSettle();
    expect(tokens.value, isNull);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Prijavi se')).onPressed, isNotNull);
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: kIsWeb);

  testWidgets('guest entry after failed restore removes stale native credentials', (tester) async {
    final tokens = _Tokens(token);
    await tester.pumpWidget(gate(MockClient((_) async => throw http.ClientException('offline')), tokens));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nastavi bez prijave'));
    await tester.pumpAndSettle();
    expect(tokens.value, isNull);
    expect(find.text('Korisnik: null'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: kIsWeb);

  testWidgets('native restart offline restores the cached owner and logout removes the profile', (tester) async {
    final tokens = _Tokens(token);
    final profiles = _Tokens(null);
    await tester.pumpWidget(gate(MockClient((_) async => sessionResponse()), tokens, profiles: profiles));
    await tester.pumpAndSettle();
    expect(profiles.value, contains('mobile-4'));
    expect(profiles.value, isNot(contains(token)));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      gate(MockClient((_) async => throw http.ClientException('offline')), tokens, profiles: profiles),
    );
    await tester.pumpAndSettle();
    expect(find.text('Korisnik: mobile-4'), findsOneWidget);
    await tester.tap(find.byTooltip('Odjavi se'));
    await tester.pumpAndSettle();
    expect(tokens.value, isNull);
    expect(profiles.value, isNull);
    expect(find.textContaining('Server nije potvrdio odjavu'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: kIsWeb);

  for (final failure in {
    '503 unknown JSON': http.Response('{"code":"unknown_server_error"}', 503),
    '503 HTML': http.Response('<html>Service unavailable</html>', 503),
    '408': http.Response('{"code":"request_timeout"}', 408),
    '429': http.Response('{"code":"rate_limited"}', 429),
  }.entries) {
    testWidgets('native restart restores the cached owner after ${failure.key}', (tester) async {
      final tokens = _Tokens(token);
      final profiles = _Tokens(null);
      await tester.pumpWidget(gate(MockClient((_) async => sessionResponse()), tokens, profiles: profiles));
      await tester.pumpAndSettle();
      expect(find.text('Korisnik: mobile-4'), findsOneWidget);
      final saved = profiles.value;
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(gate(MockClient((_) async => failure.value), tokens, profiles: profiles));
      await tester.pumpAndSettle();
      expect(find.text('Korisnik: mobile-4'), findsOneWidget);
      expect(tokens.value, token);
      expect(profiles.value, saved);
      await tester.pumpWidget(const SizedBox.shrink());
    }, skip: kIsWeb);
  }

  testWidgets('a native 401 HTML restore removes the cached owner instead of authorizing offline access', (
    tester,
  ) async {
    final tokens = _Tokens(token);
    final profiles = _Tokens(null);
    await tester.pumpWidget(gate(MockClient((_) async => sessionResponse()), tokens, profiles: profiles));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    final discarded = <String>[];
    await tester.pumpWidget(
      gate(
        MockClient((_) async => http.Response('<html>Unauthorized</html>', 401)),
        tokens,
        profiles: profiles,
        discardingOwner: (owner) async => discarded.add(owner),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Korisnik: mobile-4'), findsNothing);
    expect(find.text('Prijavi se'), findsOneWidget);
    expect(discarded, ['mobile-4']);
    expect(tokens.value, isNull);
    expect(profiles.value, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      gate(MockClient((_) async => throw http.ClientException('offline')), tokens, profiles: profiles),
    );
    await tester.pumpAndSettle();
    expect(find.text('Korisnik: mobile-4'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: kIsWeb);

  for (final status in [400, 403, 404]) {
    testWidgets('native restore never falls back to the cached owner for HTTP $status', (tester) async {
      final tokens = _Tokens(token);
      final profiles = _Tokens(null);
      await tester.pumpWidget(gate(MockClient((_) async => sessionResponse()), tokens, profiles: profiles));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        gate(
          MockClient((_) async => http.Response('{"code":"server_unavailable"}', status)),
          tokens,
          profiles: profiles,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Korisnik: mobile-4'), findsNothing);
      expect(find.text('Prijavi se'), findsOneWidget);
      if (status == 403) {
        expect(tokens.value, isNull);
        expect(profiles.value, isNull);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    }, skip: kIsWeb);
  }

  testWidgets('expired saved profile cannot authorize offline access', (tester) async {
    final tokens = _Tokens(token);
    final profiles = _Tokens(null);
    await tester.pumpWidget(gate(MockClient((_) async => sessionResponse()), tokens, profiles: profiles));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    final profile = jsonDecode(profiles.value!) as Map<String, Object?>;
    profile['expiresAt'] = DateTime.now().subtract(const Duration(minutes: 1)).toUtc().toIso8601String();
    profiles.value = jsonEncode(profile);
    await tester.pumpWidget(
      gate(MockClient((_) async => throw http.ClientException('offline')), tokens, profiles: profiles),
    );
    await tester.pumpAndSettle();
    expect(find.text('Korisnik: mobile-4'), findsNothing);
    expect(find.text('Prijavi se'), findsOneWidget);
    expect(tokens.value, isNull);
    expect(profiles.value, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: kIsWeb);

  testWidgets('a token from another login never restores the previous offline owner', (tester) async {
    final tokens = _Tokens(token);
    final profiles = _Tokens(null);
    await tester.pumpWidget(gate(MockClient((_) async => sessionResponse()), tokens, profiles: profiles));
    await tester.pumpAndSettle();
    expect(find.text('Korisnik: mobile-4'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    // A terminated secure-storage update can leave a new token with old metadata.
    tokens.value = 'credential-for-a-different-login';
    await tester.pumpWidget(
      gate(MockClient((_) async => throw http.ClientException('offline')), tokens, profiles: profiles),
    );
    await tester.pumpAndSettle();
    expect(find.text('Korisnik: mobile-4'), findsNothing);
    expect(find.text('Prijavi se'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: kIsWeb);

  testWidgets('expired credentials with a corrupt saved profile are safely removed', (tester) async {
    final tokens = _Tokens(token);
    final profiles = _Tokens('{broken-profile');
    await tester.pumpWidget(
      gate(
        MockClient((_) async => http.Response('{"code":"session_expired"}', 401)),
        tokens,
        profiles: profiles,
        discarding: () async {},
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tokens.value, isNull);
    expect(profiles.value, isNull);
    expect(find.text('Prijavi se'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: kIsWeb);

  testWidgets('failed cache cleanup on restore still removes expired credentials without an uncaught error', (
    tester,
  ) async {
    final tokens = _Tokens(token);
    final profiles = _Tokens(null);
    await tester.pumpWidget(gate(MockClient((_) async => sessionResponse()), tokens, profiles: profiles));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      gate(
        MockClient((_) async => http.Response('{"code":"session_expired"}', 401)),
        tokens,
        profiles: profiles,
        discarding: () async => throw StateError('storage unavailable'),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tokens.value, isNull);
    expect(profiles.value, isNull);
    expect(find.textContaining('Lokalni podaci nisu mogli potpuno da se uklone'), findsOneWidget);
    expect(find.text('Prijavi se'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: kIsWeb);

  testWidgets('successful server logout cannot claim success when local deletion fails', (tester) async {
    final tokens = _Tokens(token, failClear: true);
    final profiles = _Tokens(null);
    final transport = MockClient(
      (request) async => request.method == 'GET' ? sessionResponse() : http.Response('', 204),
    );
    await tester.pumpWidget(gate(transport, tokens, profiles: profiles));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Odjavi se'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Odjava nije završena.'), findsOneWidget);
    expect(find.text('Ponovi odjavu'), findsOneWidget);
    expect(find.text('Korisnik: mobile-4'), findsNothing);
    expect(find.text('Prijavi se'), findsNothing);
    expect(find.text('Nastavi bez prijave'), findsNothing);
    // Each storage entry is erased independently, even when the token key fails.
    expect(profiles.value, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      gate(MockClient((_) async => throw http.ClientException('offline')), tokens, profiles: profiles),
    );
    await tester.pumpAndSettle();
    expect(find.text('Korisnik: mobile-4'), findsNothing);
    expect(find.text('Prijavi se'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: kIsWeb);

  testWidgets('restores a session and revokes it before completing logout', (tester) async {
    final tokens = _Tokens(token);
    final requests = <http.Request>[];
    final logout = Completer<http.Response>();
    final transport = MockClient((request) async {
      requests.add(request);
      expect(request.url.path, '/api/session');
      if (!kIsWeb) expect(request.headers['Authorization'], 'Bearer $token');
      if (request.method == 'GET') return sessionResponse();
      expect(request.method, 'DELETE');
      return logout.future;
    });

    await tester.pumpWidget(gate(transport, tokens));
    await tester.pumpAndSettle();
    expect(find.text('Korisnik: mobile-4'), findsOneWidget);

    await tester.tap(find.byTooltip('Odjavi se'));
    await tester.pump();
    expect(find.text('Korisnik: mobile-4'), kIsWeb ? findsOneWidget : findsNothing);
    if (!kIsWeb) expect(tokens.value, token);
    logout.complete(http.Response('', 204));
    await tester.pumpAndSettle();
    expect(requests.map((request) => request.method), ['GET', 'DELETE']);
    if (!kIsWeb) expect(tokens.value, isNull);
    expect(find.text('Prijavi se'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('native offline logout clears the saved token and does not restore it', (tester) async {
    final tokens = _Tokens(token);
    final transport = MockClient((request) async {
      if (request.method == 'GET') return sessionResponse();
      throw http.ClientException('server stopped');
    });

    await tester.pumpWidget(gate(transport, tokens));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Odjavi se'));
    await tester.pumpAndSettle();

    expect(tokens.value, isNull);
    expect(find.text('Prijavi se'), findsOneWidget);
    expect(find.textContaining('Server nije potvrdio odjavu'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    final nextTransport = MockClient((request) async => throw StateError('No saved session should be restored'));
    await tester.pumpWidget(gate(nextTransport, tokens));
    await tester.pumpAndSettle();
    expect(find.text('Prijavi se'), findsOneWidget);
    expect(find.text('Korisnik: mobile-4'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: kIsWeb);

  testWidgets('failed token removal retires the host and retries cleanup with the retained owner', (tester) async {
    final tokens = _Tokens(token, failClear: true);
    final profiles = _Tokens(null);
    var serverAvailable = false;
    var shutdownCalls = 0;
    var hostDisposed = false;
    Future<void> Function()? leave = () async => shutdownCalls++;
    final discarded = <String>[];
    final retryCleanup = Completer<void>();
    final transport = MockClient((request) async {
      if (request.method == 'GET') return sessionResponse();
      expect(request.headers['Authorization'], 'Bearer $token');
      if (!serverAvailable) throw http.ClientException('server stopped');
      return http.Response('', 204);
    });

    await tester.pumpWidget(
      gate(
        transport,
        tokens,
        profiles: profiles,
        leaving: () async => leave?.call(),
        onHostDisposed: () {
          hostDisposed = true;
          leave = null;
        },
        discardingOwner: (owner) async {
          discarded.add(owner);
          await retryCleanup.future;
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Odjavi se'));
    await tester.pumpAndSettle();
    expect(tokens.value, token);
    expect(profiles.value, isNull);
    expect(hostDisposed, isTrue);
    expect(shutdownCalls, 1);
    expect(find.text('Korisnik: mobile-4'), findsNothing);
    expect(find.textContaining('Odjava nije završena.'), findsOneWidget);
    expect(find.text('Prijavi se'), findsNothing);
    expect(find.text('Nastavi bez prijave'), findsNothing);

    serverAvailable = true;
    tokens.failClear = false;
    await tester.tap(find.text('Ponovi odjavu'));
    await tester.pump();
    expect(discarded, ['mobile-4']);
    expect(shutdownCalls, 1);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Ponovi odjavu')).onPressed, isNull);
    expect(find.text('Prijavi se'), findsNothing);
    retryCleanup.complete();
    await tester.pumpAndSettle();
    expect(tokens.value, isNull);
    expect(find.text('Prijavi se'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: kIsWeb);

  testWidgets('failed owner cleanup can be retried after the old host has been disposed', (tester) async {
    final tokens = _Tokens(token);
    final profiles = _Tokens(null);
    var hostDisposed = false;
    var retries = 0;
    var privateCache = true;
    await tester.pumpWidget(
      gate(
        MockClient((request) async => request.method == 'GET' ? sessionResponse() : http.Response('', 204)),
        tokens,
        profiles: profiles,
        leaving: () async => throw StateError('first cache cleanup failed'),
        onHostDisposed: () => hostDisposed = true,
        discardingOwner: (owner) async {
          expect(owner, 'mobile-4');
          expect(hostDisposed, isTrue);
          retries++;
          if (retries == 1) throw StateError('cache still unavailable');
          privateCache = false;
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Odjavi se'));
    await tester.pumpAndSettle();
    expect(hostDisposed, isTrue);
    expect(tokens.value, token);
    expect(find.text('Prijavi se'), findsNothing);
    await tester.tap(find.text('Ponovi odjavu'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Odjava nije završena.'), findsOneWidget);
    expect(tokens.value, token);
    expect(privateCache, isTrue);
    await tester.tap(find.text('Ponovi odjavu'));
    await tester.pumpAndSettle();
    expect(retries, 2);
    expect(privateCache, isFalse);
    expect(tokens.value, isNull);
    expect(profiles.value, isNull);
    expect(find.text('Prijavi se'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: kIsWeb);

  testWidgets('failed profile removal keeps recovery closed to login until scoped retry succeeds', (tester) async {
    final tokens = _Tokens(token);
    final profiles = _Tokens(null, failClear: true);
    final discarded = <String>[];
    await tester.pumpWidget(
      gate(
        MockClient((request) async => request.method == 'GET' ? sessionResponse() : http.Response('', 204)),
        tokens,
        profiles: profiles,
        discardingOwner: (owner) async => discarded.add(owner),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Odjavi se'));
    await tester.pumpAndSettle();
    expect(tokens.value, isNull);
    expect(profiles.value, contains('mobile-4'));
    expect(find.text('Korisnik: mobile-4'), findsNothing);
    expect(find.text('Prijavi se'), findsNothing);
    profiles.failClear = false;
    await tester.tap(find.text('Ponovi odjavu'));
    await tester.pumpAndSettle();
    expect(discarded, ['mobile-4']);
    expect(profiles.value, isNull);
    expect(find.text('Prijavi se'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: kIsWeb);

  testWidgets('an in-flight 401 cannot expire the retained owner during logout recovery', (tester) async {
    final tokens = _Tokens(token, failClear: true);
    final profiles = _Tokens(null);
    final cleanup = Completer<void>();
    final staleResponse = Completer<http.Response>();
    var cleanupCalls = 0;
    Future<void>? loading;
    final discarded = <String>[];
    await tester.pumpWidget(
      ReviewSessionGate(
        mobile: true,
        apiBaseUrl: 'http://localhost:8080',
        theme: ThemeData(),
        tokenStore: tokens,
        sessionStore: profiles,
        transport: MockClient((request) async {
          if (request.url.path == '/api/reviews') return staleResponse.future;
          return request.method == 'GET' ? sessionResponse() : http.Response('', 204);
        }),
        onLeavingSession: () {
          cleanupCalls++;
          return cleanup.future;
        },
        onDiscardingCachedSession: (_, viewer) async => discarded.add(viewer.id!.value),
        builder: (repository, viewer) {
          loading ??= () async {
            try {
              await repository.loadReviews();
            } on Object {
              // The request belongs to the host that logout is retiring.
            }
          }();
          return MaterialApp(
            home: Scaffold(
              appBar: AppBar(actions: const [SessionMenuButton()]),
              body: Text('Korisnik: ${viewer.id?.value}'),
            ),
          );
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Odjavi se'));
    await tester.pump();
    staleResponse.complete(http.Response('{"code":"session_expired"}', 401));
    await tester.pump();
    await loading;
    expect(cleanupCalls, 1);
    expect(find.text('Prijavi se'), findsNothing);
    cleanup.complete();
    await tester.pumpAndSettle();
    expect(cleanupCalls, 1);
    expect(find.textContaining('Odjava nije završena.'), findsOneWidget);
    tokens.failClear = false;
    await tester.tap(find.text('Ponovi odjavu'));
    await tester.pumpAndSettle();
    expect(discarded, ['mobile-4']);
    expect(tokens.value, isNull);
    expect(find.text('Prijavi se'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: kIsWeb);

  testWidgets('web keeps the session when server logout cannot clear its cookie', (tester) async {
    final tokens = _Tokens(null);
    final transport = MockClient((request) async {
      if (request.method == 'GET') return sessionResponse();
      throw http.ClientException('server stopped');
    });

    await tester.pumpWidget(gate(transport, tokens));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Odjavi se'));
    await tester.pumpAndSettle();

    expect(find.text('Korisnik: mobile-4'), findsOneWidget);
    expect(find.text('Odjava nije uspela. Pokušajte ponovo.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: !kIsWeb);

  testWidgets('an unknown server role is refused with a role message', (tester) async {
    final tokens = _Tokens(token);
    final transport = MockClient((request) async => sessionResponse(role: 'future-role'));

    await tester.pumpWidget(gate(transport, tokens));
    await tester.pumpAndSettle();
    expect(find.text('Prijavite se korisničkim nalogom za mobilnu aplikaciju.'), findsOneWidget);
    expect(find.text('Korisnik: mobile-4'), findsNothing);
    if (!kIsWeb) expect(tokens.value, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

final class _HostProbe extends StatefulWidget {
  const _HostProbe({required this.child, this.onDispose});

  final Widget child;
  final VoidCallback? onDispose;

  @override
  State<_HostProbe> createState() => _HostProbeState();
}

final class _HostProbeState extends State<_HostProbe> {
  @override
  void dispose() {
    widget.onDispose?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

final class _Tokens implements SessionTokenStore {
  _Tokens(this.value, {this.failClear = false});

  String? value;
  bool failClear;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> save(String token) async {
    value = token;
  }

  @override
  Future<void> clear() async {
    if (failClear) throw StateError('Storage unavailable');
    value = null;
  }
}
