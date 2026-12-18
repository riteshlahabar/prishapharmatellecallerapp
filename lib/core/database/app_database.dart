import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// One client of one signed-in rep, as the server last sent it.
class ClientRows extends Table {
  IntColumn get userId => integer()();
  IntColumn get clientId => integer()();

  /// Where the row sits in the server's newest-first list. The API row has
  /// no created date, so the order it arrived in is the only record of it.
  IntColumn get position => integer()();

  /// The fields the server searches, lower-cased and one per line.
  TextColumn get searchText => text()();

  /// The whole API row as JSON, so a field the server adds later is already
  /// on the phone and needs no new column here.
  TextColumn get payload => text()();

  @override
  Set<Column> get primaryKey => {userId, clientId};
}

/// Says that a rep's list was stored in full, and which version it was. No
/// row means there is no copy yet — which is not the same as an empty list.
class ClientSyncs extends Table {
  IntColumn get userId => integer()();

  /// Null when the server has no sync-state endpoint to ask.
  TextColumn get version => text().nullable()();
  DateTimeColumn get syncedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {userId};
}

/// The phone's own copy of server data.
///
/// After changing a table, run `dart run build_runner build` and commit the
/// generated file. Everything in here can be fetched again, so a schema
/// change may simply drop the tables and let the next sync fill them.
@DriftDatabase(tables: [ClientRows, ClientSyncs])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  AppDatabase.onDevice() : super(driftDatabase(name: 'prisha_clients'));

  @override
  int get schemaVersion => 1;
}
