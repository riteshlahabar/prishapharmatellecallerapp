import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/state/paged_list.dart';
import '../../../core/state/providers.dart';
import '../data/client_syncer.dart';
import '../domain/person.dart';
import 'client_sync_controller.dart';

/// A client list read from the phone: every matching client at once, and
/// again whenever the stored copy changes.
///
/// It keeps the [PagedList] shape the screens already draw, as one complete
/// page. A subclass says what is being searched for and calls [openList]
/// from its `build`.
abstract class LocalClientList extends AsyncNotifier<PagedList<Person>> {
  StreamSubscription<List<Person>?>? _rows;

  /// The text the list is narrowed to right now.
  String get search;

  Object keyOf(Person item) => item.id;

  /// Opens on the stored copy without waiting for the network. Only when
  /// there is none does it wait for the first sync, and only then can a
  /// network failure reach the screen.
  Future<PagedList<Person>> openList() async {
    // Pull to refresh and "Try again" both invalidate the provider.
    final userAsked = state.isRefreshing;
    final syncer = ref.watch(clientSyncerProvider);
    if (syncer == null) return _complete(const []);

    ref.onDispose(() => _rows?.cancel());

    final store = ref.read(clientStoreProvider);

    try {
      final stored = await store.read(syncer.userId, search);

      if (stored != null) {
        if (userAsked) syncer.request().ignore();
        return _complete(stored);
      }

      await syncer.join();
      if (!ref.mounted) return _complete(const []);

      return _complete(await store.read(syncer.userId, search) ?? const []);
    } finally {
      // After a failure too: a later background sync then fills the screen.
      if (ref.mounted) _follow(syncer);
    }
  }

  /// Narrows the open list to the new [search] without a loading state.
  void searchChanged() {
    if (ref.read(clientSyncerProvider) case final syncer?) _follow(syncer);
  }

  /// The screens ask for a next page at the end of the list; there is none.
  Future<void> loadMore() async {}

  void _follow(ClientSyncer syncer) {
    _rows?.cancel();
    _rows = ref
        .read(clientStoreProvider)
        .watch(syncer.userId, search)
        .listen(
          (rows) {
            if (rows != null) state = AsyncData(_complete(rows));
          },
          onError: (Object error, StackTrace stack) =>
              state = AsyncError(error, stack),
        );
  }

  static PagedList<Person> _complete(List<Person> rows) => PagedList<Person>(
    items: rows,
    page: 1,
    total: rows.length,
    hasMore: false,
  );
}
