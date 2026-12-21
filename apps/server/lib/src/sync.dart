import 'dart:convert';

import 'package:api_contract/api_contract.dart';
import 'package:api_mapping/api_mapping.dart';
import 'package:crypto/crypto.dart';
import 'package:domain/domain.dart';
import 'package:postgres/postgres.dart' hide Result;

import 'reviews.dart';
import 'sessions.dart';

/// JSON object order has no effect on request identity; array order does.
String canonicalSyncBody(Json body) => jsonEncode(_canonical(body));

Object? _canonical(Object? value) {
  if (value is Json) {
    final keys = value.keys.toList()..sort();
    return {for (final key in keys) key: _canonical(value[key])};
  }
  if (value is List<Object?>) return value.map(_canonical).toList();
  return value;
}

final class SyncReply {
  const SyncReply(this.status, this.body);
  final int status;
  final Json body;
}

final class SyncStore {
  const SyncStore(this.pool, this.now);
  final Pool<void> pool;
  final Clock now;

  Future<Json> snapshot(SessionUser? actor) => pool.runTx((tx) async {
    final staff = canModerateReviews(actor?.role);
    final rows = await tx.execute(
      Sql.named('''
SELECT r.*, (SELECT count(*) FROM review_reports rr WHERE rr.review_id = r.id) AS report_count
FROM reviews r
WHERE @staff OR r.status = 'published' OR r.author_id = @user
ORDER BY r.submitted_at DESC, r.id DESC'''),
      parameters: {'staff': staff, 'user': actor?.id.value},
    );
    final favorites = await tx.execute(
      Sql.named('SELECT device_id FROM user_favorites WHERE user_id = @user ORDER BY device_id'),
      parameters: {'user': actor?.id.value},
    );
    return {
      'reviews': rows.map((row) {
        final data = row.toColumnMap();
        return storedReviewToDto(data, includeModeration: staff || data['author_id'] == actor?.id.value).toJson();
      }).toList(),
      'favorites': favorites.map((row) => row[0]! as String).toList(),
    };
  });

  Future<SyncReply> apply(SessionUser actor, Json body) {
    final operation = _Operation.fromJson(body);
    final fingerprint = sha256.convert(utf8.encode(canonicalSyncBody(body))).toString();
    return pool.runTx((tx) async {
      // Serializes retries even across server instances. The mutation and its
      // saved response commit together, including business rejections.
      await tx.execute(
        Sql.named('SELECT pg_advisory_xact_lock(hashtextextended(@key, 0))'),
        parameters: {'key': '${actor.id.value}:${operation.id}'},
      );
      final previous = await tx.execute(
        Sql.named('SELECT * FROM sync_operations WHERE user_id = @user AND operation_id = @id'),
        parameters: {'user': actor.id.value, 'id': operation.id},
      );
      if (previous.isNotEmpty) {
        final row = previous.single.toColumnMap();
        if (row['body_hash'] != fingerprint) return _problem(409, 'idempotency_key_reused');
        return SyncReply(row['response_status']! as int, Map<String, Object?>.from(row['response_body']! as Json));
      }
      final reply = !canSubmitReview(actor.role)
          ? _problem(403, 'forbidden_review_action')
          : switch (operation.kind) {
              'createReview' => await _create(tx, actor, operation),
              'editReview' => await _edit(tx, actor, operation),
              'setFavorite' => await _favorite(tx, actor, operation),
              _ => throw const FormatException('Invalid operation'),
            };
      await tx.execute(
        Sql.named('''
INSERT INTO sync_operations (user_id, operation_id, body_hash, response_status, response_body)
VALUES (@user, @id, @hash, @status, CAST(@body AS jsonb))'''),
        parameters: {
          'user': actor.id.value,
          'id': operation.id,
          'hash': fingerprint,
          'status': reply.status,
          'body': jsonEncode(reply.body),
        },
      );
      return reply;
    });
  }

  Future<SyncReply> _create(TxSession tx, SessionUser actor, _Operation operation) async {
    final input = ReviewInput.fromJson(operation.payload);
    final device = reviewCreationDeviceFromDto(input);
    final result = reviewCreationFromDto(
      input,
      id: ReviewId(operation.entity),
      deviceId: device,
      authorId: actor.id,
      submittedAt: now(),
    );
    if (result case Failure(:final error)) return _domainProblem(error);
    final review = result.valueOrNull!;
    final rows = await tx.execute(
      Sql.named('''
INSERT INTO reviews (id, device_id, author_id, title, body, rating, status, submitted_at, status_at)
VALUES (@id, @device, @author, @title, @body, @rating, 'pending', @time, @time)
ON CONFLICT (id) DO NOTHING RETURNING *'''),
      parameters: {
        'id': operation.entity,
        'device': device.value,
        'author': actor.id.value,
        'title': review.title.value,
        'body': review.body.value,
        'rating': review.rating.value,
        'time': review.submittedAt,
      },
    );
    if (rows.isEmpty) return _problem(409, 'review_action_not_allowed');
    return SyncReply(200, {
      'operationId': operation.id,
      'review': storedReviewToDto(rows.single.toColumnMap()).toJson(),
    });
  }

  Future<SyncReply> _edit(TxSession tx, SessionUser actor, _Operation operation) async {
    final rows = await tx.execute(
      Sql.named('SELECT * FROM reviews WHERE id = @id FOR UPDATE'),
      parameters: {'id': operation.entity},
    );
    if (rows.isEmpty) return _problem(404, 'review_not_found');
    final row = rows.single.toColumnMap();
    // Read reports only after obtaining the row lock. A count subquery in the
    // locking SELECT would keep its old statement snapshot while waiting for a
    // concurrent third report, even though PostgreSQL returns the updated row.
    final count = await tx.execute(
      Sql.named('SELECT count(*) FROM review_reports WHERE review_id = @id'),
      parameters: {'id': operation.entity},
    );
    row['report_count'] = count.single[0];
    final current = storedReviewFromRow(row);
    // Never reveal a private review through a conflict response to another author.
    if (current.authorId != actor.id) return _problem(403, 'forbidden_review_action');
    final server = storedReviewToDto(row).toJson();
    final input = ReviewInput.fromJson(operation.payload);
    final result = reviewEditFromDto(current, input, actorId: actor.id, role: actor.role);
    final sameIntent =
        current.status is ReviewPending &&
        current.title.value == input.title.trim() &&
        current.body.value == input.body.trim() &&
        current.rating.value == input.rating;
    if (sameIntent) return SyncReply(200, {'operationId': operation.id, 'review': server});
    if (operation.baseVersion != row['version']) return _problem(409, 'sync_conflict', {'server': server});
    if (result case Failure(:final error)) return _domainProblem(error, server: server);
    final review = result.valueOrNull!;
    final updated = await tx.execute(
      Sql.named('''
UPDATE reviews SET title = @title, body = @body, rating = @rating, version = version + 1
WHERE id = @id RETURNING *'''),
      parameters: {
        'id': operation.entity,
        'title': review.title.value,
        'body': review.body.value,
        'rating': review.rating.value,
      },
    );
    return SyncReply(200, {
      'operationId': operation.id,
      'review': storedReviewToDto(updated.single.toColumnMap()).toJson(),
    });
  }

  Future<SyncReply> _favorite(TxSession tx, SessionUser actor, _Operation operation) async {
    final selected = operation.payload['selected']! as bool;
    await tx.execute(
      Sql.named(
        selected
            ? '''INSERT INTO user_favorites (user_id, device_id) VALUES (@user, @device)
ON CONFLICT (user_id, device_id) DO NOTHING'''
            : 'DELETE FROM user_favorites WHERE user_id = @user AND device_id = @device',
      ),
      parameters: {'user': actor.id.value, 'device': operation.entity},
    );
    return SyncReply(200, {
      'operationId': operation.id,
      'favorite': {'deviceId': operation.entity, 'selected': selected},
    });
  }
}

SyncReply _problem(int status, String code, [Json details = const {}]) =>
    SyncReply(status, ApiError(code, details).toJson());

SyncReply _domainProblem(DomainError error, {Json? server}) {
  final json = errorToJson(error);
  json['details'] = {...json['details']! as Json, 'server': ?server};
  final status = switch (error) {
    ForbiddenReviewAction() => 403,
    ReviewNotFound() => 404,
    ReviewActionNotAllowed() || InvalidReviewTransition() => 409,
    _ => 422,
  };
  return SyncReply(status, json);
}

final class _Operation {
  const _Operation(this.id, this.kind, this.entity, this.baseVersion, this.payload);
  factory _Operation.fromJson(Json body) {
    final id = body['operationId'];
    final kind = body['kind'];
    final entity = body['entityId'];
    final version = body['baseVersion'];
    final payload = body['payload'];
    if (id is! String ||
        id.isEmpty ||
        id.length > 128 ||
        entity is! String ||
        entity.isEmpty ||
        entity.length > 100 ||
        kind is! String ||
        !{'createReview', 'editReview', 'setFavorite'}.contains(kind) ||
        payload is! Json ||
        (version != null && (version is! int || version < 1)) ||
        (kind == 'editReview' && version == null)) {
      throw const FormatException('Invalid sync operation');
    }
    if (kind == 'setFavorite') {
      if (payload['selected'] is! bool) throw const FormatException('Invalid favorite');
    } else {
      final input = ReviewInput.fromJson(payload);
      if (kind == 'createReview') reviewCreationDeviceFromDto(input);
    }
    return _Operation(id, kind, entity, version as int?, payload);
  }
  final String id;
  final String kind;
  final String entity;
  final int? baseVersion;
  final Json payload;
}
