import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:api_contract/api_contract.dart';
import 'package:device_guide_server/src/migrations.dart';
import 'package:device_guide_server/src/reviews.dart';
import 'package:device_guide_server/src/sessions.dart';
import 'package:device_guide_server/src/sync.dart';
import 'package:domain/domain.dart';
import 'package:postgres/postgres.dart' hide Result;
import 'package:test/test.dart';

const _owner = SessionUser(UserId('owner'), 'owner@example.test', UserRole.mobile);
const _other = SessionUser(UserId('other'), 'other@example.test', UserRole.mobile);
const _editor = SessionUser(UserId('editor'), 'editor@example.test', UserRole.editor);
const _body = 'Uređaj koristim svakodnevno i ovo je dovoljno detaljan opis iskustva za proveru.';
DateTime _now() => DateTime.utc(2026, 12, 17, 10);

Json _create(String operation, String entity, {String title = 'Iskustvo sa uređajem'}) => {
  'operationId': operation,
  'entityId': entity,
  'kind': 'createReview',
  'payload': {'deviceId': 'airwrap-id', 'title': title, 'body': _body, 'rating': 4},
};

Json _edit(String operation, {String title = 'Izmenjeno iskustvo', int version = 1}) => {
  'operationId': operation,
  'entityId': 'review-a',
  'kind': 'editReview',
  'baseVersion': version,
  'payload': {'title': title, 'body': _body, 'rating': 5},
};

void main() {
  test('fingerprint ignores JSON object order but preserves meaningful values', () {
    expect(
      canonicalSyncBody({
        'a': 1,
        'b': {'x': true, 'y': 2},
      }),
      canonicalSyncBody({
        'b': {'y': 2, 'x': true},
        'a': 1,
      }),
    );
    expect(canonicalSyncBody({'selected': true}), isNot(canonicalSyncBody({'selected': false})));
  });

  final env = Platform.environment;
  final host = env['KT3_TEST_DB_HOST'];
  group('PostgreSQL offline synchronization', () {
    late Connection admin;
    late Pool<void> pool;
    late SyncStore sync;
    late ReviewsStore reviews;
    final database = 'kt3_test_${DateTime.now().microsecondsSinceEpoch}';
    Endpoint endpoint(String name) => Endpoint(
      host: host!,
      port: int.parse(env['KT3_TEST_DB_PORT'] ?? '5432'),
      database: name,
      username: env['KT3_TEST_DB_USER'] ?? 'postgres',
      password: env['KT3_TEST_DB_PASSWORD'] ?? 'postgres',
    );

    setUpAll(() async {
      // A disposable database prevents tests from changing the demo volume.
      admin = await Connection.open(
        endpoint(env['KT3_TEST_DB_NAME'] ?? 'postgres'),
        settings: const ConnectionSettings(sslMode: SslMode.disable),
      );
      await admin.execute('CREATE DATABASE "$database"');
      pool = Pool<void>.withEndpoints([
        endpoint(database),
      ], settings: const PoolSettings(sslMode: SslMode.disable, maxConnectionCount: 8));
      final schema = File(
        Directory.current.path.endsWith('server') ? 'db/01_schema.sql' : 'apps/server/db/01_schema.sql',
      );
      await pool.withConnection((connection) async {
        for (final statement in (await schema.readAsString()).split(';')) {
          if (statement.trim().isNotEmpty) await connection.execute(statement);
        }
      });
      await migrateOfflineSchema(pool);
      await migrateOfflineSchema(pool);
      sync = SyncStore(pool, _now);
      reviews = ReviewsStore(pool, _now);
    });
    tearDownAll(() async {
      await pool.close();
      await admin.execute('DROP DATABASE "$database" WITH (FORCE)');
      await admin.close();
    });
    setUp(() async {
      await pool.execute('TRUNCATE users, reviews, review_reports, sync_operations, user_favorites CASCADE');
      await pool.execute('''INSERT INTO users(id,email,password_hash,role) VALUES
('owner','owner@example.test','unused','mobile'),
('other','other@example.test','unused','mobile'),
('editor','editor@example.test','unused','editor')''');
    });

    test('simultaneous retries commit one review and identical saved responses', () async {
      final replies = await Future.wait(List.generate(4, (_) => sync.apply(_owner, _create('create-a', 'review-a'))));
      for (final reply in replies) {
        expect(reply.status, 200);
        expect(reply.body, replies.first.body);
      }
      expect((await pool.execute('SELECT count(*) FROM reviews')).single[0], 1);
      expect((await pool.execute('SELECT count(*) FROM sync_operations')).single[0], 1);
      expect((replies.first.body['review']! as Json)['version'], 1);
    });

    test('same key rejects a different body and remains scoped to its user', () async {
      final original = await sync.apply(_owner, _create('same-key', 'review-a'));
      final reordered = _create('same-key', 'review-a');
      final payload = reordered['payload']! as Json;
      reordered['payload'] = Map.fromEntries(payload.entries.toList().reversed);
      expect((await sync.apply(_owner, reordered)).body, original.body);
      final changed = await sync.apply(_owner, _create('same-key', 'review-a', title: 'Drugi sadržaj zahteva'));
      expect(changed.status, 409);
      expect(changed.body['code'], 'idempotency_key_reused');
      expect((await sync.apply(_other, _create('same-key', 'review-other'))).status, 200);
      expect((await pool.execute('SELECT count(*) FROM reviews')).single[0], 2);
    });

    test('business rejections are durable and replay their original response', () async {
      final invalid = _create('bad-title', 'review-a', title: 'a');
      final rejection = await sync.apply(_owner, invalid);
      expect(rejection.status, 422);
      expect(rejection.body['code'], 'review_title_too_short');
      final restarted = SyncStore(pool, _now);
      expect((await restarted.apply(_owner, invalid)).body, rejection.body);
      expect((await pool.execute('SELECT count(*) FROM reviews')).single[0], 0);
      expect((await pool.execute('SELECT response_status FROM sync_operations')).single[0], 422);
    });

    test('different concurrent intentions conflict; the first commit wins', () async {
      await sync.apply(_owner, _create('create-a', 'review-a'));
      final operations = [
        _edit('edit-one', title: 'Prva izmena sadržaja'),
        _edit('edit-two', title: 'Druga izmena sadržaja'),
      ];
      final replies = await Future.wait(operations.map((operation) => sync.apply(_owner, operation)));
      expect(replies.map((reply) => reply.status), containsAll([200, 409]));
      final winner = replies.singleWhere((reply) => reply.status == 200).body['review']! as Json;
      final rejected = replies.singleWhere((reply) => reply.status == 409);
      expect(rejected.body['code'], 'sync_conflict');
      expect((rejected.body['details']! as Json)['server'], winner);
      expect(winner['version'], 2);
      final losingOperation = operations[replies.indexOf(rejected)];
      expect((await sync.apply(_owner, losingOperation)).body, rejected.body);
      expect((await sync.snapshot(_owner))['reviews'], [winner]);
    });

    test('stale versions with the same pending intention succeed without a second effect', () async {
      await sync.apply(_owner, _create('create-a', 'review-a'));
      final first = await sync.apply(_owner, _edit('edit-one'));
      final same = await sync.apply(_owner, _edit('edit-two'));
      expect(first.status, 200);
      expect(same.status, 200);
      expect(same.body['review'], first.body['review']);
      expect((await pool.execute("SELECT version FROM reviews WHERE id = 'review-a'")).single[0], 2);
    });

    test('editor moderation conflicts with an author offline edit and both snapshots converge', () async {
      await sync.apply(_owner, _create('create-a', 'review-a'));
      expect(
        (await reviews.moderate(_editor, const ReviewId('review-a'), const ModerationRequest('approve'))).isSuccess,
        isTrue,
      );
      final rejected = await sync.apply(_owner, _edit('offline-edit'));
      expect(rejected.status, 409);
      expect(rejected.body['code'], 'sync_conflict');
      final server = (rejected.body['details']! as Json)['server']! as Json;
      expect(server['status'], 'published');
      expect(server['version'], 2);
      expect((await sync.snapshot(_owner))['reviews'], (await sync.snapshot(_editor))['reviews']);
      expect((await SyncStore(pool, _now).apply(_owner, _edit('offline-edit'))).body, rejected.body);
    });

    test('hidden conflict preserves the authoritative report count without requiring another refresh', () async {
      await sync.apply(_owner, _create('create-a', 'review-a'));
      await reviews.moderate(_editor, const ReviewId('review-a'), const ModerationRequest('approve'));
      await pool.execute('''INSERT INTO users(id,email,password_hash,role) VALUES
('reporter-two','two@example.test','unused','mobile'),
('reporter-three','three@example.test','unused','mobile')''');
      for (final reporter in [
        _other,
        const SessionUser(UserId('reporter-two'), 'two@example.test', UserRole.mobile),
        const SessionUser(UserId('reporter-three'), 'three@example.test', UserRole.mobile),
      ]) {
        expect((await reviews.report(reporter, const ReviewId('review-a'))).isSuccess, isTrue);
      }
      final rejected = await sync.apply(_owner, _edit('offline-hidden-edit'));
      expect(rejected.status, 409);
      expect(rejected.body['code'], 'sync_conflict');
      final server = (rejected.body['details']! as Json)['server']! as Json;
      expect(server['status'], 'hidden');
      expect(server['uniqueReportCount'], 3);
      expect(server, ((await sync.snapshot(_owner))['reviews']! as List).single);
    });

    test('conflict waits for a concurrent report and returns its newly committed count', () async {
      await sync.apply(_owner, _create('create-a', 'review-a'));
      await reviews.moderate(_editor, const ReviewId('review-a'), const ModerationRequest('approve'));
      await pool.execute('''INSERT INTO users(id,email,password_hash,role) VALUES
('reporter-two','two@example.test','unused','mobile'),
('reporter-three','three@example.test','unused','mobile')''');
      await reviews.report(_other, const ReviewId('review-a'));
      await reviews.report(
        const SessionUser(UserId('reporter-two'), 'two@example.test', UserRole.mobile),
        const ReviewId('review-a'),
      );
      final locked = Completer<void>();
      final release = Completer<void>();
      final reporter = pool.runTx((tx) async {
        await tx.execute("SELECT id FROM reviews WHERE id = 'review-a' FOR UPDATE");
        await tx.execute("INSERT INTO review_reports(review_id,reporter_id) VALUES ('review-a','reporter-three')");
        await tx.execute("UPDATE reviews SET status = 'hidden', version = version + 1 WHERE id = 'review-a'");
        locked.complete();
        await release.future;
      });
      await locked.future;
      final editing = sync.apply(_owner, _edit('offline-concurrent-report'));
      try {
        var waiting = false;
        for (var attempt = 0; attempt < 100; attempt++) {
          final result = await pool.execute('''SELECT EXISTS (
SELECT 1 FROM pg_stat_activity WHERE datname = current_database()
AND state = 'active' AND wait_event_type = 'Lock' AND query LIKE '%FOR UPDATE%')''');
          if (result.single[0] == true) {
            waiting = true;
            break;
          }
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        expect(waiting, isTrue, reason: 'The offline edit must wait for the reporting transaction row lock.');
      } finally {
        release.complete();
        await reporter;
      }
      final reply = await editing;
      expect(reply.status, 409);
      final server = (reply.body['details']! as Json)['server']! as Json;
      expect(server['status'], 'hidden');
      expect(server['uniqueReportCount'], 3);
      expect(server, ((await sync.snapshot(_owner))['reviews']! as List).single);
    });

    test('legacy edit, moderation and report increment the shared version', () async {
      await sync.apply(_owner, _create('create-a', 'review-a'));
      await reviews.edit(
        _owner,
        const ReviewId('review-a'),
        const ReviewInput(title: 'Izmena starim API putem', body: _body, rating: 4),
      );
      await reviews.moderate(_editor, const ReviewId('review-a'), const ModerationRequest('approve'));
      await reviews.report(_other, const ReviewId('review-a'));
      expect((await pool.execute("SELECT version FROM reviews WHERE id = 'review-a'")).single[0], 4);
    });

    test('role restrictions and private reviews do not disclose another author data', () async {
      await sync.apply(_owner, _create('create-a', 'review-a'));
      final otherSnapshot = await sync.snapshot(_other);
      expect(otherSnapshot['reviews'], isEmpty);
      final forbidden = await sync.apply(_other, _edit('foreign-edit'));
      expect(forbidden.status, 403);
      expect((forbidden.body['details']! as Json)['server'], isNull);
      expect((await sync.apply(_editor, _create('editor-create', 'review-editor'))).status, 403);
    });

    test('guest snapshot contains only published reviews and no personal favorites', () async {
      await sync.apply(_owner, _create('create-a', 'review-a'));
      expect((await sync.snapshot(null))['reviews'], isEmpty);
      await sync.apply(_owner, {
        'operationId': 'favorite-a',
        'entityId': 'airwrap-id',
        'kind': 'setFavorite',
        'payload': {'selected': true},
      });
      await reviews.moderate(_editor, const ReviewId('review-a'), const ModerationRequest('approve'));
      final guest = await sync.snapshot(null);
      expect((guest['reviews']! as List).length, 1);
      expect(guest['favorites'], isEmpty);
      expect(((guest['reviews']! as List).single as Json)['status'], 'published');
    });

    test('favorites persist as desired state and belong to the signed-in user', () async {
      final selected = <String, Object?>{
        'operationId': 'favorite-one',
        'entityId': 'airwrap-id',
        'kind': 'setFavorite',
        'payload': {'selected': true},
      };
      final first = await sync.apply(_owner, selected);
      expect((await sync.apply(_owner, selected)).body, first.body);
      expect((await sync.snapshot(_owner))['favorites'], ['airwrap-id']);
      expect((await sync.snapshot(_other))['favorites'], isEmpty);
      await sync.apply(_owner, {
        ...selected,
        'operationId': 'favorite-two',
        'payload': {'selected': false},
      });
      expect((await sync.snapshot(_owner))['favorites'], isEmpty);
    });
  }, skip: host == null ? 'Set KT3_TEST_DB_HOST (+ PORT/USER/PASSWORD) for real PostgreSQL checks.' : false);

  test('wire representation preserves review version', () {
    final json = {
      'id': 'a',
      'deviceId': 'd',
      'authorId': 'u',
      'title': 'Naslov',
      'body': _body,
      'rating': 4,
      'status': 'pending',
      'submittedAt': _now().toIso8601String(),
      'statusAt': _now().toIso8601String(),
      'version': 7,
    };
    expect(jsonDecode(jsonEncode(ReviewDto.fromJson(json).toJson())), json);
  });
}
