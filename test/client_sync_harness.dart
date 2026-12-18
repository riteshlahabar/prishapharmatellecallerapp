import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:telecaller_app/core/api/token_store.dart';
import 'package:telecaller_app/core/database/app_database.dart';
import 'package:telecaller_app/core/state/providers.dart';

/// A CRM with one client list, answering as the real API does.
class FakeCrm implements HttpClientAdapter {
  List<Map<String, dynamic>> clients = [];

  /// Null answers as the server does before sync-state is deployed.
  String? version = 'v1';

  /// 405 is what `PATCH persons/{id}` makes an older server say.
  int missingStatus = 405;
  bool offline = false;
  bool sessionRevoked = false;

  /// Runs before a page is answered, to change or break things mid-read.
  void Function(int page)? onPage;

  /// Holds page answers back until completed.
  Future<void>? gate;

  /// Every list request as `page/per_page`, and how many version checks.
  final pulls = <String>[];
  final queries = <Map<String, dynamic>>[];
  int checks = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (offline) throw _unreachable(options);
    if (sessionRevoked) return _failure(401, 'unauthenticated');

    if (options.path.endsWith('/auth/logout')) return _json({'success': true});

    if (options.path.endsWith('/persons/sync-state')) {
      checks++;
      if (version == null) return _failure(missingStatus, 'missing');

      return _json({
        'success': true,
        'data': {'version': version},
      });
    }

    final page = options.queryParameters['page'] as int;
    final size = options.queryParameters['per_page'] as int;
    pulls.add('$page/$size');
    queries.add(options.queryParameters);
    onPage?.call(page);
    if (offline) throw _unreachable(options);
    await gate;

    return _json({
      'success': true,
      'data': clients.skip((page - 1) * size).take(size).toList(),
      'meta': {
        'current_page': page,
        'last_page': clients.isEmpty ? 1 : (clients.length / size).ceil(),
        'total': clients.length,
        'has_more': page * size < clients.length,
      },
    });
  }

  static DioException _unreachable(RequestOptions options) => DioException(
    requestOptions: options,
    type: DioExceptionType.connectionError,
  );

  static ResponseBody _failure(int status, String reason) => _json({
    'success': false,
    'message': 'No.',
    'errors': {'reason': reason},
  }, status);

  static ResponseBody _json(Object body, [int status = 200]) =>
      ResponseBody.fromString(
        jsonEncode(body),
        status,
        headers: {
          'content-type': ['application/json'],
        },
      );

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> client(int id, {String? name, Map<String, dynamic>? and}) =>
    {
      'id': id,
      'name': name ?? 'Client $id',
      'type': 'doctor',
      'type_label': 'Doctor',
      ...?and,
    };

List<Map<String, dynamic>> clients(int count) => [
  // Newest first, as the server lists them.
  for (var id = count; id >= 1; id--) client(id),
];

AppDatabase memoryDatabase() => AppDatabase(
  DatabaseConnection(
    NativeDatabase.memory(),
    closeStreamsSynchronously: true,
  ),
);

/// The app's own providers, signed in as [userId], over [crm] and [database].
Future<ProviderContainer> signedIn(
  FakeCrm crm,
  AppDatabase database, {
  int userId = 4,
}) async {
  SharedPreferences.setMockInitialValues({
    'auth_token': 'token-$userId',
    'auth_user': jsonEncode({'id': userId, 'name': 'Rep $userId'}),
  });
  final tokens = await TokenStore.open();

  return ProviderContainer(
    overrides: [
      tokenStoreProvider.overrideWithValue(tokens),
      appDatabaseProvider.overrideWithValue(database),
      dioProvider.overrideWithValue(Dio()..httpClientAdapter = crm),
    ],
  );
}
