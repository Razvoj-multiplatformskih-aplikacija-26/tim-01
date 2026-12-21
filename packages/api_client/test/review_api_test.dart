import 'dart:async';

import 'package:api_client/api_client.dart';
import 'package:domain/domain.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  for (final payload in ['<html>Service unavailable</html>', '{"message":"Service unavailable"}']) {
    test('non-contract 503 response preserves the status for offline recovery: $payload', () async {
      final api = ReviewApi(
        Uri.parse('http://localhost:8080'),
        clientName: 'mobile',
        transport: MockClient((_) async => http.Response(payload, 503)),
      );
      addTearDown(api.close);
      await expectLater(
        api.restoreSession(),
        throwsA(
          isA<ApiProblem>()
              .having((problem) => problem.statusCode, 'statusCode', 503)
              .having((problem) => problem.error.code, 'error', 'unknown_server_error'),
        ),
      );
    });
  }

  test('non-JSON unauthorized response still expires the active session', () async {
    final api = ReviewApi(
      Uri.parse('http://localhost:8080'),
      clientName: 'mobile',
      transport: MockClient((_) async => http.Response('<html>Unauthorized</html>', 401)),
    );
    addTearDown(api.close);
    var expired = false;
    api.onSessionExpired = () => expired = true;
    await expectLater(
      api.syncSnapshot(),
      throwsA(
        isA<ApiProblem>()
            .having((problem) => problem.statusCode, 'statusCode', 401)
            .having((problem) => problem.domainError, 'domainError', isA<SessionExpired>()),
      ),
    );
    expect(expired, isTrue);
  });

  test('late expiry from an old bearer request does not expire a newly signed-in user', () async {
    final reply = Completer<http.Response>();
    final api = ReviewApi(
      Uri.parse('http://localhost:8080'),
      clientName: 'mobile',
      transport: MockClient((_) => reply.future),
    );
    addTearDown(api.close);
    api.bearerToken = 'old-owner';
    var expirations = 0;
    api.onSessionExpired = () => expirations++;
    final rejected = expectLater(api.syncSnapshot(), throwsA(isA<ApiProblem>()));
    api.bearerToken = 'new-owner';
    reply.complete(http.Response('{"code":"session_expired","details":{}}', 401));
    await rejected;
    expect(expirations, 0);
    expect(api.bearerToken, 'new-owner');
  });

  test('browser login invalidates late expiry from an old cookie request', () async {
    final oldReply = Completer<http.Response>();
    final api = ReviewApi(
      Uri.parse('http://localhost:8080'),
      clientName: 'web',
      transport: MockClient((request) async {
        if (request.url.path == '/api/session') {
          return http.Response(
            '{"user":{"id":"editor","email":"editor@example.test","role":"editor"},"expiresAt":"2026-12-17T15:00:00Z"}',
            201,
          );
        }
        return oldReply.future;
      }),
    );
    addTearDown(api.close);
    var expirations = 0;
    api.onSessionExpired = () => expirations++;
    final rejected = expectLater(api.syncSnapshot(), throwsA(isA<ApiProblem>()));
    await api.login('editor@example.test', 'example');
    oldReply.complete(http.Response('{"code":"session_expired","details":{}}', 401));
    await rejected;
    expect(expirations, 0);
  });

  test('sync errors retain HTTP status and authoritative state for retry decisions', () async {
    final api = ReviewApi(
      Uri.parse('http://localhost:8080'),
      clientName: 'mobile',
      transport: MockClient((request) async {
        expect(request.url.path, '/api/sync');
        return http.Response(
          '{"code":"rate_limited","details":{"reason":"Sačekajte."}}',
          429,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    addTearDown(api.close);
    try {
      await api.sendSyncOperation({'operationId': 'persisted-key'});
      fail('HTTP 429 must be reported to the durable queue');
    } on ApiProblem catch (problem) {
      expect(problem.statusCode, 429);
      expect(problem.error.code, 'rate_limited');
      expect(problem.error.details['reason'], 'Sačekajte.');
    }
  });

  test('older client retains the validation limit from the server rejection', () async {
    final transport = MockClient((request) async {
      expect(request.url.path, '/api/reviews');
      expect(request.body, isNot(contains('authorId')));
      expect(request.body, contains('Dobar'));
      return http.Response('{"code":"review_title_too_short","details":{"length":5,"minimum":8}}', 422);
    });
    final api = ReviewApi(Uri.parse('http://localhost:8080'), clientName: 'mobile', transport: transport);
    addTearDown(api.close);
    final repository = HttpReviewRepository(api);
    final review = createPendingReview(
      id: const ReviewId('local-id'),
      deviceId: const DeviceId('airwrap-id'),
      authorId: const UserId('local-author'),
      title: 'Dobar',
      body: 'Ovaj tekst je dovoljno dug da bi prošao validaciju recenzije.',
      rating: 5,
      submittedAt: DateTime.utc(2026, 11, 16),
    ).valueOrNull!;

    final result = await repository.addReview(review);

    expect(result.errorOrNull, const ReviewTitleTooShort(length: 5, minimum: 8));
  });

  test('expired server session notifies the app and becomes a domain error', () async {
    final api = ReviewApi(
      Uri.parse('http://localhost:8080'),
      clientName: 'web',
      transport: MockClient((request) async {
        expect(request.url.queryParameters['scope'], 'staff');
        return http.Response('{"code":"session_expired","details":{}}', 401);
      }),
    );
    addTearDown(api.close);
    var expired = false;
    api.onSessionExpired = () => expired = true;

    await expectLater(HttpReviewRepository(api).loadReviews(), throwsA(const SessionExpired()));
    expect(expired, isTrue);
  });
}
