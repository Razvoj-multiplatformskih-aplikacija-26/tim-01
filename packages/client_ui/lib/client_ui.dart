import 'dart:async';
import 'dart:convert';

import 'package:api_client/api_client.dart';
import 'package:api_mapping/api_mapping.dart';
import 'package:crypto/crypto.dart';
import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'src/transport.dart' if (dart.library.js_interop) 'src/transport_web.dart';

abstract interface class SessionTokenStore {
  Future<String?> read();
  Future<void> save(String token);
  Future<void> clear();
}

final class PlatformSessionTokenStore implements SessionTokenStore {
  const PlatformSessionTokenStore(this.key);

  final String key;
  static const _storage = FlutterSecureStorage();

  @override
  Future<String?> read() => _storage.read(key: key);

  @override
  Future<void> save(String token) => _storage.write(key: key, value: token);

  @override
  Future<void> clear() => _storage.delete(key: key);
}

class ReviewSessionGate extends StatefulWidget {
  const ReviewSessionGate({
    required this.mobile,
    required this.apiBaseUrl,
    required this.theme,
    required this.builder,
    this.transport,
    this.tokenStore,
    this.sessionStore,
    this.onLeavingSession,
    this.onDiscardingCachedSession,
    super.key,
  });

  final bool mobile;
  final String apiBaseUrl;
  final ThemeData theme;
  final Widget Function(HttpReviewRepository repository, ReviewViewer viewer) builder;

  /// Owned by this gate and closed when the gate is disposed.
  final http.Client? transport;

  /// Native token storage; browser sessions use an HttpOnly cookie.
  final SessionTokenStore? tokenStore;

  /// Native profile stored separately from the credential; never trusted by the server.
  final SessionTokenStore? sessionStore;
  final Future<void> Function()? onLeavingSession;
  final Future<void> Function(HttpReviewRepository repository, ReviewViewer viewer)? onDiscardingCachedSession;

  @override
  State<ReviewSessionGate> createState() => _ReviewSessionGateState();
}

class _ReviewSessionGateState extends State<ReviewSessionGate> {
  late final ReviewApi _api;
  late final HttpReviewRepository _repository;
  late final SessionTokenStore? _tokens;
  late final SessionTokenStore? _profiles;
  final _email = TextEditingController();
  final _password = TextEditingController();
  SessionResponse? _session;
  Timer? _expiry;
  var _working = true;
  var _guest = false;
  var _logoutRecovery = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    final name = widget.mobile ? 'mobile' : (kIsWeb ? 'web' : 'backoffice');
    _api = ReviewApi(
      Uri.parse(widget.apiBaseUrl),
      clientName: name,
      transport: widget.transport ?? platformHttpClient(),
    )..onSessionExpired = _expireSession;
    const delay = int.fromEnvironment('KT2_DEMO_DELAY_MS');
    const empty = bool.fromEnvironment('KT2_DEMO_EMPTY');
    _repository = HttpReviewRepository(
      _api,
      demoDelay: const Duration(milliseconds: delay),
      demoQuery: empty ? 'kt2-demo-empty-8cf2ad7f' : null,
    );
    _tokens = kIsWeb ? null : widget.tokenStore ?? PlatformSessionTokenStore('device-guide-$name-session');
    _profiles = !widget.mobile || kIsWeb
        ? null
        : widget.sessionStore ??
              (widget.tokenStore == null ? PlatformSessionTokenStore('device-guide-$name-profile') : null);
    unawaited(_restore());
  }

  @override
  void dispose() {
    _expiry?.cancel();
    _api.close();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _restore() async {
    try {
      _api.bearerToken = await _tokens?.read();
      if (kIsWeb || _api.bearerToken != null) {
        final session = await _api.restoreSession();
        if (_acceptsRole(session)) {
          await _saveProfile(session);
          _setSession(session);
        } else {
          await _discardStoredSession();
          if (mounted) _message = _wrongRoleMessage;
        }
      }
    } on ApiProblem catch (problem) {
      if (problem.domainError is SessionExpired || problem.statusCode == 401 || problem.statusCode == 403) {
        final hadToken = _api.bearerToken != null || hadBrowserSession();
        final cleared = await _discardStoredSession();
        if (hadToken && mounted) {
          _message = cleared
              ? 'Prijava je istekla. Neposlate izmene su sačuvane za ovaj nalog; nastavljaju se posle ponovne prijave.'
              : 'Prijava je istekla. Lokalni podaci nisu mogli potpuno da se uklone. Neposlate izmene su sačuvane za ovaj nalog.';
        }
      } else if (mounted) {
        final status = problem.statusCode;
        final transient = status == null
            ? problem.domainError is ServerUnavailable
            : status >= 500 || status == 408 || status == 429;
        if (transient && await _restoreOfflineProfile()) {
          _message = null;
        } else {
          _message = _messageFor(problem);
        }
      }
    } on Object {
      if (mounted) _message = 'Prijava nije mogla da se učita.';
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _saveProfile(SessionResponse session) async {
    final profile = session.toJson()..remove('token');
    final token = _api.bearerToken;
    if (token != null) profile['credentialHash'] = sha256.convert(utf8.encode(token)).toString();
    await _profiles?.save(jsonEncode(profile));
  }

  Future<bool> _restoreOfflineProfile() async {
    if (_api.bearerToken == null || _profiles == null) return false;
    try {
      final saved = await _profiles.read();
      if (saved == null) return false;
      final profile = jsonDecode(saved) as Map<String, Object?>;
      // Token and metadata occupy separate secure-storage entries. An
      // interrupted update must never combine one account's token with another
      // account's cached identity or outbox. The profile contains no credential.
      if (profile['credentialHash'] != sha256.convert(utf8.encode(_api.bearerToken!)).toString()) return false;
      final session = SessionResponse.fromJson(profile);
      if (!_acceptsRole(session)) return false;
      if (!session.expiresAt.isAfter(DateTime.now())) {
        await _discardStoredSession();
        return false;
      }
      _setSession(session);
      return true;
    } on Object {
      return false;
    }
  }

  Future<bool> _discardStoredSession() async {
    var cacheCleared = true;
    try {
      await _discardSavedProfile();
    } on Object {
      cacheCleared = false;
    }
    final credentialsCleared = await _clearToken();
    return cacheCleared && credentialsCleared;
  }

  Future<void> _discardSavedProfile() async {
    final saved = await _profiles?.read();
    if (saved == null) return;
    final SessionResponse session;
    try {
      session = SessionResponse.fromJson(jsonDecode(saved) as Map<String, Object?>);
    } on Object {
      // Invalid metadata cannot authorize an offline identity, and must not
      // prevent expired credentials from being removed or guest mode opening.
      await _profiles?.clear();
      return;
    }
    // Cleanup is scoped by identity even if the previous role was revoked.
    await widget.onDiscardingCachedSession?.call(_repository, ReviewViewer(id: UserId(session.id)));
  }

  void _setSession(SessionResponse session) {
    if (!mounted) return;
    _expiry?.cancel();
    rememberBrowserSession(true);
    _expiry = Timer(session.expiresAt.difference(DateTime.now()), _expireSession);
    setState(() {
      _session = session;
      _guest = false;
      _message = null;
    });
  }

  Future<bool> _clearToken() async {
    _api.bearerToken = null;
    rememberBrowserSession(false);
    var cleared = true;
    try {
      await _tokens?.clear();
    } on Object {
      cleared = false;
    }
    try {
      await _profiles?.clear();
    } on Object {
      cleared = false;
    }
    return cleared;
  }

  void _expireSession() {
    if (!mounted || _session == null || _logoutRecovery) return;
    _expiry?.cancel();
    setState(() {
      _session = null;
      _guest = false;
      _working = true;
      _message =
          'Prijava je istekla. Neposlate izmene su sačuvane za ovaj nalog; nastavljaju se posle ponovne prijave.';
    });
    unawaited(_finishExpiry());
  }

  Future<void> _finishExpiry() async {
    try {
      await widget.onLeavingSession?.call();
    } on Object {
      if (mounted) _message = 'Prijava je istekla. Lokalni podaci nisu mogli potpuno da se uklone.';
    } finally {
      await _clearToken();
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _login() async {
    if (_working) return;
    final email = _email.text.trim();
    if (email.isEmpty || _password.text.isEmpty) {
      setState(() => _message = 'Unesite e-adresu i lozinku.');
      return;
    }
    setState(() {
      _working = true;
      _message = null;
    });
    try {
      final session = await _api.login(email, _password.text);
      if (!_acceptsRole(session)) {
        if (mounted) _message = _wrongRoleMessage;
        return;
      }
      final token = session.token;
      if (!kIsWeb && token == null) throw const FormatException('Missing session token');
      if (token != null) {
        _api.bearerToken = token;
        await _tokens?.save(token);
      }
      if (!mounted) return;
      _password.clear();
      await _saveProfile(session);
      _setSession(session);
    } on ApiProblem catch (problem) {
      if (mounted) _message = _messageFor(problem);
    } on Object {
      await _clearToken();
      if (mounted) _message = 'Prijava nije mogla da se sačuva.';
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _logout() async {
    if (_working) return;
    final recovering = _logoutRecovery;
    setState(() {
      _working = true;
      _message = null;
      // Native cleanup retires the host permanently. Keep the verified owner
      // for scoped retries, but never expose that stopped host as signed in.
      if (!kIsWeb) _logoutRecovery = true;
    });
    _expiry?.cancel();
    try {
      await _performLogout(recovering: recovering);
    } on Object {
      if (kIsWeb) rethrow;
      if (mounted) {
        setState(() {
          _message = 'Odjava nije završena. Lokalna prijava nije mogla potpuno da se ukloni. Ponovite odjavu da biste nastavili.';
        });
      }
    } finally {
      if (mounted) {
        final session = _session;
        if (session != null && !_logoutRecovery) {
          _expiry = Timer(session.expiresAt.difference(DateTime.now()), _expireSession);
        }
        setState(() => _working = false);
      }
    }
  }

  Future<void> _performLogout({required bool recovering}) async {
    final session = _session;
    if (recovering && session != null && widget.onDiscardingCachedSession != null) {
      // The old host was disposed when recovery opened. Its lifecycle callback
      // can no longer identify an owner, and the saved profile may already have
      // been erased, so retry using the identity retained by this gate.
      await widget.onDiscardingCachedSession!.call(_repository, ReviewViewer(id: UserId(session.id)));
    } else {
      await widget.onLeavingSession?.call();
    }
    String? warning;
    try {
      await _api.logout();
    } on Object catch (error) {
      final alreadyExpired = error is ApiProblem && error.domainError is SessionExpired;
      if (!alreadyExpired) {
        // Only a server response can clear the browser's HttpOnly cookie.
        if (kIsWeb) rethrow;
        warning = 'Odjavljeni ste sa ovog uređaja. Server nije potvrdio odjavu jer zahtev nije uspeo. Neposlate izmene su sačuvane za ovaj nalog; nastavljaju se posle ponovne prijave.';
      }
    }
    final token = _api.bearerToken;
    final tokenCleared = await _clearToken();
    if (!tokenCleared) {
      _api.bearerToken = token;
      throw StateError('Local credential removal was not confirmed');
    }
    _expiry?.cancel();
    if (!mounted) return;
    setState(() {
      _session = null;
      _guest = false;
      _logoutRecovery = false;
      _message = warning;
    });
  }

  Future<void> _continueAsGuest() async {
    if (_working) return;
    setState(() => _working = true);
    try {
      if (kIsWeb) await _api.logout();
      await _discardSavedProfile();
      if (!await _clearToken()) throw StateError('Credential cleanup failed');
      if (mounted) {
        setState(() {
          _guest = true;
          _message = null;
        });
      }
    } on Object {
      if (mounted) setState(() => _message = 'Prethodna prijava nije mogla da se ukloni. Pokušajte ponovo.');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  bool _acceptsRole(SessionResponse session) {
    try {
      final role = sessionViewerFromDto(session).role;
      return widget.mobile ? canSubmitReview(role) : canModerateReviews(role);
    } on ArgumentError {
      return false;
    }
  }

  String get _wrongRoleMessage =>
      widget.mobile ? 'Prijavite se korisničkim nalogom za mobilnu aplikaciju.' : 'Backoffice je namenjen urednicima.';

  String _messageFor(ApiProblem problem) => switch (problem.error.code) {
    'invalid_credentials' => 'E-adresa ili lozinka nisu ispravne.',
    'wrong_client_role' => _wrongRoleMessage,
    'session_expired' => 'Prijava je istekla. Prijavite se ponovo.',
    'server_unavailable' => 'Server nije dostupan. Pokušajte ponovo.',
    _ => 'Prijava trenutno nije moguća. Pokušajte ponovo.',
  };

  @override
  Widget build(BuildContext context) {
    if (_logoutRecovery) {
      return MaterialApp(
        title: 'Odjava',
        debugShowCheckedModeBanner: false,
        theme: widget.theme,
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Završavanje odjave', style: widget.theme.textTheme.headlineMedium),
                      const SizedBox(height: 12),
                      Semantics(liveRegion: true, child: Text(_message ?? 'Odjava je u toku…')),
                      const SizedBox(height: 20),
                      FilledButton(onPressed: _working ? null : _logout, child: const Text('Ponovi odjavu')),
                      if (_working) const LinearProgressIndicator(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    final session = _session;
    if (session != null || _guest) {
      return _SessionControls(
        signedIn: session != null,
        onLogin: () => setState(() => _guest = false),
        onLogout: _logout,
        child: widget.builder(_repository, session == null ? const ReviewViewer() : sessionViewerFromDto(session)),
      );
    }

    return MaterialApp(
      title: widget.mobile ? 'Vodič za uređaje' : 'Vodič za uređaje Backoffice',
      debugShowCheckedModeBanner: false,
      theme: widget.theme,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        widget.mobile ? 'Vodič za uređaje' : 'Moderacija recenzija',
                        style: widget.theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: _email,
                        enabled: !_working,
                        autofillHints: const [AutofillHints.email],
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(labelText: 'E-adresa'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _password,
                        enabled: !_working,
                        autofillHints: null,
                        obscureText: true,
                        onSubmitted: (_) => unawaited(_login()),
                        decoration: const InputDecoration(labelText: 'Lozinka'),
                      ),
                      if (_message case final message?) ...[
                        const SizedBox(height: 12),
                        Semantics(liveRegion: true, child: Text(message)),
                      ],
                      const SizedBox(height: 20),
                      FilledButton(onPressed: _working ? null : _login, child: const Text('Prijavi se')),
                      if (widget.mobile)
                        TextButton(
                          onPressed: !_working ? _continueAsGuest : null,
                          child: const Text('Nastavi bez prijave'),
                        ),
                      if (_working) const LinearProgressIndicator(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SessionControls extends InheritedWidget {
  const _SessionControls({required this.signedIn, required this.onLogin, required this.onLogout, required super.child});

  final bool signedIn;
  final VoidCallback onLogin;
  final Future<void> Function() onLogout;

  @override
  bool updateShouldNotify(_SessionControls oldWidget) => signedIn != oldWidget.signedIn;
}

class SessionMenuButton extends StatelessWidget {
  const SessionMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    final controls = context.dependOnInheritedWidgetOfExactType<_SessionControls>();
    if (controls == null) return const SizedBox.shrink();
    if (!controls.signedIn) {
      return IconButton(onPressed: controls.onLogin, tooltip: 'Prijavi se', icon: const Icon(Icons.login));
    }
    return IconButton(
      onPressed: () async {
        try {
          await controls.onLogout();
        } on Object {
          if (context.mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('Odjava nije uspela. Pokušajte ponovo.')));
          }
        }
      },
      tooltip: 'Odjavi se',
      icon: const Icon(Icons.logout),
    );
  }
}
