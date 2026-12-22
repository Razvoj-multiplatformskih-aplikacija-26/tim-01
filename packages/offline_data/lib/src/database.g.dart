// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $CachedReviewsTable extends CachedReviews with TableInfo<$CachedReviewsTable, CachedReview> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedReviewsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverJsonMeta = const VerificationMeta('serverJson');
  @override
  late final GeneratedColumn<String> serverJson = GeneratedColumn<String>(
    'server_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _displayJsonMeta = const VerificationMeta('displayJson');
  @override
  late final GeneratedColumn<String> displayJson = GeneratedColumn<String>(
    'display_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [scope, id, serverJson, displayJson];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_reviews';
  @override
  VerificationContext validateIntegrity(Insertable<CachedReview> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('scope')) {
      context.handle(_scopeMeta, scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta));
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('server_json')) {
      context.handle(_serverJsonMeta, serverJson.isAcceptableOrUnknown(data['server_json']!, _serverJsonMeta));
    }
    if (data.containsKey('display_json')) {
      context.handle(_displayJsonMeta, displayJson.isAcceptableOrUnknown(data['display_json']!, _displayJsonMeta));
    } else if (isInserting) {
      context.missing(_displayJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {scope, id};
  @override
  CachedReview map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedReview(
      scope: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}scope'])!,
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      serverJson: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}server_json']),
      displayJson: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}display_json'])!,
    );
  }

  @override
  $CachedReviewsTable createAlias(String alias) {
    return $CachedReviewsTable(attachedDatabase, alias);
  }
}

class CachedReview extends DataClass implements Insertable<CachedReview> {
  final String scope;
  final String id;
  final String? serverJson;
  final String displayJson;
  const CachedReview({required this.scope, required this.id, this.serverJson, required this.displayJson});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['scope'] = Variable<String>(scope);
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || serverJson != null) {
      map['server_json'] = Variable<String>(serverJson);
    }
    map['display_json'] = Variable<String>(displayJson);
    return map;
  }

  CachedReviewsCompanion toCompanion(bool nullToAbsent) {
    return CachedReviewsCompanion(
      scope: Value(scope),
      id: Value(id),
      serverJson: serverJson == null && nullToAbsent ? const Value.absent() : Value(serverJson),
      displayJson: Value(displayJson),
    );
  }

  factory CachedReview.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedReview(
      scope: serializer.fromJson<String>(json['scope']),
      id: serializer.fromJson<String>(json['id']),
      serverJson: serializer.fromJson<String?>(json['serverJson']),
      displayJson: serializer.fromJson<String>(json['displayJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'scope': serializer.toJson<String>(scope),
      'id': serializer.toJson<String>(id),
      'serverJson': serializer.toJson<String?>(serverJson),
      'displayJson': serializer.toJson<String>(displayJson),
    };
  }

  CachedReview copyWith({
    String? scope,
    String? id,
    Value<String?> serverJson = const Value.absent(),
    String? displayJson,
  }) => CachedReview(
    scope: scope ?? this.scope,
    id: id ?? this.id,
    serverJson: serverJson.present ? serverJson.value : this.serverJson,
    displayJson: displayJson ?? this.displayJson,
  );
  CachedReview copyWithCompanion(CachedReviewsCompanion data) {
    return CachedReview(
      scope: data.scope.present ? data.scope.value : this.scope,
      id: data.id.present ? data.id.value : this.id,
      serverJson: data.serverJson.present ? data.serverJson.value : this.serverJson,
      displayJson: data.displayJson.present ? data.displayJson.value : this.displayJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedReview(')
          ..write('scope: $scope, ')
          ..write('id: $id, ')
          ..write('serverJson: $serverJson, ')
          ..write('displayJson: $displayJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(scope, id, serverJson, displayJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedReview &&
          other.scope == this.scope &&
          other.id == this.id &&
          other.serverJson == this.serverJson &&
          other.displayJson == this.displayJson);
}

class CachedReviewsCompanion extends UpdateCompanion<CachedReview> {
  final Value<String> scope;
  final Value<String> id;
  final Value<String?> serverJson;
  final Value<String> displayJson;
  final Value<int> rowid;
  const CachedReviewsCompanion({
    this.scope = const Value.absent(),
    this.id = const Value.absent(),
    this.serverJson = const Value.absent(),
    this.displayJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedReviewsCompanion.insert({
    required String scope,
    required String id,
    this.serverJson = const Value.absent(),
    required String displayJson,
    this.rowid = const Value.absent(),
  }) : scope = Value(scope),
       id = Value(id),
       displayJson = Value(displayJson);
  static Insertable<CachedReview> custom({
    Expression<String>? scope,
    Expression<String>? id,
    Expression<String>? serverJson,
    Expression<String>? displayJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (scope != null) 'scope': scope,
      if (id != null) 'id': id,
      if (serverJson != null) 'server_json': serverJson,
      if (displayJson != null) 'display_json': displayJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedReviewsCompanion copyWith({
    Value<String>? scope,
    Value<String>? id,
    Value<String?>? serverJson,
    Value<String>? displayJson,
    Value<int>? rowid,
  }) {
    return CachedReviewsCompanion(
      scope: scope ?? this.scope,
      id: id ?? this.id,
      serverJson: serverJson ?? this.serverJson,
      displayJson: displayJson ?? this.displayJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (serverJson.present) {
      map['server_json'] = Variable<String>(serverJson.value);
    }
    if (displayJson.present) {
      map['display_json'] = Variable<String>(displayJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedReviewsCompanion(')
          ..write('scope: $scope, ')
          ..write('id: $id, ')
          ..write('serverJson: $serverJson, ')
          ..write('displayJson: $displayJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PendingOperationsTable extends PendingOperations with TableInfo<$PendingOperationsTable, PendingOperation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingOperationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sequenceMeta = const VerificationMeta('sequence');
  @override
  late final GeneratedColumn<int> sequence = GeneratedColumn<int>(
    'sequence',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _operationIdMeta = const VerificationMeta('operationId');
  @override
  late final GeneratedColumn<String> operationId = GeneratedColumn<String>(
    'operation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta('entityId');
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _requestJsonMeta = const VerificationMeta('requestJson');
  @override
  late final GeneratedColumn<String> requestJson = GeneratedColumn<String>(
    'request_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _optimisticJsonMeta = const VerificationMeta('optimisticJson');
  @override
  late final GeneratedColumn<String> optimisticJson = GeneratedColumn<String>(
    'optimistic_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _attemptsMeta = const VerificationMeta('attempts');
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nextAttemptAtMeta = const VerificationMeta('nextAttemptAt');
  @override
  late final GeneratedColumn<DateTime> nextAttemptAt = GeneratedColumn<DateTime>(
    'next_attempt_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    sequence,
    scope,
    operationId,
    kind,
    entityId,
    requestJson,
    optimisticJson,
    attempts,
    createdAt,
    nextAttemptAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_operations';
  @override
  VerificationContext validateIntegrity(Insertable<PendingOperation> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('sequence')) {
      context.handle(_sequenceMeta, sequence.isAcceptableOrUnknown(data['sequence']!, _sequenceMeta));
    }
    if (data.containsKey('scope')) {
      context.handle(_scopeMeta, scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta));
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('operation_id')) {
      context.handle(_operationIdMeta, operationId.isAcceptableOrUnknown(data['operation_id']!, _operationIdMeta));
    } else if (isInserting) {
      context.missing(_operationIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(_entityIdMeta, entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta));
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('request_json')) {
      context.handle(_requestJsonMeta, requestJson.isAcceptableOrUnknown(data['request_json']!, _requestJsonMeta));
    } else if (isInserting) {
      context.missing(_requestJsonMeta);
    }
    if (data.containsKey('optimistic_json')) {
      context.handle(
        _optimisticJsonMeta,
        optimisticJson.isAcceptableOrUnknown(data['optimistic_json']!, _optimisticJsonMeta),
      );
    }
    if (data.containsKey('attempts')) {
      context.handle(_attemptsMeta, attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('next_attempt_at')) {
      context.handle(
        _nextAttemptAtMeta,
        nextAttemptAt.isAcceptableOrUnknown(data['next_attempt_at']!, _nextAttemptAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sequence};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {scope, operationId},
    {scope, entityId},
  ];
  @override
  PendingOperation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingOperation(
      sequence: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}sequence'])!,
      scope: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}scope'])!,
      operationId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}operation_id'])!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      entityId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}entity_id'])!,
      requestJson: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}request_json'])!,
      optimisticJson: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}optimistic_json']),
      attempts: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}attempts'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      nextAttemptAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_attempt_at'],
      ),
    );
  }

  @override
  $PendingOperationsTable createAlias(String alias) {
    return $PendingOperationsTable(attachedDatabase, alias);
  }
}

class PendingOperation extends DataClass implements Insertable<PendingOperation> {
  final int sequence;
  final String scope;
  final String operationId;
  final String kind;
  final String entityId;
  final String requestJson;
  final String? optimisticJson;
  final int attempts;
  final DateTime createdAt;
  final DateTime? nextAttemptAt;
  const PendingOperation({
    required this.sequence,
    required this.scope,
    required this.operationId,
    required this.kind,
    required this.entityId,
    required this.requestJson,
    this.optimisticJson,
    required this.attempts,
    required this.createdAt,
    this.nextAttemptAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['sequence'] = Variable<int>(sequence);
    map['scope'] = Variable<String>(scope);
    map['operation_id'] = Variable<String>(operationId);
    map['kind'] = Variable<String>(kind);
    map['entity_id'] = Variable<String>(entityId);
    map['request_json'] = Variable<String>(requestJson);
    if (!nullToAbsent || optimisticJson != null) {
      map['optimistic_json'] = Variable<String>(optimisticJson);
    }
    map['attempts'] = Variable<int>(attempts);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || nextAttemptAt != null) {
      map['next_attempt_at'] = Variable<DateTime>(nextAttemptAt);
    }
    return map;
  }

  PendingOperationsCompanion toCompanion(bool nullToAbsent) {
    return PendingOperationsCompanion(
      sequence: Value(sequence),
      scope: Value(scope),
      operationId: Value(operationId),
      kind: Value(kind),
      entityId: Value(entityId),
      requestJson: Value(requestJson),
      optimisticJson: optimisticJson == null && nullToAbsent ? const Value.absent() : Value(optimisticJson),
      attempts: Value(attempts),
      createdAt: Value(createdAt),
      nextAttemptAt: nextAttemptAt == null && nullToAbsent ? const Value.absent() : Value(nextAttemptAt),
    );
  }

  factory PendingOperation.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingOperation(
      sequence: serializer.fromJson<int>(json['sequence']),
      scope: serializer.fromJson<String>(json['scope']),
      operationId: serializer.fromJson<String>(json['operationId']),
      kind: serializer.fromJson<String>(json['kind']),
      entityId: serializer.fromJson<String>(json['entityId']),
      requestJson: serializer.fromJson<String>(json['requestJson']),
      optimisticJson: serializer.fromJson<String?>(json['optimisticJson']),
      attempts: serializer.fromJson<int>(json['attempts']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      nextAttemptAt: serializer.fromJson<DateTime?>(json['nextAttemptAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sequence': serializer.toJson<int>(sequence),
      'scope': serializer.toJson<String>(scope),
      'operationId': serializer.toJson<String>(operationId),
      'kind': serializer.toJson<String>(kind),
      'entityId': serializer.toJson<String>(entityId),
      'requestJson': serializer.toJson<String>(requestJson),
      'optimisticJson': serializer.toJson<String?>(optimisticJson),
      'attempts': serializer.toJson<int>(attempts),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'nextAttemptAt': serializer.toJson<DateTime?>(nextAttemptAt),
    };
  }

  PendingOperation copyWith({
    int? sequence,
    String? scope,
    String? operationId,
    String? kind,
    String? entityId,
    String? requestJson,
    Value<String?> optimisticJson = const Value.absent(),
    int? attempts,
    DateTime? createdAt,
    Value<DateTime?> nextAttemptAt = const Value.absent(),
  }) => PendingOperation(
    sequence: sequence ?? this.sequence,
    scope: scope ?? this.scope,
    operationId: operationId ?? this.operationId,
    kind: kind ?? this.kind,
    entityId: entityId ?? this.entityId,
    requestJson: requestJson ?? this.requestJson,
    optimisticJson: optimisticJson.present ? optimisticJson.value : this.optimisticJson,
    attempts: attempts ?? this.attempts,
    createdAt: createdAt ?? this.createdAt,
    nextAttemptAt: nextAttemptAt.present ? nextAttemptAt.value : this.nextAttemptAt,
  );
  PendingOperation copyWithCompanion(PendingOperationsCompanion data) {
    return PendingOperation(
      sequence: data.sequence.present ? data.sequence.value : this.sequence,
      scope: data.scope.present ? data.scope.value : this.scope,
      operationId: data.operationId.present ? data.operationId.value : this.operationId,
      kind: data.kind.present ? data.kind.value : this.kind,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      requestJson: data.requestJson.present ? data.requestJson.value : this.requestJson,
      optimisticJson: data.optimisticJson.present ? data.optimisticJson.value : this.optimisticJson,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      nextAttemptAt: data.nextAttemptAt.present ? data.nextAttemptAt.value : this.nextAttemptAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingOperation(')
          ..write('sequence: $sequence, ')
          ..write('scope: $scope, ')
          ..write('operationId: $operationId, ')
          ..write('kind: $kind, ')
          ..write('entityId: $entityId, ')
          ..write('requestJson: $requestJson, ')
          ..write('optimisticJson: $optimisticJson, ')
          ..write('attempts: $attempts, ')
          ..write('createdAt: $createdAt, ')
          ..write('nextAttemptAt: $nextAttemptAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    sequence,
    scope,
    operationId,
    kind,
    entityId,
    requestJson,
    optimisticJson,
    attempts,
    createdAt,
    nextAttemptAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingOperation &&
          other.sequence == this.sequence &&
          other.scope == this.scope &&
          other.operationId == this.operationId &&
          other.kind == this.kind &&
          other.entityId == this.entityId &&
          other.requestJson == this.requestJson &&
          other.optimisticJson == this.optimisticJson &&
          other.attempts == this.attempts &&
          other.createdAt == this.createdAt &&
          other.nextAttemptAt == this.nextAttemptAt);
}

class PendingOperationsCompanion extends UpdateCompanion<PendingOperation> {
  final Value<int> sequence;
  final Value<String> scope;
  final Value<String> operationId;
  final Value<String> kind;
  final Value<String> entityId;
  final Value<String> requestJson;
  final Value<String?> optimisticJson;
  final Value<int> attempts;
  final Value<DateTime> createdAt;
  final Value<DateTime?> nextAttemptAt;
  const PendingOperationsCompanion({
    this.sequence = const Value.absent(),
    this.scope = const Value.absent(),
    this.operationId = const Value.absent(),
    this.kind = const Value.absent(),
    this.entityId = const Value.absent(),
    this.requestJson = const Value.absent(),
    this.optimisticJson = const Value.absent(),
    this.attempts = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.nextAttemptAt = const Value.absent(),
  });
  PendingOperationsCompanion.insert({
    this.sequence = const Value.absent(),
    required String scope,
    required String operationId,
    required String kind,
    required String entityId,
    required String requestJson,
    this.optimisticJson = const Value.absent(),
    this.attempts = const Value.absent(),
    required DateTime createdAt,
    this.nextAttemptAt = const Value.absent(),
  }) : scope = Value(scope),
       operationId = Value(operationId),
       kind = Value(kind),
       entityId = Value(entityId),
       requestJson = Value(requestJson),
       createdAt = Value(createdAt);
  static Insertable<PendingOperation> custom({
    Expression<int>? sequence,
    Expression<String>? scope,
    Expression<String>? operationId,
    Expression<String>? kind,
    Expression<String>? entityId,
    Expression<String>? requestJson,
    Expression<String>? optimisticJson,
    Expression<int>? attempts,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? nextAttemptAt,
  }) {
    return RawValuesInsertable({
      if (sequence != null) 'sequence': sequence,
      if (scope != null) 'scope': scope,
      if (operationId != null) 'operation_id': operationId,
      if (kind != null) 'kind': kind,
      if (entityId != null) 'entity_id': entityId,
      if (requestJson != null) 'request_json': requestJson,
      if (optimisticJson != null) 'optimistic_json': optimisticJson,
      if (attempts != null) 'attempts': attempts,
      if (createdAt != null) 'created_at': createdAt,
      if (nextAttemptAt != null) 'next_attempt_at': nextAttemptAt,
    });
  }

  PendingOperationsCompanion copyWith({
    Value<int>? sequence,
    Value<String>? scope,
    Value<String>? operationId,
    Value<String>? kind,
    Value<String>? entityId,
    Value<String>? requestJson,
    Value<String?>? optimisticJson,
    Value<int>? attempts,
    Value<DateTime>? createdAt,
    Value<DateTime?>? nextAttemptAt,
  }) {
    return PendingOperationsCompanion(
      sequence: sequence ?? this.sequence,
      scope: scope ?? this.scope,
      operationId: operationId ?? this.operationId,
      kind: kind ?? this.kind,
      entityId: entityId ?? this.entityId,
      requestJson: requestJson ?? this.requestJson,
      optimisticJson: optimisticJson ?? this.optimisticJson,
      attempts: attempts ?? this.attempts,
      createdAt: createdAt ?? this.createdAt,
      nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sequence.present) {
      map['sequence'] = Variable<int>(sequence.value);
    }
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (operationId.present) {
      map['operation_id'] = Variable<String>(operationId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (requestJson.present) {
      map['request_json'] = Variable<String>(requestJson.value);
    }
    if (optimisticJson.present) {
      map['optimistic_json'] = Variable<String>(optimisticJson.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (nextAttemptAt.present) {
      map['next_attempt_at'] = Variable<DateTime>(nextAttemptAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingOperationsCompanion(')
          ..write('sequence: $sequence, ')
          ..write('scope: $scope, ')
          ..write('operationId: $operationId, ')
          ..write('kind: $kind, ')
          ..write('entityId: $entityId, ')
          ..write('requestJson: $requestJson, ')
          ..write('optimisticJson: $optimisticJson, ')
          ..write('attempts: $attempts, ')
          ..write('createdAt: $createdAt, ')
          ..write('nextAttemptAt: $nextAttemptAt')
          ..write(')'))
        .toString();
  }
}

class $RejectedOperationsTable extends RejectedOperations with TableInfo<$RejectedOperationsTable, RejectedOperation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RejectedOperationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _operationIdMeta = const VerificationMeta('operationId');
  @override
  late final GeneratedColumn<String> operationId = GeneratedColumn<String>(
    'operation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta('entityId');
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _messageMeta = const VerificationMeta('message');
  @override
  late final GeneratedColumn<String> message = GeneratedColumn<String>(
    'message',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _originalPayloadMeta = const VerificationMeta('originalPayload');
  @override
  late final GeneratedColumn<String> originalPayload = GeneratedColumn<String>(
    'original_payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rejectedAtMeta = const VerificationMeta('rejectedAt');
  @override
  late final GeneratedColumn<DateTime> rejectedAt = GeneratedColumn<DateTime>(
    'rejected_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [scope, operationId, entityId, kind, message, originalPayload, rejectedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'rejected_operations';
  @override
  VerificationContext validateIntegrity(Insertable<RejectedOperation> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('scope')) {
      context.handle(_scopeMeta, scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta));
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('operation_id')) {
      context.handle(_operationIdMeta, operationId.isAcceptableOrUnknown(data['operation_id']!, _operationIdMeta));
    } else if (isInserting) {
      context.missing(_operationIdMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(_entityIdMeta, entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta));
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('message')) {
      context.handle(_messageMeta, message.isAcceptableOrUnknown(data['message']!, _messageMeta));
    } else if (isInserting) {
      context.missing(_messageMeta);
    }
    if (data.containsKey('original_payload')) {
      context.handle(
        _originalPayloadMeta,
        originalPayload.isAcceptableOrUnknown(data['original_payload']!, _originalPayloadMeta),
      );
    } else if (isInserting) {
      context.missing(_originalPayloadMeta);
    }
    if (data.containsKey('rejected_at')) {
      context.handle(_rejectedAtMeta, rejectedAt.isAcceptableOrUnknown(data['rejected_at']!, _rejectedAtMeta));
    } else if (isInserting) {
      context.missing(_rejectedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {scope, operationId};
  @override
  RejectedOperation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RejectedOperation(
      scope: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}scope'])!,
      operationId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}operation_id'])!,
      entityId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}entity_id'])!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      message: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}message'])!,
      originalPayload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}original_payload'],
      )!,
      rejectedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}rejected_at'])!,
    );
  }

  @override
  $RejectedOperationsTable createAlias(String alias) {
    return $RejectedOperationsTable(attachedDatabase, alias);
  }
}

class RejectedOperation extends DataClass implements Insertable<RejectedOperation> {
  final String scope;
  final String operationId;
  final String entityId;
  final String kind;
  final String message;
  final String originalPayload;
  final DateTime rejectedAt;
  const RejectedOperation({
    required this.scope,
    required this.operationId,
    required this.entityId,
    required this.kind,
    required this.message,
    required this.originalPayload,
    required this.rejectedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['scope'] = Variable<String>(scope);
    map['operation_id'] = Variable<String>(operationId);
    map['entity_id'] = Variable<String>(entityId);
    map['kind'] = Variable<String>(kind);
    map['message'] = Variable<String>(message);
    map['original_payload'] = Variable<String>(originalPayload);
    map['rejected_at'] = Variable<DateTime>(rejectedAt);
    return map;
  }

  RejectedOperationsCompanion toCompanion(bool nullToAbsent) {
    return RejectedOperationsCompanion(
      scope: Value(scope),
      operationId: Value(operationId),
      entityId: Value(entityId),
      kind: Value(kind),
      message: Value(message),
      originalPayload: Value(originalPayload),
      rejectedAt: Value(rejectedAt),
    );
  }

  factory RejectedOperation.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RejectedOperation(
      scope: serializer.fromJson<String>(json['scope']),
      operationId: serializer.fromJson<String>(json['operationId']),
      entityId: serializer.fromJson<String>(json['entityId']),
      kind: serializer.fromJson<String>(json['kind']),
      message: serializer.fromJson<String>(json['message']),
      originalPayload: serializer.fromJson<String>(json['originalPayload']),
      rejectedAt: serializer.fromJson<DateTime>(json['rejectedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'scope': serializer.toJson<String>(scope),
      'operationId': serializer.toJson<String>(operationId),
      'entityId': serializer.toJson<String>(entityId),
      'kind': serializer.toJson<String>(kind),
      'message': serializer.toJson<String>(message),
      'originalPayload': serializer.toJson<String>(originalPayload),
      'rejectedAt': serializer.toJson<DateTime>(rejectedAt),
    };
  }

  RejectedOperation copyWith({
    String? scope,
    String? operationId,
    String? entityId,
    String? kind,
    String? message,
    String? originalPayload,
    DateTime? rejectedAt,
  }) => RejectedOperation(
    scope: scope ?? this.scope,
    operationId: operationId ?? this.operationId,
    entityId: entityId ?? this.entityId,
    kind: kind ?? this.kind,
    message: message ?? this.message,
    originalPayload: originalPayload ?? this.originalPayload,
    rejectedAt: rejectedAt ?? this.rejectedAt,
  );
  RejectedOperation copyWithCompanion(RejectedOperationsCompanion data) {
    return RejectedOperation(
      scope: data.scope.present ? data.scope.value : this.scope,
      operationId: data.operationId.present ? data.operationId.value : this.operationId,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      kind: data.kind.present ? data.kind.value : this.kind,
      message: data.message.present ? data.message.value : this.message,
      originalPayload: data.originalPayload.present ? data.originalPayload.value : this.originalPayload,
      rejectedAt: data.rejectedAt.present ? data.rejectedAt.value : this.rejectedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RejectedOperation(')
          ..write('scope: $scope, ')
          ..write('operationId: $operationId, ')
          ..write('entityId: $entityId, ')
          ..write('kind: $kind, ')
          ..write('message: $message, ')
          ..write('originalPayload: $originalPayload, ')
          ..write('rejectedAt: $rejectedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(scope, operationId, entityId, kind, message, originalPayload, rejectedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RejectedOperation &&
          other.scope == this.scope &&
          other.operationId == this.operationId &&
          other.entityId == this.entityId &&
          other.kind == this.kind &&
          other.message == this.message &&
          other.originalPayload == this.originalPayload &&
          other.rejectedAt == this.rejectedAt);
}

class RejectedOperationsCompanion extends UpdateCompanion<RejectedOperation> {
  final Value<String> scope;
  final Value<String> operationId;
  final Value<String> entityId;
  final Value<String> kind;
  final Value<String> message;
  final Value<String> originalPayload;
  final Value<DateTime> rejectedAt;
  final Value<int> rowid;
  const RejectedOperationsCompanion({
    this.scope = const Value.absent(),
    this.operationId = const Value.absent(),
    this.entityId = const Value.absent(),
    this.kind = const Value.absent(),
    this.message = const Value.absent(),
    this.originalPayload = const Value.absent(),
    this.rejectedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RejectedOperationsCompanion.insert({
    required String scope,
    required String operationId,
    required String entityId,
    required String kind,
    required String message,
    required String originalPayload,
    required DateTime rejectedAt,
    this.rowid = const Value.absent(),
  }) : scope = Value(scope),
       operationId = Value(operationId),
       entityId = Value(entityId),
       kind = Value(kind),
       message = Value(message),
       originalPayload = Value(originalPayload),
       rejectedAt = Value(rejectedAt);
  static Insertable<RejectedOperation> custom({
    Expression<String>? scope,
    Expression<String>? operationId,
    Expression<String>? entityId,
    Expression<String>? kind,
    Expression<String>? message,
    Expression<String>? originalPayload,
    Expression<DateTime>? rejectedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (scope != null) 'scope': scope,
      if (operationId != null) 'operation_id': operationId,
      if (entityId != null) 'entity_id': entityId,
      if (kind != null) 'kind': kind,
      if (message != null) 'message': message,
      if (originalPayload != null) 'original_payload': originalPayload,
      if (rejectedAt != null) 'rejected_at': rejectedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RejectedOperationsCompanion copyWith({
    Value<String>? scope,
    Value<String>? operationId,
    Value<String>? entityId,
    Value<String>? kind,
    Value<String>? message,
    Value<String>? originalPayload,
    Value<DateTime>? rejectedAt,
    Value<int>? rowid,
  }) {
    return RejectedOperationsCompanion(
      scope: scope ?? this.scope,
      operationId: operationId ?? this.operationId,
      entityId: entityId ?? this.entityId,
      kind: kind ?? this.kind,
      message: message ?? this.message,
      originalPayload: originalPayload ?? this.originalPayload,
      rejectedAt: rejectedAt ?? this.rejectedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (operationId.present) {
      map['operation_id'] = Variable<String>(operationId.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (message.present) {
      map['message'] = Variable<String>(message.value);
    }
    if (originalPayload.present) {
      map['original_payload'] = Variable<String>(originalPayload.value);
    }
    if (rejectedAt.present) {
      map['rejected_at'] = Variable<DateTime>(rejectedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RejectedOperationsCompanion(')
          ..write('scope: $scope, ')
          ..write('operationId: $operationId, ')
          ..write('entityId: $entityId, ')
          ..write('kind: $kind, ')
          ..write('message: $message, ')
          ..write('originalPayload: $originalPayload, ')
          ..write('rejectedAt: $rejectedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncMetadataTable extends SyncMetadata with TableInfo<$SyncMetadataTable, SyncMetadataData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncMetadataTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _phaseMeta = const VerificationMeta('phase');
  @override
  late final GeneratedColumn<String> phase = GeneratedColumn<String>(
    'phase',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('idle'),
  );
  static const VerificationMeta _messageMeta = const VerificationMeta('message');
  @override
  late final GeneratedColumn<String> message = GeneratedColumn<String>(
    'message',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastRefreshMeta = const VerificationMeta('lastRefresh');
  @override
  late final GeneratedColumn<DateTime> lastRefresh = GeneratedColumn<DateTime>(
    'last_refresh',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [scope, phase, message, lastRefresh];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_metadata';
  @override
  VerificationContext validateIntegrity(Insertable<SyncMetadataData> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('scope')) {
      context.handle(_scopeMeta, scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta));
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('phase')) {
      context.handle(_phaseMeta, phase.isAcceptableOrUnknown(data['phase']!, _phaseMeta));
    }
    if (data.containsKey('message')) {
      context.handle(_messageMeta, message.isAcceptableOrUnknown(data['message']!, _messageMeta));
    }
    if (data.containsKey('last_refresh')) {
      context.handle(_lastRefreshMeta, lastRefresh.isAcceptableOrUnknown(data['last_refresh']!, _lastRefreshMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {scope};
  @override
  SyncMetadataData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncMetadataData(
      scope: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}scope'])!,
      phase: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}phase'])!,
      message: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}message']),
      lastRefresh: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}last_refresh']),
    );
  }

  @override
  $SyncMetadataTable createAlias(String alias) {
    return $SyncMetadataTable(attachedDatabase, alias);
  }
}

class SyncMetadataData extends DataClass implements Insertable<SyncMetadataData> {
  final String scope;
  final String phase;
  final String? message;
  final DateTime? lastRefresh;
  const SyncMetadataData({required this.scope, required this.phase, this.message, this.lastRefresh});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['scope'] = Variable<String>(scope);
    map['phase'] = Variable<String>(phase);
    if (!nullToAbsent || message != null) {
      map['message'] = Variable<String>(message);
    }
    if (!nullToAbsent || lastRefresh != null) {
      map['last_refresh'] = Variable<DateTime>(lastRefresh);
    }
    return map;
  }

  SyncMetadataCompanion toCompanion(bool nullToAbsent) {
    return SyncMetadataCompanion(
      scope: Value(scope),
      phase: Value(phase),
      message: message == null && nullToAbsent ? const Value.absent() : Value(message),
      lastRefresh: lastRefresh == null && nullToAbsent ? const Value.absent() : Value(lastRefresh),
    );
  }

  factory SyncMetadataData.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncMetadataData(
      scope: serializer.fromJson<String>(json['scope']),
      phase: serializer.fromJson<String>(json['phase']),
      message: serializer.fromJson<String?>(json['message']),
      lastRefresh: serializer.fromJson<DateTime?>(json['lastRefresh']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'scope': serializer.toJson<String>(scope),
      'phase': serializer.toJson<String>(phase),
      'message': serializer.toJson<String?>(message),
      'lastRefresh': serializer.toJson<DateTime?>(lastRefresh),
    };
  }

  SyncMetadataData copyWith({
    String? scope,
    String? phase,
    Value<String?> message = const Value.absent(),
    Value<DateTime?> lastRefresh = const Value.absent(),
  }) => SyncMetadataData(
    scope: scope ?? this.scope,
    phase: phase ?? this.phase,
    message: message.present ? message.value : this.message,
    lastRefresh: lastRefresh.present ? lastRefresh.value : this.lastRefresh,
  );
  SyncMetadataData copyWithCompanion(SyncMetadataCompanion data) {
    return SyncMetadataData(
      scope: data.scope.present ? data.scope.value : this.scope,
      phase: data.phase.present ? data.phase.value : this.phase,
      message: data.message.present ? data.message.value : this.message,
      lastRefresh: data.lastRefresh.present ? data.lastRefresh.value : this.lastRefresh,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncMetadataData(')
          ..write('scope: $scope, ')
          ..write('phase: $phase, ')
          ..write('message: $message, ')
          ..write('lastRefresh: $lastRefresh')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(scope, phase, message, lastRefresh);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncMetadataData &&
          other.scope == this.scope &&
          other.phase == this.phase &&
          other.message == this.message &&
          other.lastRefresh == this.lastRefresh);
}

class SyncMetadataCompanion extends UpdateCompanion<SyncMetadataData> {
  final Value<String> scope;
  final Value<String> phase;
  final Value<String?> message;
  final Value<DateTime?> lastRefresh;
  final Value<int> rowid;
  const SyncMetadataCompanion({
    this.scope = const Value.absent(),
    this.phase = const Value.absent(),
    this.message = const Value.absent(),
    this.lastRefresh = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncMetadataCompanion.insert({
    required String scope,
    this.phase = const Value.absent(),
    this.message = const Value.absent(),
    this.lastRefresh = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : scope = Value(scope);
  static Insertable<SyncMetadataData> custom({
    Expression<String>? scope,
    Expression<String>? phase,
    Expression<String>? message,
    Expression<DateTime>? lastRefresh,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (scope != null) 'scope': scope,
      if (phase != null) 'phase': phase,
      if (message != null) 'message': message,
      if (lastRefresh != null) 'last_refresh': lastRefresh,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncMetadataCompanion copyWith({
    Value<String>? scope,
    Value<String>? phase,
    Value<String?>? message,
    Value<DateTime?>? lastRefresh,
    Value<int>? rowid,
  }) {
    return SyncMetadataCompanion(
      scope: scope ?? this.scope,
      phase: phase ?? this.phase,
      message: message ?? this.message,
      lastRefresh: lastRefresh ?? this.lastRefresh,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (phase.present) {
      map['phase'] = Variable<String>(phase.value);
    }
    if (message.present) {
      map['message'] = Variable<String>(message.value);
    }
    if (lastRefresh.present) {
      map['last_refresh'] = Variable<DateTime>(lastRefresh.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncMetadataCompanion(')
          ..write('scope: $scope, ')
          ..write('phase: $phase, ')
          ..write('message: $message, ')
          ..write('lastRefresh: $lastRefresh, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReviewDraftsTable extends ReviewDrafts with TableInfo<$ReviewDraftsTable, ReviewDraft> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReviewDraftsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta('payload');
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [scope, id, payload];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'review_drafts';
  @override
  VerificationContext validateIntegrity(Insertable<ReviewDraft> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('scope')) {
      context.handle(_scopeMeta, scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta));
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(_payloadMeta, payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta));
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {scope, id};
  @override
  ReviewDraft map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReviewDraft(
      scope: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}scope'])!,
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      payload: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}payload'])!,
    );
  }

  @override
  $ReviewDraftsTable createAlias(String alias) {
    return $ReviewDraftsTable(attachedDatabase, alias);
  }
}

class ReviewDraft extends DataClass implements Insertable<ReviewDraft> {
  final String scope;
  final String id;
  final String payload;
  const ReviewDraft({required this.scope, required this.id, required this.payload});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['scope'] = Variable<String>(scope);
    map['id'] = Variable<String>(id);
    map['payload'] = Variable<String>(payload);
    return map;
  }

  ReviewDraftsCompanion toCompanion(bool nullToAbsent) {
    return ReviewDraftsCompanion(scope: Value(scope), id: Value(id), payload: Value(payload));
  }

  factory ReviewDraft.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReviewDraft(
      scope: serializer.fromJson<String>(json['scope']),
      id: serializer.fromJson<String>(json['id']),
      payload: serializer.fromJson<String>(json['payload']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'scope': serializer.toJson<String>(scope),
      'id': serializer.toJson<String>(id),
      'payload': serializer.toJson<String>(payload),
    };
  }

  ReviewDraft copyWith({String? scope, String? id, String? payload}) =>
      ReviewDraft(scope: scope ?? this.scope, id: id ?? this.id, payload: payload ?? this.payload);
  ReviewDraft copyWithCompanion(ReviewDraftsCompanion data) {
    return ReviewDraft(
      scope: data.scope.present ? data.scope.value : this.scope,
      id: data.id.present ? data.id.value : this.id,
      payload: data.payload.present ? data.payload.value : this.payload,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReviewDraft(')
          ..write('scope: $scope, ')
          ..write('id: $id, ')
          ..write('payload: $payload')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(scope, id, payload);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReviewDraft && other.scope == this.scope && other.id == this.id && other.payload == this.payload);
}

class ReviewDraftsCompanion extends UpdateCompanion<ReviewDraft> {
  final Value<String> scope;
  final Value<String> id;
  final Value<String> payload;
  final Value<int> rowid;
  const ReviewDraftsCompanion({
    this.scope = const Value.absent(),
    this.id = const Value.absent(),
    this.payload = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReviewDraftsCompanion.insert({
    required String scope,
    required String id,
    required String payload,
    this.rowid = const Value.absent(),
  }) : scope = Value(scope),
       id = Value(id),
       payload = Value(payload);
  static Insertable<ReviewDraft> custom({
    Expression<String>? scope,
    Expression<String>? id,
    Expression<String>? payload,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (scope != null) 'scope': scope,
      if (id != null) 'id': id,
      if (payload != null) 'payload': payload,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReviewDraftsCompanion copyWith({Value<String>? scope, Value<String>? id, Value<String>? payload, Value<int>? rowid}) {
    return ReviewDraftsCompanion(
      scope: scope ?? this.scope,
      id: id ?? this.id,
      payload: payload ?? this.payload,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReviewDraftsCompanion(')
          ..write('scope: $scope, ')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedFavoritesTable extends CachedFavorites with TableInfo<$CachedFavoritesTable, CachedFavorite> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedFavoritesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta('deviceId');
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _selectedMeta = const VerificationMeta('selected');
  @override
  late final GeneratedColumn<bool> selected = GeneratedColumn<bool>(
    'selected',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("selected" IN (0, 1))'),
  );
  static const VerificationMeta _serverSelectedMeta = const VerificationMeta('serverSelected');
  @override
  late final GeneratedColumn<bool> serverSelected = GeneratedColumn<bool>(
    'server_selected',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("server_selected" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [scope, deviceId, selected, serverSelected];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_favorites';
  @override
  VerificationContext validateIntegrity(Insertable<CachedFavorite> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('scope')) {
      context.handle(_scopeMeta, scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta));
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(_deviceIdMeta, deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta));
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('selected')) {
      context.handle(_selectedMeta, selected.isAcceptableOrUnknown(data['selected']!, _selectedMeta));
    } else if (isInserting) {
      context.missing(_selectedMeta);
    }
    if (data.containsKey('server_selected')) {
      context.handle(
        _serverSelectedMeta,
        serverSelected.isAcceptableOrUnknown(data['server_selected']!, _serverSelectedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {scope, deviceId};
  @override
  CachedFavorite map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedFavorite(
      scope: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}scope'])!,
      deviceId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}device_id'])!,
      selected: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}selected'])!,
      serverSelected: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}server_selected'])!,
    );
  }

  @override
  $CachedFavoritesTable createAlias(String alias) {
    return $CachedFavoritesTable(attachedDatabase, alias);
  }
}

class CachedFavorite extends DataClass implements Insertable<CachedFavorite> {
  final String scope;
  final String deviceId;
  final bool selected;
  final bool serverSelected;
  const CachedFavorite({
    required this.scope,
    required this.deviceId,
    required this.selected,
    required this.serverSelected,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['scope'] = Variable<String>(scope);
    map['device_id'] = Variable<String>(deviceId);
    map['selected'] = Variable<bool>(selected);
    map['server_selected'] = Variable<bool>(serverSelected);
    return map;
  }

  CachedFavoritesCompanion toCompanion(bool nullToAbsent) {
    return CachedFavoritesCompanion(
      scope: Value(scope),
      deviceId: Value(deviceId),
      selected: Value(selected),
      serverSelected: Value(serverSelected),
    );
  }

  factory CachedFavorite.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedFavorite(
      scope: serializer.fromJson<String>(json['scope']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      selected: serializer.fromJson<bool>(json['selected']),
      serverSelected: serializer.fromJson<bool>(json['serverSelected']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'scope': serializer.toJson<String>(scope),
      'deviceId': serializer.toJson<String>(deviceId),
      'selected': serializer.toJson<bool>(selected),
      'serverSelected': serializer.toJson<bool>(serverSelected),
    };
  }

  CachedFavorite copyWith({String? scope, String? deviceId, bool? selected, bool? serverSelected}) => CachedFavorite(
    scope: scope ?? this.scope,
    deviceId: deviceId ?? this.deviceId,
    selected: selected ?? this.selected,
    serverSelected: serverSelected ?? this.serverSelected,
  );
  CachedFavorite copyWithCompanion(CachedFavoritesCompanion data) {
    return CachedFavorite(
      scope: data.scope.present ? data.scope.value : this.scope,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      selected: data.selected.present ? data.selected.value : this.selected,
      serverSelected: data.serverSelected.present ? data.serverSelected.value : this.serverSelected,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedFavorite(')
          ..write('scope: $scope, ')
          ..write('deviceId: $deviceId, ')
          ..write('selected: $selected, ')
          ..write('serverSelected: $serverSelected')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(scope, deviceId, selected, serverSelected);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedFavorite &&
          other.scope == this.scope &&
          other.deviceId == this.deviceId &&
          other.selected == this.selected &&
          other.serverSelected == this.serverSelected);
}

class CachedFavoritesCompanion extends UpdateCompanion<CachedFavorite> {
  final Value<String> scope;
  final Value<String> deviceId;
  final Value<bool> selected;
  final Value<bool> serverSelected;
  final Value<int> rowid;
  const CachedFavoritesCompanion({
    this.scope = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.selected = const Value.absent(),
    this.serverSelected = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedFavoritesCompanion.insert({
    required String scope,
    required String deviceId,
    required bool selected,
    this.serverSelected = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : scope = Value(scope),
       deviceId = Value(deviceId),
       selected = Value(selected);
  static Insertable<CachedFavorite> custom({
    Expression<String>? scope,
    Expression<String>? deviceId,
    Expression<bool>? selected,
    Expression<bool>? serverSelected,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (scope != null) 'scope': scope,
      if (deviceId != null) 'device_id': deviceId,
      if (selected != null) 'selected': selected,
      if (serverSelected != null) 'server_selected': serverSelected,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedFavoritesCompanion copyWith({
    Value<String>? scope,
    Value<String>? deviceId,
    Value<bool>? selected,
    Value<bool>? serverSelected,
    Value<int>? rowid,
  }) {
    return CachedFavoritesCompanion(
      scope: scope ?? this.scope,
      deviceId: deviceId ?? this.deviceId,
      selected: selected ?? this.selected,
      serverSelected: serverSelected ?? this.serverSelected,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (selected.present) {
      map['selected'] = Variable<bool>(selected.value);
    }
    if (serverSelected.present) {
      map['server_selected'] = Variable<bool>(serverSelected.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedFavoritesCompanion(')
          ..write('scope: $scope, ')
          ..write('deviceId: $deviceId, ')
          ..write('selected: $selected, ')
          ..write('serverSelected: $serverSelected, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$OfflineDatabase extends GeneratedDatabase {
  _$OfflineDatabase(QueryExecutor e) : super(e);
  $OfflineDatabaseManager get managers => $OfflineDatabaseManager(this);
  late final $CachedReviewsTable cachedReviews = $CachedReviewsTable(this);
  late final $PendingOperationsTable pendingOperations = $PendingOperationsTable(this);
  late final $RejectedOperationsTable rejectedOperations = $RejectedOperationsTable(this);
  late final $SyncMetadataTable syncMetadata = $SyncMetadataTable(this);
  late final $ReviewDraftsTable reviewDrafts = $ReviewDraftsTable(this);
  late final $CachedFavoritesTable cachedFavorites = $CachedFavoritesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    cachedReviews,
    pendingOperations,
    rejectedOperations,
    syncMetadata,
    reviewDrafts,
    cachedFavorites,
  ];
}

typedef $$CachedReviewsTableCreateCompanionBuilder = CachedReviewsCompanion Function({
  required String scope,
  required String id,
  Value<String?> serverJson,
  required String displayJson,
  Value<int> rowid,
});
typedef $$CachedReviewsTableUpdateCompanionBuilder = CachedReviewsCompanion Function({
  Value<String> scope,
  Value<String> id,
  Value<String?> serverJson,
  Value<String> displayJson,
  Value<int> rowid,
});

class $$CachedReviewsTableFilterComposer extends Composer<_$OfflineDatabase, $CachedReviewsTable> {
  $$CachedReviewsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get serverJson =>
      $composableBuilder(column: $table.serverJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get displayJson =>
      $composableBuilder(column: $table.displayJson, builder: (column) => ColumnFilters(column));
}

class $$CachedReviewsTableOrderingComposer extends Composer<_$OfflineDatabase, $CachedReviewsTable> {
  $$CachedReviewsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get serverJson =>
      $composableBuilder(column: $table.serverJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get displayJson =>
      $composableBuilder(column: $table.displayJson, builder: (column) => ColumnOrderings(column));
}

class $$CachedReviewsTableAnnotationComposer extends Composer<_$OfflineDatabase, $CachedReviewsTable> {
  $$CachedReviewsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get scope => $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get serverJson => $composableBuilder(column: $table.serverJson, builder: (column) => column);

  GeneratedColumn<String> get displayJson =>
      $composableBuilder(column: $table.displayJson, builder: (column) => column);
}

class $$CachedReviewsTableTableManager
    extends
        RootTableManager<
          _$OfflineDatabase,
          $CachedReviewsTable,
          CachedReview,
          $$CachedReviewsTableFilterComposer,
          $$CachedReviewsTableOrderingComposer,
          $$CachedReviewsTableAnnotationComposer,
          $$CachedReviewsTableCreateCompanionBuilder,
          $$CachedReviewsTableUpdateCompanionBuilder,
          (CachedReview, BaseReferences<_$OfflineDatabase, $CachedReviewsTable, CachedReview>),
          CachedReview,
          PrefetchHooks Function()
        > {
  $$CachedReviewsTableTableManager(_$OfflineDatabase db, $CachedReviewsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$CachedReviewsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$CachedReviewsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$CachedReviewsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> scope = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String?> serverJson = const Value.absent(),
                Value<String> displayJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedReviewsCompanion(
                scope: scope,
                id: id,
                serverJson: serverJson,
                displayJson: displayJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String scope,
                required String id,
                Value<String?> serverJson = const Value.absent(),
                required String displayJson,
                Value<int> rowid = const Value.absent(),
              }) => CachedReviewsCompanion.insert(
                scope: scope,
                id: id,
                serverJson: serverJson,
                displayJson: displayJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedReviewsTable, CachedReview>(table),
                  BaseReferences<_$OfflineDatabase, $CachedReviewsTable, CachedReview>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedReviewsTableProcessedTableManager =
    ProcessedTableManager<
      _$OfflineDatabase,
      $CachedReviewsTable,
      CachedReview,
      $$CachedReviewsTableFilterComposer,
      $$CachedReviewsTableOrderingComposer,
      $$CachedReviewsTableAnnotationComposer,
      $$CachedReviewsTableCreateCompanionBuilder,
      $$CachedReviewsTableUpdateCompanionBuilder,
      (CachedReview, BaseReferences<_$OfflineDatabase, $CachedReviewsTable, CachedReview>),
      CachedReview,
      PrefetchHooks Function()
    >;
typedef $$PendingOperationsTableCreateCompanionBuilder = PendingOperationsCompanion Function({
  Value<int> sequence,
  required String scope,
  required String operationId,
  required String kind,
  required String entityId,
  required String requestJson,
  Value<String?> optimisticJson,
  Value<int> attempts,
  required DateTime createdAt,
  Value<DateTime?> nextAttemptAt,
});
typedef $$PendingOperationsTableUpdateCompanionBuilder = PendingOperationsCompanion Function({
  Value<int> sequence,
  Value<String> scope,
  Value<String> operationId,
  Value<String> kind,
  Value<String> entityId,
  Value<String> requestJson,
  Value<String?> optimisticJson,
  Value<int> attempts,
  Value<DateTime> createdAt,
  Value<DateTime?> nextAttemptAt,
});

class $$PendingOperationsTableFilterComposer extends Composer<_$OfflineDatabase, $PendingOperationsTable> {
  $$PendingOperationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get sequence =>
      $composableBuilder(column: $table.sequence, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get operationId =>
      $composableBuilder(column: $table.operationId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get requestJson =>
      $composableBuilder(column: $table.requestJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get optimisticJson =>
      $composableBuilder(column: $table.optimisticJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get nextAttemptAt =>
      $composableBuilder(column: $table.nextAttemptAt, builder: (column) => ColumnFilters(column));
}

class $$PendingOperationsTableOrderingComposer extends Composer<_$OfflineDatabase, $PendingOperationsTable> {
  $$PendingOperationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get sequence =>
      $composableBuilder(column: $table.sequence, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get operationId =>
      $composableBuilder(column: $table.operationId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get requestJson =>
      $composableBuilder(column: $table.requestJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get optimisticJson =>
      $composableBuilder(column: $table.optimisticJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get nextAttemptAt =>
      $composableBuilder(column: $table.nextAttemptAt, builder: (column) => ColumnOrderings(column));
}

class $$PendingOperationsTableAnnotationComposer extends Composer<_$OfflineDatabase, $PendingOperationsTable> {
  $$PendingOperationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get sequence => $composableBuilder(column: $table.sequence, builder: (column) => column);

  GeneratedColumn<String> get scope => $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<String> get operationId =>
      $composableBuilder(column: $table.operationId, builder: (column) => column);

  GeneratedColumn<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get entityId => $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get requestJson =>
      $composableBuilder(column: $table.requestJson, builder: (column) => column);

  GeneratedColumn<String> get optimisticJson =>
      $composableBuilder(column: $table.optimisticJson, builder: (column) => column);

  GeneratedColumn<int> get attempts => $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get nextAttemptAt =>
      $composableBuilder(column: $table.nextAttemptAt, builder: (column) => column);
}

class $$PendingOperationsTableTableManager
    extends
        RootTableManager<
          _$OfflineDatabase,
          $PendingOperationsTable,
          PendingOperation,
          $$PendingOperationsTableFilterComposer,
          $$PendingOperationsTableOrderingComposer,
          $$PendingOperationsTableAnnotationComposer,
          $$PendingOperationsTableCreateCompanionBuilder,
          $$PendingOperationsTableUpdateCompanionBuilder,
          (PendingOperation, BaseReferences<_$OfflineDatabase, $PendingOperationsTable, PendingOperation>),
          PendingOperation,
          PrefetchHooks Function()
        > {
  $$PendingOperationsTableTableManager(_$OfflineDatabase db, $PendingOperationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$PendingOperationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$PendingOperationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$PendingOperationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> sequence = const Value.absent(),
                Value<String> scope = const Value.absent(),
                Value<String> operationId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> entityId = const Value.absent(),
                Value<String> requestJson = const Value.absent(),
                Value<String?> optimisticJson = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> nextAttemptAt = const Value.absent(),
              }) => PendingOperationsCompanion(
                sequence: sequence,
                scope: scope,
                operationId: operationId,
                kind: kind,
                entityId: entityId,
                requestJson: requestJson,
                optimisticJson: optimisticJson,
                attempts: attempts,
                createdAt: createdAt,
                nextAttemptAt: nextAttemptAt,
              ),
          createCompanionCallback:
              ({
                Value<int> sequence = const Value.absent(),
                required String scope,
                required String operationId,
                required String kind,
                required String entityId,
                required String requestJson,
                Value<String?> optimisticJson = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                required DateTime createdAt,
                Value<DateTime?> nextAttemptAt = const Value.absent(),
              }) => PendingOperationsCompanion.insert(
                sequence: sequence,
                scope: scope,
                operationId: operationId,
                kind: kind,
                entityId: entityId,
                requestJson: requestJson,
                optimisticJson: optimisticJson,
                attempts: attempts,
                createdAt: createdAt,
                nextAttemptAt: nextAttemptAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PendingOperationsTable, PendingOperation>(table),
                  BaseReferences<_$OfflineDatabase, $PendingOperationsTable, PendingOperation>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PendingOperationsTableProcessedTableManager =
    ProcessedTableManager<
      _$OfflineDatabase,
      $PendingOperationsTable,
      PendingOperation,
      $$PendingOperationsTableFilterComposer,
      $$PendingOperationsTableOrderingComposer,
      $$PendingOperationsTableAnnotationComposer,
      $$PendingOperationsTableCreateCompanionBuilder,
      $$PendingOperationsTableUpdateCompanionBuilder,
      (PendingOperation, BaseReferences<_$OfflineDatabase, $PendingOperationsTable, PendingOperation>),
      PendingOperation,
      PrefetchHooks Function()
    >;
typedef $$RejectedOperationsTableCreateCompanionBuilder = RejectedOperationsCompanion Function({
  required String scope,
  required String operationId,
  required String entityId,
  required String kind,
  required String message,
  required String originalPayload,
  required DateTime rejectedAt,
  Value<int> rowid,
});
typedef $$RejectedOperationsTableUpdateCompanionBuilder = RejectedOperationsCompanion Function({
  Value<String> scope,
  Value<String> operationId,
  Value<String> entityId,
  Value<String> kind,
  Value<String> message,
  Value<String> originalPayload,
  Value<DateTime> rejectedAt,
  Value<int> rowid,
});

class $$RejectedOperationsTableFilterComposer extends Composer<_$OfflineDatabase, $RejectedOperationsTable> {
  $$RejectedOperationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get operationId =>
      $composableBuilder(column: $table.operationId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get message =>
      $composableBuilder(column: $table.message, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get originalPayload =>
      $composableBuilder(column: $table.originalPayload, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get rejectedAt =>
      $composableBuilder(column: $table.rejectedAt, builder: (column) => ColumnFilters(column));
}

class $$RejectedOperationsTableOrderingComposer extends Composer<_$OfflineDatabase, $RejectedOperationsTable> {
  $$RejectedOperationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get operationId =>
      $composableBuilder(column: $table.operationId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get message =>
      $composableBuilder(column: $table.message, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get originalPayload =>
      $composableBuilder(column: $table.originalPayload, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get rejectedAt =>
      $composableBuilder(column: $table.rejectedAt, builder: (column) => ColumnOrderings(column));
}

class $$RejectedOperationsTableAnnotationComposer extends Composer<_$OfflineDatabase, $RejectedOperationsTable> {
  $$RejectedOperationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get scope => $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<String> get operationId =>
      $composableBuilder(column: $table.operationId, builder: (column) => column);

  GeneratedColumn<String> get entityId => $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get message => $composableBuilder(column: $table.message, builder: (column) => column);

  GeneratedColumn<String> get originalPayload =>
      $composableBuilder(column: $table.originalPayload, builder: (column) => column);

  GeneratedColumn<DateTime> get rejectedAt =>
      $composableBuilder(column: $table.rejectedAt, builder: (column) => column);
}

class $$RejectedOperationsTableTableManager
    extends
        RootTableManager<
          _$OfflineDatabase,
          $RejectedOperationsTable,
          RejectedOperation,
          $$RejectedOperationsTableFilterComposer,
          $$RejectedOperationsTableOrderingComposer,
          $$RejectedOperationsTableAnnotationComposer,
          $$RejectedOperationsTableCreateCompanionBuilder,
          $$RejectedOperationsTableUpdateCompanionBuilder,
          (RejectedOperation, BaseReferences<_$OfflineDatabase, $RejectedOperationsTable, RejectedOperation>),
          RejectedOperation,
          PrefetchHooks Function()
        > {
  $$RejectedOperationsTableTableManager(_$OfflineDatabase db, $RejectedOperationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$RejectedOperationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$RejectedOperationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$RejectedOperationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> scope = const Value.absent(),
                Value<String> operationId = const Value.absent(),
                Value<String> entityId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> message = const Value.absent(),
                Value<String> originalPayload = const Value.absent(),
                Value<DateTime> rejectedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RejectedOperationsCompanion(
                scope: scope,
                operationId: operationId,
                entityId: entityId,
                kind: kind,
                message: message,
                originalPayload: originalPayload,
                rejectedAt: rejectedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String scope,
                required String operationId,
                required String entityId,
                required String kind,
                required String message,
                required String originalPayload,
                required DateTime rejectedAt,
                Value<int> rowid = const Value.absent(),
              }) => RejectedOperationsCompanion.insert(
                scope: scope,
                operationId: operationId,
                entityId: entityId,
                kind: kind,
                message: message,
                originalPayload: originalPayload,
                rejectedAt: rejectedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RejectedOperationsTable, RejectedOperation>(table),
                  BaseReferences<_$OfflineDatabase, $RejectedOperationsTable, RejectedOperation>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RejectedOperationsTableProcessedTableManager =
    ProcessedTableManager<
      _$OfflineDatabase,
      $RejectedOperationsTable,
      RejectedOperation,
      $$RejectedOperationsTableFilterComposer,
      $$RejectedOperationsTableOrderingComposer,
      $$RejectedOperationsTableAnnotationComposer,
      $$RejectedOperationsTableCreateCompanionBuilder,
      $$RejectedOperationsTableUpdateCompanionBuilder,
      (RejectedOperation, BaseReferences<_$OfflineDatabase, $RejectedOperationsTable, RejectedOperation>),
      RejectedOperation,
      PrefetchHooks Function()
    >;
typedef $$SyncMetadataTableCreateCompanionBuilder = SyncMetadataCompanion Function({
  required String scope,
  Value<String> phase,
  Value<String?> message,
  Value<DateTime?> lastRefresh,
  Value<int> rowid,
});
typedef $$SyncMetadataTableUpdateCompanionBuilder = SyncMetadataCompanion Function({
  Value<String> scope,
  Value<String> phase,
  Value<String?> message,
  Value<DateTime?> lastRefresh,
  Value<int> rowid,
});

class $$SyncMetadataTableFilterComposer extends Composer<_$OfflineDatabase, $SyncMetadataTable> {
  $$SyncMetadataTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get phase =>
      $composableBuilder(column: $table.phase, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get message =>
      $composableBuilder(column: $table.message, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastRefresh =>
      $composableBuilder(column: $table.lastRefresh, builder: (column) => ColumnFilters(column));
}

class $$SyncMetadataTableOrderingComposer extends Composer<_$OfflineDatabase, $SyncMetadataTable> {
  $$SyncMetadataTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get phase =>
      $composableBuilder(column: $table.phase, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get message =>
      $composableBuilder(column: $table.message, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastRefresh =>
      $composableBuilder(column: $table.lastRefresh, builder: (column) => ColumnOrderings(column));
}

class $$SyncMetadataTableAnnotationComposer extends Composer<_$OfflineDatabase, $SyncMetadataTable> {
  $$SyncMetadataTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get scope => $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<String> get phase => $composableBuilder(column: $table.phase, builder: (column) => column);

  GeneratedColumn<String> get message => $composableBuilder(column: $table.message, builder: (column) => column);

  GeneratedColumn<DateTime> get lastRefresh =>
      $composableBuilder(column: $table.lastRefresh, builder: (column) => column);
}

class $$SyncMetadataTableTableManager
    extends
        RootTableManager<
          _$OfflineDatabase,
          $SyncMetadataTable,
          SyncMetadataData,
          $$SyncMetadataTableFilterComposer,
          $$SyncMetadataTableOrderingComposer,
          $$SyncMetadataTableAnnotationComposer,
          $$SyncMetadataTableCreateCompanionBuilder,
          $$SyncMetadataTableUpdateCompanionBuilder,
          (SyncMetadataData, BaseReferences<_$OfflineDatabase, $SyncMetadataTable, SyncMetadataData>),
          SyncMetadataData,
          PrefetchHooks Function()
        > {
  $$SyncMetadataTableTableManager(_$OfflineDatabase db, $SyncMetadataTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SyncMetadataTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SyncMetadataTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SyncMetadataTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> scope = const Value.absent(),
                Value<String> phase = const Value.absent(),
                Value<String?> message = const Value.absent(),
                Value<DateTime?> lastRefresh = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncMetadataCompanion(
                scope: scope,
                phase: phase,
                message: message,
                lastRefresh: lastRefresh,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String scope,
                Value<String> phase = const Value.absent(),
                Value<String?> message = const Value.absent(),
                Value<DateTime?> lastRefresh = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncMetadataCompanion.insert(
                scope: scope,
                phase: phase,
                message: message,
                lastRefresh: lastRefresh,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncMetadataTable, SyncMetadataData>(table),
                  BaseReferences<_$OfflineDatabase, $SyncMetadataTable, SyncMetadataData>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncMetadataTableProcessedTableManager =
    ProcessedTableManager<
      _$OfflineDatabase,
      $SyncMetadataTable,
      SyncMetadataData,
      $$SyncMetadataTableFilterComposer,
      $$SyncMetadataTableOrderingComposer,
      $$SyncMetadataTableAnnotationComposer,
      $$SyncMetadataTableCreateCompanionBuilder,
      $$SyncMetadataTableUpdateCompanionBuilder,
      (SyncMetadataData, BaseReferences<_$OfflineDatabase, $SyncMetadataTable, SyncMetadataData>),
      SyncMetadataData,
      PrefetchHooks Function()
    >;
typedef $$ReviewDraftsTableCreateCompanionBuilder = ReviewDraftsCompanion Function({
  required String scope,
  required String id,
  required String payload,
  Value<int> rowid,
});
typedef $$ReviewDraftsTableUpdateCompanionBuilder = ReviewDraftsCompanion Function({
  Value<String> scope,
  Value<String> id,
  Value<String> payload,
  Value<int> rowid,
});

class $$ReviewDraftsTableFilterComposer extends Composer<_$OfflineDatabase, $ReviewDraftsTable> {
  $$ReviewDraftsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => ColumnFilters(column));
}

class $$ReviewDraftsTableOrderingComposer extends Composer<_$OfflineDatabase, $ReviewDraftsTable> {
  $$ReviewDraftsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => ColumnOrderings(column));
}

class $$ReviewDraftsTableAnnotationComposer extends Composer<_$OfflineDatabase, $ReviewDraftsTable> {
  $$ReviewDraftsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get scope => $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get payload => $composableBuilder(column: $table.payload, builder: (column) => column);
}

class $$ReviewDraftsTableTableManager
    extends
        RootTableManager<
          _$OfflineDatabase,
          $ReviewDraftsTable,
          ReviewDraft,
          $$ReviewDraftsTableFilterComposer,
          $$ReviewDraftsTableOrderingComposer,
          $$ReviewDraftsTableAnnotationComposer,
          $$ReviewDraftsTableCreateCompanionBuilder,
          $$ReviewDraftsTableUpdateCompanionBuilder,
          (ReviewDraft, BaseReferences<_$OfflineDatabase, $ReviewDraftsTable, ReviewDraft>),
          ReviewDraft,
          PrefetchHooks Function()
        > {
  $$ReviewDraftsTableTableManager(_$OfflineDatabase db, $ReviewDraftsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ReviewDraftsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ReviewDraftsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ReviewDraftsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> scope = const Value.absent(),
            Value<String> id = const Value.absent(),
            Value<String> payload = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => ReviewDraftsCompanion(scope: scope, id: id, payload: payload, rowid: rowid),
          createCompanionCallback: ({
            required String scope,
            required String id,
            required String payload,
            Value<int> rowid = const Value.absent(),
          }) => ReviewDraftsCompanion.insert(scope: scope, id: id, payload: payload, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReviewDraftsTable, ReviewDraft>(table),
                  BaseReferences<_$OfflineDatabase, $ReviewDraftsTable, ReviewDraft>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReviewDraftsTableProcessedTableManager =
    ProcessedTableManager<
      _$OfflineDatabase,
      $ReviewDraftsTable,
      ReviewDraft,
      $$ReviewDraftsTableFilterComposer,
      $$ReviewDraftsTableOrderingComposer,
      $$ReviewDraftsTableAnnotationComposer,
      $$ReviewDraftsTableCreateCompanionBuilder,
      $$ReviewDraftsTableUpdateCompanionBuilder,
      (ReviewDraft, BaseReferences<_$OfflineDatabase, $ReviewDraftsTable, ReviewDraft>),
      ReviewDraft,
      PrefetchHooks Function()
    >;
typedef $$CachedFavoritesTableCreateCompanionBuilder = CachedFavoritesCompanion Function({
  required String scope,
  required String deviceId,
  required bool selected,
  Value<bool> serverSelected,
  Value<int> rowid,
});
typedef $$CachedFavoritesTableUpdateCompanionBuilder = CachedFavoritesCompanion Function({
  Value<String> scope,
  Value<String> deviceId,
  Value<bool> selected,
  Value<bool> serverSelected,
  Value<int> rowid,
});

class $$CachedFavoritesTableFilterComposer extends Composer<_$OfflineDatabase, $CachedFavoritesTable> {
  $$CachedFavoritesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get selected =>
      $composableBuilder(column: $table.selected, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get serverSelected =>
      $composableBuilder(column: $table.serverSelected, builder: (column) => ColumnFilters(column));
}

class $$CachedFavoritesTableOrderingComposer extends Composer<_$OfflineDatabase, $CachedFavoritesTable> {
  $$CachedFavoritesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get selected =>
      $composableBuilder(column: $table.selected, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get serverSelected =>
      $composableBuilder(column: $table.serverSelected, builder: (column) => ColumnOrderings(column));
}

class $$CachedFavoritesTableAnnotationComposer extends Composer<_$OfflineDatabase, $CachedFavoritesTable> {
  $$CachedFavoritesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get scope => $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<String> get deviceId => $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<bool> get selected => $composableBuilder(column: $table.selected, builder: (column) => column);

  GeneratedColumn<bool> get serverSelected =>
      $composableBuilder(column: $table.serverSelected, builder: (column) => column);
}

class $$CachedFavoritesTableTableManager
    extends
        RootTableManager<
          _$OfflineDatabase,
          $CachedFavoritesTable,
          CachedFavorite,
          $$CachedFavoritesTableFilterComposer,
          $$CachedFavoritesTableOrderingComposer,
          $$CachedFavoritesTableAnnotationComposer,
          $$CachedFavoritesTableCreateCompanionBuilder,
          $$CachedFavoritesTableUpdateCompanionBuilder,
          (CachedFavorite, BaseReferences<_$OfflineDatabase, $CachedFavoritesTable, CachedFavorite>),
          CachedFavorite,
          PrefetchHooks Function()
        > {
  $$CachedFavoritesTableTableManager(_$OfflineDatabase db, $CachedFavoritesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$CachedFavoritesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$CachedFavoritesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$CachedFavoritesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> scope = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<bool> selected = const Value.absent(),
                Value<bool> serverSelected = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedFavoritesCompanion(
                scope: scope,
                deviceId: deviceId,
                selected: selected,
                serverSelected: serverSelected,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String scope,
                required String deviceId,
                required bool selected,
                Value<bool> serverSelected = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedFavoritesCompanion.insert(
                scope: scope,
                deviceId: deviceId,
                selected: selected,
                serverSelected: serverSelected,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedFavoritesTable, CachedFavorite>(table),
                  BaseReferences<_$OfflineDatabase, $CachedFavoritesTable, CachedFavorite>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedFavoritesTableProcessedTableManager =
    ProcessedTableManager<
      _$OfflineDatabase,
      $CachedFavoritesTable,
      CachedFavorite,
      $$CachedFavoritesTableFilterComposer,
      $$CachedFavoritesTableOrderingComposer,
      $$CachedFavoritesTableAnnotationComposer,
      $$CachedFavoritesTableCreateCompanionBuilder,
      $$CachedFavoritesTableUpdateCompanionBuilder,
      (CachedFavorite, BaseReferences<_$OfflineDatabase, $CachedFavoritesTable, CachedFavorite>),
      CachedFavorite,
      PrefetchHooks Function()
    >;

class $OfflineDatabaseManager {
  final _$OfflineDatabase _db;
  $OfflineDatabaseManager(this._db);
  $$CachedReviewsTableTableManager get cachedReviews => $$CachedReviewsTableTableManager(_db, _db.cachedReviews);
  $$PendingOperationsTableTableManager get pendingOperations =>
      $$PendingOperationsTableTableManager(_db, _db.pendingOperations);
  $$RejectedOperationsTableTableManager get rejectedOperations =>
      $$RejectedOperationsTableTableManager(_db, _db.rejectedOperations);
  $$SyncMetadataTableTableManager get syncMetadata => $$SyncMetadataTableTableManager(_db, _db.syncMetadata);
  $$ReviewDraftsTableTableManager get reviewDrafts => $$ReviewDraftsTableTableManager(_db, _db.reviewDrafts);
  $$CachedFavoritesTableTableManager get cachedFavorites =>
      $$CachedFavoritesTableTableManager(_db, _db.cachedFavorites);
}
