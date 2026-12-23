import 'dart:convert';
import 'dart:io';

import 'package:api_contract/api_contract.dart';

/// Runs against the Compose API. Creates one uniquely named review and archives
/// it at the end. Existing seed reviews and the original favorite are preserved.
Future<void> main(List<String> arguments) async {
  final api = _Api(Uri.parse(arguments.isEmpty ? 'http://localhost:8080' : arguments.single));
  final tokens = <String>[];
  try {
    _expect((await api.request('GET', '/health')).status == 200, 'API and database health');
    final guest = await api.request('GET', '/api/sync');
    _expect(guest.status == 200 && (guest.body['favorites']! as List).isEmpty, 'public guest snapshot');
    _error(await api.request('POST', '/api/sync', body: {}), 401, 'session_expired');
    final owner = await api.login('mobile1@example.test', 'MobileDemo123!', 'mobile');
    tokens.add(owner.token!);
    final editor = await api.login('editor@example.test', 'EditorDemo123!', 'backoffice');
    tokens.add(editor.token!);
    final token = owner.token!;
    final before = await api.request('GET', '/api/sync', token: token);
    _expect(before.status == 200, 'authenticated snapshot');
    final originalFavorite = (before.body['favorites']! as List).contains('airwrap-id');
    final prefix = 'kt3-http-${DateTime.now().microsecondsSinceEpoch}';
    final id = '$prefix-review';
    const body = 'Ovo je detaljno iskustvo sa uređajem za proveru rada reda, sukoba i ponavljanja zahteva.';
    final create = <String, Object?>{
      'operationId': '$prefix-create',
      'entityId': id,
      'kind': 'createReview',
      'payload': {'deviceId': 'airwrap-id', 'title': 'KT3 HTTP provera iskustva', 'body': body, 'rating': 4},
    };
    Future<_Reply> send(Json operation) => api.request('POST', '/api/sync', token: token, body: operation);
    final first = await send(create);
    _expect(first.status == 200 && _review(first)['version'] == 1, 'create operation uses stable local ID and version');
    _expect(_review(first)['id'] == id && _review(first)['authorId'] == owner.id, 'server authenticated author');
    final duplicates = await Future.wait([send(create), send(create)]);
    for (final duplicate in duplicates) {
      _expect(duplicate.status == 200 && _equalJson(duplicate.body, first.body), 'duplicate returns saved response');
    }
    _error(
      await send({
        ...create,
        'payload': {...create['payload']! as Json, 'rating': 5},
      }),
      409,
      'idempotency_key_reused',
    );
    final afterCreate = await api.request('GET', '/api/sync', token: token);
    _expect(
      (afterCreate.body['reviews']! as List).where((row) => (row as Json)['id'] == id).length == 1,
      'duplicate creates one visible review',
    );
    final edit = <String, Object?>{
      'operationId': '$prefix-edit',
      'kind': 'editReview',
      'entityId': id,
      'baseVersion': 1,
      'payload': {'title': 'Izmenjeno KT3 HTTP iskustvo', 'body': body, 'rating': 5},
    };
    final edited = await send(edit);
    _expect(edited.status == 200 && _review(edited)['version'] == 2, 'versioned edit');
    final conflict = await send({
      ...edit,
      'operationId': '$prefix-conflict',
      'payload': {...edit['payload']! as Json, 'title': 'Druga namera sa drugog uređaja'},
    });
    _error(conflict, 409, 'sync_conflict');
    _expect(
      _equalJson((conflict.body['details']! as Json)['server'], _review(edited)),
      'conflict carries authoritative state',
    );
    final same = await send({...edit, 'operationId': '$prefix-same-intent'});
    _expect(same.status == 200 && _equalJson(_review(same), _review(edited)), 'same stale intention has one effect');
    final favorite = <String, Object?>{
      'operationId': '$prefix-favorite',
      'kind': 'setFavorite',
      'entityId': 'airwrap-id',
      'payload': {'selected': !originalFavorite},
    };
    final selected = await send(favorite);
    _expect(selected.status == 200 && _equalJson((await send(favorite)).body, selected.body), 'favorite is idempotent');
    final snapshot = await api.request('GET', '/api/sync', token: token);
    _expect((snapshot.body['favorites']! as List).contains('airwrap-id') != originalFavorite, 'favorite persisted');
    await send({
      ...favorite,
      'operationId': '$prefix-restore-favorite',
      'payload': {'selected': originalFavorite},
    });
    final approved = await api.request(
      'POST',
      '/api/reviews/$id/moderation',
      token: editor.token,
      body: {'action': 'approve'},
    );
    _expect(approved.status == 200 && approved.body['version'] == 3, 'other user moderation increments version');
    final offline = {...edit, 'operationId': '$prefix-offline-after-moderation', 'baseVersion': 2};
    final moderationConflict = await send(offline);
    _error(moderationConflict, 409, 'sync_conflict');
    final authoritative = (moderationConflict.body['details']! as Json)['server']! as Json;
    _expect(
      authoritative['status'] == 'published' && authoritative['version'] == 3,
      'moderation wins against offline edit',
    );
    _expect(_equalJson((await send(offline)).body, moderationConflict.body), 'rejected operation reply is durable');
    for (final actorToken in [token, editor.token, null]) {
      final state = await api.request('GET', '/api/sync', token: actorToken);
      final review = (state.body['reviews']! as List).cast<Json>().singleWhere((row) => row['id'] == id);
      _expect(_equalJson(review, authoritative), 'owner, editor and guest converge');
    }
    final archived = await api.request(
      'POST',
      '/api/reviews/$id/moderation',
      token: editor.token,
      body: {'action': 'archive'},
    );
    _expect(archived.status == 200, 'archive smoke review');
    stdout.writeln('KT3 HTTP smoke checks passed (review: $id)');
  } finally {
    for (final token in tokens) {
      await api.request('DELETE', '/api/session', token: token);
    }
    api.close();
  }
}

Json _review(_Reply response) => response.body['review']! as Json;

void _error(_Reply response, int status, String code) => _expect(
  response.status == status && response.body['code'] == code,
  '$code ($status), received ${response.status}/${response.body['code']}',
);

void _expect(bool condition, String message) {
  if (!condition) throw StateError('KT3 HTTP smoke failed: $message');
}

bool _equalJson(Object? a, Object? b) {
  if (a is Map && b is Map) {
    return a.length == b.length && a.keys.every((key) => b.containsKey(key) && _equalJson(a[key], b[key]));
  }
  if (a is List && b is List) {
    return a.length == b.length &&
        List.generate(a.length, (index) => _equalJson(a[index], b[index])).every((same) => same);
  }
  return a == b;
}

final class _Reply {
  const _Reply(this.status, this.body);
  final int status;
  final Json body;
}

final class _Api {
  _Api(this.baseUrl);
  final Uri baseUrl;
  final HttpClient _client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
  void close() => _client.close(force: true);
  Future<SessionResponse> login(String email, String password, String client) async {
    final reply = await request(
      'POST',
      '/api/session',
      body: LoginRequest(email: email, password: password, client: client).toJson(),
    );
    _expect(reply.status == 201, 'demo login $email');
    return SessionResponse.fromJson(reply.body);
  }

  Future<_Reply> request(String method, String path, {String? token, Json? body}) async {
    final request = await _client.openUrl(method, baseUrl.resolve(path));
    if (token != null) request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    if (body != null) {
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode(body));
    }
    final response = await request.close().timeout(const Duration(seconds: 25));
    final text = await response.transform(utf8.decoder).join();
    return _Reply(response.statusCode, text.isEmpty ? {} : jsonDecode(text) as Json);
  }
}
