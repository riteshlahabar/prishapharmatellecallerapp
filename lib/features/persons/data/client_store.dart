import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/person.dart';

/// The client list kept on the phone, one complete copy per signed-in rep.
///
/// Every read names the rep, so an account can never be shown another's
/// clients even if both have signed in on this phone.
class ClientStore {
  const ClientStore(this._db);

  final AppDatabase _db;

  /// The rep's clients matching [search], newest first, again after every
  /// change. Null means no copy has been stored yet.
  Stream<List<Person>?> watch(int userId, String search) =>
      _matching(userId, search).watch().map(_persons);

  Future<List<Person>?> read(int userId, String search) async =>
      _persons(await _matching(userId, search).get());

  /// Which version the rep's copy is and when it was stored, or null.
  Future<ClientSync?> syncOf(int userId) => (_db.select(
    _db.clientSyncs,
  )..where((sync) => sync.userId.equals(userId))).getSingleOrNull();

  /// Swaps the rep's whole copy for [rows], in the order given. One
  /// transaction: a reader sees the old list or the new one, never a mix.
  Future<void> replace(
    int userId,
    List<Map<String, dynamic>> rows, {
    required String? version,
    required DateTime syncedAt,
  }) => _db.transaction(() async {
    await (_db.delete(
      _db.clientRows,
    )..where((row) => row.userId.equals(userId))).go();

    await _db.batch(
      (batch) => batch.insertAll(_db.clientRows, [
        for (final (position, row) in rows.indexed)
          ClientRowsCompanion.insert(
            userId: userId,
            clientId: (row['id'] as num).toInt(),
            position: position,
            searchText: searchTextOf(row),
            payload: jsonEncode(row),
          ),
      ]),
    );

    await _db
        .into(_db.clientSyncs)
        .insertOnConflictUpdate(
          ClientSyncsCompanion.insert(
            userId: Value(userId),
            version: Value(version),
            syncedAt: syncedAt,
          ),
        );
  });

  /// Removes every copy on the phone, whoever it belongs to.
  Future<void> wipe() => _db.transaction(() async {
    await _db.delete(_db.clientRows).go();
    await _db.delete(_db.clientSyncs).go();
  });

  /// The same fields as the server's own search
  /// (EloquentPersonRepository::applyFilters): not the first address line or
  /// the landmark, which are prose and match too much.
  static String searchTextOf(Map<String, dynamic> row) => [
    row['name'],
    row['mobile'],
    ...(row['other_mobiles'] as List? ?? const []),
    row['email'],
    row['area'],
    row['city'],
    row['state'],
    row['pincode'],
  ].nonNulls.join('\n').toLowerCase();

  /// The sync row joined to its clients, so "never stored" (no rows at all)
  /// and "nothing matches" (one row without a client) come from one query.
  JoinedSelectStatement<HasResultSet, dynamic> _matching(
    int userId,
    String search,
  ) {
    final sync = _db.clientSyncs;
    final client = _db.clientRows;
    final text = search.trim().toLowerCase();

    // instr() rather than LIKE: what was typed is bound and matched as it
    // stands, so a % or an _ is only ever itself.
    final matches = text.isEmpty
        ? const Constant(true)
        : FunctionCallExpression<int>('instr', [
            client.searchText,
            Variable.withString(text),
          ]).isBiggerThanValue(0);

    return _db.select(sync).join([
        leftOuterJoin(client, client.userId.equalsExp(sync.userId) & matches),
      ])
      ..where(sync.userId.equals(userId))
      ..orderBy([OrderingTerm.asc(client.position)]);
  }

  List<Person>? _persons(List<TypedResult> rows) => rows.isEmpty
      ? null
      : [
          for (final row in rows)
            if (row.readTableOrNull(_db.clientRows) case final client?)
              Person.fromJson(
                jsonDecode(client.payload) as Map<String, dynamic>,
              ),
        ];
}
