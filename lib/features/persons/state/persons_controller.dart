import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_envelope.dart';
import '../../../core/state/paged_list.dart';
import '../../../core/state/providers.dart';
import '../domain/assignee.dart';
import '../domain/client_type.dart';
import '../domain/person.dart';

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

/// The call queue, re-fetched from page one whenever the search changes and
/// grown a page at a time as the telecaller scrolls.
///
/// Logging a call changes a row's `last_call`, so the calls controller
/// [PagedNotifier.reload]s this list rather than trying to patch a row in
/// place.
class Queue extends PagedNotifier<Person> {
  @override
  Future<PagedList<Person>> build() {
    ref.watch(queueSearchProvider);
    ref.watch(personsRepositoryProvider);

    return loadFirst();
  }

  @override
  Future<Paginated<Person>> fetchPage(int page) => ref
      .read(personsRepositoryProvider)
      .queue(page: page, search: ref.read(queueSearchProvider));

  @override
  Object keyOf(Person item) => item.id;
}

final queueProvider = AsyncNotifierProvider<Queue, PagedList<Person>>(
  Queue.new,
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

/// My Clients: the clients this telecaller is the assigned one of,
/// re-fetched whenever the search changes and paged in as they scroll.
///
/// A different question from [queueProvider] — see `PersonsRepository.mine`.
class MyClients extends PagedNotifier<Person> {
  @override
  Future<PagedList<Person>> build() {
    ref.watch(myClientsSearchProvider);
    ref.watch(personsRepositoryProvider);

    return loadFirst();
  }

  @override
  Future<Paginated<Person>> fetchPage(int page) => ref
      .read(personsRepositoryProvider)
      .mine(page: page, search: ref.read(myClientsSearchProvider));

  @override
  Object keyOf(Person item) => item.id;
}

final myClientsProvider = AsyncNotifierProvider<MyClients, PagedList<Person>>(
  MyClients.new,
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

/// Everything a new client makes stale, in one place so neither the form nor
/// a future caller has to remember the list: My Clients gains a row, and the
/// queue does too when the client lands in a region this telecaller covers.
void invalidateClientLists(WidgetRef ref) {
  ref.invalidate(myClientsProvider);
  ref.invalidate(queueProvider);
}
