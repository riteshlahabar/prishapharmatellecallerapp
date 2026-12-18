import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/data/auth_repository.dart';
import '../../features/calls/data/calls_repository.dart';
import '../../features/messages/data/messages_repository.dart';
import '../../features/persons/data/client_store.dart';
import '../../features/persons/data/persons_repository.dart';
import '../../features/products/data/products_repository.dart';
import '../api/api_client.dart';
import '../api/token_store.dart';
import '../database/app_database.dart';
import '../dialer.dart';

/// Filled in `main()` once SharedPreferences has opened, so nothing below
/// has to be async just to read a token.
final tokenStoreProvider = Provider<TokenStore>(
  (ref) => throw UnimplementedError('overridden in main()'),
);

/// Set when the server rejects a token for good — expired, account switched
/// off, role moved. The router watches this and drops to the login screen,
/// and the login screen shows the reason once.
class SessionEnded extends Notifier<String?> {
  @override
  String? build() => null;

  void reason(String message) => state = message;

  void clear() => state = null;
}

final sessionEndedProvider = NotifierProvider<SessionEnded, String?>(
  SessionEnded.new,
);

/// The SQLite file on this phone. Tests override it with one in memory.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase.onDevice();
  ref.onDispose(database.close);

  return database;
});

final clientStoreProvider = Provider<ClientStore>(
  (ref) => ClientStore(ref.watch(appDatabaseProvider)),
);

/// The HTTP stack under [apiClientProvider], apart from it so a test can
/// answer requests while the real client and its sign-out rule stay in play.
final dioProvider = Provider<Dio>((ref) => Dio());

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    tokens: ref.watch(tokenStoreProvider),
    dio: ref.watch(dioProvider),
    onSignOut: (failure) async {
      // A background check can be refused after the rep has already signed
      // out; there is no session left to end, and nothing to explain.
      if (!ref.read(tokenStoreProvider).hasToken) return;

      await ref.read(tokenStoreProvider).clear();
      ref.read(sessionEndedProvider.notifier).reason(failure.message);
      await ref.read(clientStoreProvider).wipe();
    },
  );
});

final dialerProvider = Provider<Dialer>((ref) => const Dialer());

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    ref.watch(apiClientProvider),
    ref.watch(tokenStoreProvider),
  ),
);

final productsRepositoryProvider = Provider<ProductsRepository>(
  (ref) => ProductsRepository(ref.watch(apiClientProvider)),
);

final personsRepositoryProvider = Provider<PersonsRepository>(
  (ref) => PersonsRepository(ref.watch(apiClientProvider)),
);

final callsRepositoryProvider = Provider<CallsRepository>(
  (ref) => CallsRepository(ref.watch(apiClientProvider)),
);

final messagesRepositoryProvider = Provider<MessagesRepository>(
  (ref) => MessagesRepository(ref.watch(apiClientProvider)),
);
