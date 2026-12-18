// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ClientRowsTable extends ClientRows
    with TableInfo<$ClientRowsTable, ClientRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ClientRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<int> userId = GeneratedColumn<int>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _clientIdMeta = const VerificationMeta(
    'clientId',
  );
  @override
  late final GeneratedColumn<int> clientId = GeneratedColumn<int>(
    'client_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _searchTextMeta = const VerificationMeta(
    'searchText',
  );
  @override
  late final GeneratedColumn<String> searchText = GeneratedColumn<String>(
    'search_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    userId,
    clientId,
    position,
    searchText,
    payload,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'client_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<ClientRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('client_id')) {
      context.handle(
        _clientIdMeta,
        clientId.isAcceptableOrUnknown(data['client_id']!, _clientIdMeta),
      );
    } else if (isInserting) {
      context.missing(_clientIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('search_text')) {
      context.handle(
        _searchTextMeta,
        searchText.isAcceptableOrUnknown(data['search_text']!, _searchTextMeta),
      );
    } else if (isInserting) {
      context.missing(_searchTextMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId, clientId};
  @override
  ClientRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ClientRow(
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}user_id'],
      )!,
      clientId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}client_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      searchText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}search_text'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
    );
  }

  @override
  $ClientRowsTable createAlias(String alias) {
    return $ClientRowsTable(attachedDatabase, alias);
  }
}

class ClientRow extends DataClass implements Insertable<ClientRow> {
  final int userId;
  final int clientId;

  /// Where the row sits in the server's newest-first list. The API row has
  /// no created date, so the order it arrived in is the only record of it.
  final int position;

  /// The fields the server searches, lower-cased and one per line.
  final String searchText;

  /// The whole API row as JSON, so a field the server adds later is already
  /// on the phone and needs no new column here.
  final String payload;
  const ClientRow({
    required this.userId,
    required this.clientId,
    required this.position,
    required this.searchText,
    required this.payload,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['user_id'] = Variable<int>(userId);
    map['client_id'] = Variable<int>(clientId);
    map['position'] = Variable<int>(position);
    map['search_text'] = Variable<String>(searchText);
    map['payload'] = Variable<String>(payload);
    return map;
  }

  ClientRowsCompanion toCompanion(bool nullToAbsent) {
    return ClientRowsCompanion(
      userId: Value(userId),
      clientId: Value(clientId),
      position: Value(position),
      searchText: Value(searchText),
      payload: Value(payload),
    );
  }

  factory ClientRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ClientRow(
      userId: serializer.fromJson<int>(json['userId']),
      clientId: serializer.fromJson<int>(json['clientId']),
      position: serializer.fromJson<int>(json['position']),
      searchText: serializer.fromJson<String>(json['searchText']),
      payload: serializer.fromJson<String>(json['payload']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'userId': serializer.toJson<int>(userId),
      'clientId': serializer.toJson<int>(clientId),
      'position': serializer.toJson<int>(position),
      'searchText': serializer.toJson<String>(searchText),
      'payload': serializer.toJson<String>(payload),
    };
  }

  ClientRow copyWith({
    int? userId,
    int? clientId,
    int? position,
    String? searchText,
    String? payload,
  }) => ClientRow(
    userId: userId ?? this.userId,
    clientId: clientId ?? this.clientId,
    position: position ?? this.position,
    searchText: searchText ?? this.searchText,
    payload: payload ?? this.payload,
  );
  ClientRow copyWithCompanion(ClientRowsCompanion data) {
    return ClientRow(
      userId: data.userId.present ? data.userId.value : this.userId,
      clientId: data.clientId.present ? data.clientId.value : this.clientId,
      position: data.position.present ? data.position.value : this.position,
      searchText: data.searchText.present
          ? data.searchText.value
          : this.searchText,
      payload: data.payload.present ? data.payload.value : this.payload,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ClientRow(')
          ..write('userId: $userId, ')
          ..write('clientId: $clientId, ')
          ..write('position: $position, ')
          ..write('searchText: $searchText, ')
          ..write('payload: $payload')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(userId, clientId, position, searchText, payload);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ClientRow &&
          other.userId == this.userId &&
          other.clientId == this.clientId &&
          other.position == this.position &&
          other.searchText == this.searchText &&
          other.payload == this.payload);
}

class ClientRowsCompanion extends UpdateCompanion<ClientRow> {
  final Value<int> userId;
  final Value<int> clientId;
  final Value<int> position;
  final Value<String> searchText;
  final Value<String> payload;
  final Value<int> rowid;
  const ClientRowsCompanion({
    this.userId = const Value.absent(),
    this.clientId = const Value.absent(),
    this.position = const Value.absent(),
    this.searchText = const Value.absent(),
    this.payload = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ClientRowsCompanion.insert({
    required int userId,
    required int clientId,
    required int position,
    required String searchText,
    required String payload,
    this.rowid = const Value.absent(),
  }) : userId = Value(userId),
       clientId = Value(clientId),
       position = Value(position),
       searchText = Value(searchText),
       payload = Value(payload);
  static Insertable<ClientRow> custom({
    Expression<int>? userId,
    Expression<int>? clientId,
    Expression<int>? position,
    Expression<String>? searchText,
    Expression<String>? payload,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (clientId != null) 'client_id': clientId,
      if (position != null) 'position': position,
      if (searchText != null) 'search_text': searchText,
      if (payload != null) 'payload': payload,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ClientRowsCompanion copyWith({
    Value<int>? userId,
    Value<int>? clientId,
    Value<int>? position,
    Value<String>? searchText,
    Value<String>? payload,
    Value<int>? rowid,
  }) {
    return ClientRowsCompanion(
      userId: userId ?? this.userId,
      clientId: clientId ?? this.clientId,
      position: position ?? this.position,
      searchText: searchText ?? this.searchText,
      payload: payload ?? this.payload,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<int>(userId.value);
    }
    if (clientId.present) {
      map['client_id'] = Variable<int>(clientId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (searchText.present) {
      map['search_text'] = Variable<String>(searchText.value);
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
    return (StringBuffer('ClientRowsCompanion(')
          ..write('userId: $userId, ')
          ..write('clientId: $clientId, ')
          ..write('position: $position, ')
          ..write('searchText: $searchText, ')
          ..write('payload: $payload, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ClientSyncsTable extends ClientSyncs
    with TableInfo<$ClientSyncsTable, ClientSync> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ClientSyncsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<int> userId = GeneratedColumn<int>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<String> version = GeneratedColumn<String>(
    'version',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [userId, version, syncedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'client_syncs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ClientSync> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_syncedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId};
  @override
  ClientSync map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ClientSync(
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}user_id'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}version'],
      ),
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      )!,
    );
  }

  @override
  $ClientSyncsTable createAlias(String alias) {
    return $ClientSyncsTable(attachedDatabase, alias);
  }
}

class ClientSync extends DataClass implements Insertable<ClientSync> {
  final int userId;

  /// Null when the server has no sync-state endpoint to ask.
  final String? version;
  final DateTime syncedAt;
  const ClientSync({
    required this.userId,
    this.version,
    required this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['user_id'] = Variable<int>(userId);
    if (!nullToAbsent || version != null) {
      map['version'] = Variable<String>(version);
    }
    map['synced_at'] = Variable<DateTime>(syncedAt);
    return map;
  }

  ClientSyncsCompanion toCompanion(bool nullToAbsent) {
    return ClientSyncsCompanion(
      userId: Value(userId),
      version: version == null && nullToAbsent
          ? const Value.absent()
          : Value(version),
      syncedAt: Value(syncedAt),
    );
  }

  factory ClientSync.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ClientSync(
      userId: serializer.fromJson<int>(json['userId']),
      version: serializer.fromJson<String?>(json['version']),
      syncedAt: serializer.fromJson<DateTime>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'userId': serializer.toJson<int>(userId),
      'version': serializer.toJson<String?>(version),
      'syncedAt': serializer.toJson<DateTime>(syncedAt),
    };
  }

  ClientSync copyWith({
    int? userId,
    Value<String?> version = const Value.absent(),
    DateTime? syncedAt,
  }) => ClientSync(
    userId: userId ?? this.userId,
    version: version.present ? version.value : this.version,
    syncedAt: syncedAt ?? this.syncedAt,
  );
  ClientSync copyWithCompanion(ClientSyncsCompanion data) {
    return ClientSync(
      userId: data.userId.present ? data.userId.value : this.userId,
      version: data.version.present ? data.version.value : this.version,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ClientSync(')
          ..write('userId: $userId, ')
          ..write('version: $version, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(userId, version, syncedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ClientSync &&
          other.userId == this.userId &&
          other.version == this.version &&
          other.syncedAt == this.syncedAt);
}

class ClientSyncsCompanion extends UpdateCompanion<ClientSync> {
  final Value<int> userId;
  final Value<String?> version;
  final Value<DateTime> syncedAt;
  const ClientSyncsCompanion({
    this.userId = const Value.absent(),
    this.version = const Value.absent(),
    this.syncedAt = const Value.absent(),
  });
  ClientSyncsCompanion.insert({
    this.userId = const Value.absent(),
    this.version = const Value.absent(),
    required DateTime syncedAt,
  }) : syncedAt = Value(syncedAt);
  static Insertable<ClientSync> custom({
    Expression<int>? userId,
    Expression<String>? version,
    Expression<DateTime>? syncedAt,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (version != null) 'version': version,
      if (syncedAt != null) 'synced_at': syncedAt,
    });
  }

  ClientSyncsCompanion copyWith({
    Value<int>? userId,
    Value<String?>? version,
    Value<DateTime>? syncedAt,
  }) {
    return ClientSyncsCompanion(
      userId: userId ?? this.userId,
      version: version ?? this.version,
      syncedAt: syncedAt ?? this.syncedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<int>(userId.value);
    }
    if (version.present) {
      map['version'] = Variable<String>(version.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ClientSyncsCompanion(')
          ..write('userId: $userId, ')
          ..write('version: $version, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ClientRowsTable clientRows = $ClientRowsTable(this);
  late final $ClientSyncsTable clientSyncs = $ClientSyncsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [clientRows, clientSyncs];
}

typedef $$ClientRowsTableCreateCompanionBuilder =
    ClientRowsCompanion Function({
      required int userId,
      required int clientId,
      required int position,
      required String searchText,
      required String payload,
      Value<int> rowid,
    });
typedef $$ClientRowsTableUpdateCompanionBuilder =
    ClientRowsCompanion Function({
      Value<int> userId,
      Value<int> clientId,
      Value<int> position,
      Value<String> searchText,
      Value<String> payload,
      Value<int> rowid,
    });

class $$ClientRowsTableFilterComposer
    extends Composer<_$AppDatabase, $ClientRowsTable> {
  $$ClientRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get clientId => $composableBuilder(
    column: $table.clientId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ClientRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $ClientRowsTable> {
  $$ClientRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get clientId => $composableBuilder(
    column: $table.clientId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ClientRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ClientRowsTable> {
  $$ClientRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<int> get clientId =>
      $composableBuilder(column: $table.clientId, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);
}

class $$ClientRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ClientRowsTable,
          ClientRow,
          $$ClientRowsTableFilterComposer,
          $$ClientRowsTableOrderingComposer,
          $$ClientRowsTableAnnotationComposer,
          $$ClientRowsTableCreateCompanionBuilder,
          $$ClientRowsTableUpdateCompanionBuilder,
          (
            ClientRow,
            BaseReferences<_$AppDatabase, $ClientRowsTable, ClientRow>,
          ),
          ClientRow,
          PrefetchHooks Function()
        > {
  $$ClientRowsTableTableManager(_$AppDatabase db, $ClientRowsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ClientRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ClientRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ClientRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> userId = const Value.absent(),
                Value<int> clientId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> searchText = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ClientRowsCompanion(
                userId: userId,
                clientId: clientId,
                position: position,
                searchText: searchText,
                payload: payload,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int userId,
                required int clientId,
                required int position,
                required String searchText,
                required String payload,
                Value<int> rowid = const Value.absent(),
              }) => ClientRowsCompanion.insert(
                userId: userId,
                clientId: clientId,
                position: position,
                searchText: searchText,
                payload: payload,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ClientRowsTable, ClientRow>(table),
                  BaseReferences<_$AppDatabase, $ClientRowsTable, ClientRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ClientRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ClientRowsTable,
      ClientRow,
      $$ClientRowsTableFilterComposer,
      $$ClientRowsTableOrderingComposer,
      $$ClientRowsTableAnnotationComposer,
      $$ClientRowsTableCreateCompanionBuilder,
      $$ClientRowsTableUpdateCompanionBuilder,
      (ClientRow, BaseReferences<_$AppDatabase, $ClientRowsTable, ClientRow>),
      ClientRow,
      PrefetchHooks Function()
    >;
typedef $$ClientSyncsTableCreateCompanionBuilder =
    ClientSyncsCompanion Function({
      Value<int> userId,
      Value<String?> version,
      required DateTime syncedAt,
    });
typedef $$ClientSyncsTableUpdateCompanionBuilder =
    ClientSyncsCompanion Function({
      Value<int> userId,
      Value<String?> version,
      Value<DateTime> syncedAt,
    });

class $$ClientSyncsTableFilterComposer
    extends Composer<_$AppDatabase, $ClientSyncsTable> {
  $$ClientSyncsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ClientSyncsTableOrderingComposer
    extends Composer<_$AppDatabase, $ClientSyncsTable> {
  $$ClientSyncsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ClientSyncsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ClientSyncsTable> {
  $$ClientSyncsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);
}

class $$ClientSyncsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ClientSyncsTable,
          ClientSync,
          $$ClientSyncsTableFilterComposer,
          $$ClientSyncsTableOrderingComposer,
          $$ClientSyncsTableAnnotationComposer,
          $$ClientSyncsTableCreateCompanionBuilder,
          $$ClientSyncsTableUpdateCompanionBuilder,
          (
            ClientSync,
            BaseReferences<_$AppDatabase, $ClientSyncsTable, ClientSync>,
          ),
          ClientSync,
          PrefetchHooks Function()
        > {
  $$ClientSyncsTableTableManager(_$AppDatabase db, $ClientSyncsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ClientSyncsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ClientSyncsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ClientSyncsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> userId = const Value.absent(),
                Value<String?> version = const Value.absent(),
                Value<DateTime> syncedAt = const Value.absent(),
              }) => ClientSyncsCompanion(
                userId: userId,
                version: version,
                syncedAt: syncedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> userId = const Value.absent(),
                Value<String?> version = const Value.absent(),
                required DateTime syncedAt,
              }) => ClientSyncsCompanion.insert(
                userId: userId,
                version: version,
                syncedAt: syncedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ClientSyncsTable, ClientSync>(table),
                  BaseReferences<_$AppDatabase, $ClientSyncsTable, ClientSync>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ClientSyncsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ClientSyncsTable,
      ClientSync,
      $$ClientSyncsTableFilterComposer,
      $$ClientSyncsTableOrderingComposer,
      $$ClientSyncsTableAnnotationComposer,
      $$ClientSyncsTableCreateCompanionBuilder,
      $$ClientSyncsTableUpdateCompanionBuilder,
      (
        ClientSync,
        BaseReferences<_$AppDatabase, $ClientSyncsTable, ClientSync>,
      ),
      ClientSync,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ClientRowsTableTableManager get clientRows =>
      $$ClientRowsTableTableManager(_db, _db.clientRows);
  $$ClientSyncsTableTableManager get clientSyncs =>
      $$ClientSyncsTableTableManager(_db, _db.clientSyncs);
}
