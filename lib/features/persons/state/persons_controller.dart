import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/state/paged_list.dart';
import '../../../core/state/providers.dart';
import '../domain/assignee.dart';
import '../domain/client_type.dart';
import '../domain/person.dart';
import 'client_sync_controller.dart';
import 'local_client_list.dart';

/// What the telecaller is searching the queue for. Empty means the whole
/// region-scoped list.
class QueueSearch extends Notifier<String> {
  @override
  String build() => '';

  void set(String value) => state = value;
}

final queueSearchProvider = NotifierProvider<QueueSearch, String>(
  QueueSearch.new,
);

/// The call queue: the telecaller's clients on this phone, narrowed by the
/// queue's own search box.
///
/// The same stored copy as [myClientsProvider]. The server answers the same
/// rows with and without `?mine=1` (PersonController::index), so one copy
/// serves both screens. Logging a call changes a row's `last_call`, which
/// reaches this list through the sync the calls controller asks for.
class Queue extends LocalClientList {
  @override
  String get search => ref.read(queueSearchProvider);

  @override
  Future<PagedList<Person>> build() {
    ref.listen(queueSearchProvider, (_, _) => searchChanged());

    return openList();
  }
}

final queueProvider = AsyncNotifierProvider<Queue, PagedList<Person>>(
  Queue.new,
  // The background check already tries again, so a failure is shown at once.
  retry: (_, _) => null,
);

/// What the telecaller is searching My Clients for. Its own notifier, not
/// the queue's: the two screens are separate lists and a search typed into
/// one must not reload the other.
class MyClientsSearch extends Notifier<String> {
  @override
  String build() => '';

  void set(String value) => state = value;
}

final myClientsSearchProvider = NotifierProvider<MyClientsSearch, String>(
  MyClientsSearch.new,
);

/// My Clients: the clients this telecaller is the assigned one of, all of
/// them, from the copy on this phone.
class MyClients extends LocalClientList {
  @override
  String get search => ref.read(myClientsSearchProvider);

  @override
  Future<PagedList<Person>> build() {
    ref.listen(myClientsSearchProvider, (_, _) => searchChanged());

    return openList();
  }
}

final myClientsProvider = AsyncNotifierProvider<MyClients, PagedList<Person>>(
  MyClients.new,
  retry: (_, _) => null,
);

/// The kinds of client the Add Client form may offer. Loaded from the
/// panel's master rather than hard-coded, and cached for the session: the
/// table is tiny and changes about never.
final clientTypesProvider = FutureProvider<List<ClientType>>(
  (ref) => ref.watch(personsRepositoryProvider).clientTypes(),
);

/// Every active MR, for the Add Client dropdown.
final assignableMrsProvider = FutureProvider<List<Assignee>>(
  (ref) => ref.watch(personsRepositoryProvider).assignableMrs(),
);

/// Fetches what a saved client changed. Both lists read the one stored copy
/// and follow it, so a single sync refreshes them.
///
/// The running app always has a syncer by the time a form can be saved; a
/// form shown on its own has no list to refresh.
void invalidateClientLists(WidgetRef ref) {
  if (!ref.read(clientSyncerProvider.exists)) return;

  ref.read(clientSyncerProvider)?.request().ignore();
}
