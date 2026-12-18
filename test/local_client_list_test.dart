import 'package:flutter/widgets.dart' show AppLifecycleState, SizedBox;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:telecaller_app/core/database/app_database.dart';
import 'package:telecaller_app/core/state/paged_list.dart';
import 'package:telecaller_app/features/persons/data/client_store.dart';
import 'package:telecaller_app/features/persons/domain/person.dart';
import 'package:telecaller_app/features/persons/state/client_sync_controller.dart';
import 'package:telecaller_app/features/persons/state/persons_controller.dart';

import 'client_sync_harness.dart';

/// The client screens' providers, reading the copy on the phone.
void main() {
  late FakeCrm crm;
  late AppDatabase database;
  late ClientStore store;
  late ProviderContainer container;

  setUp(() async {
    crm = FakeCrm();
    database = memoryDatabase();
    store = ClientStore(database);
    container = await signedIn(crm, database);
  });

  tearDown(() async {
    container.dispose();
    await database.close();
  });

  Future<void> keep(List<Map<String, dynamic>> rows, {String? version = 'v1'}) =>
      store.replace(4, rows, version: version, syncedAt: DateTime.now());

  /// Every state the list goes through, the first one included.
  List<AsyncValue<PagedList<Person>>> watchList() {
    final states = <AsyncValue<PagedList<Person>>>[];
    container.listen(
      myClientsProvider,
      (_, next) => states.add(next),
      fireImmediately: true,
    );

    return states;
  }

  Future<List<String>> found(String search) async =>
      (await store.read(4, search))!.map((person) => person.name).toList();

  Future<void> settle() async {
    for (var i = 0; i < 20; i++) {
      await pumpEventQueue();
    }
  }

  test('with no copy it waits for the server and shows every client', () async {
    crm.clients = clients(468);
    watchList();

    final list = await container.read(myClientsProvider.future);

    expect(list.items, hasLength(468));
    expect(list.total, 468);
    expect(list.hasMore, isFalse);
  });

  test('it opens from the copy with no connection', () async {
    await keep(clients(123));
    crm.offline = true;
    watchList();

    expect(
      (await container.read(myClientsProvider.future)).items,
      hasLength(123),
    );
    expect(
      (await container.read(queueProvider.future)).items,
      hasLength(123),
    );
  });

  test('with neither a copy nor a connection it fails, then recovers', () async {
    crm
      ..clients = clients(3)
      ..offline = true;
    watchList();
    await settle();
    expect(container.read(myClientsProvider).hasError, isTrue);

    crm.offline = false;
    await container.read(clientSyncerProvider)!.request();
    await settle();
    expect(container.read(myClientsProvider).requireValue.items, hasLength(3));
  });

  test('a change on the server appears without a loading state', () async {
    crm
      ..clients = clients(3)
      ..version = 'v2';
    await keep(clients(2));
    final states = watchList();
    await container.read(myClientsProvider.future);
    states.clear();

    await container.read(clientSyncerProvider)!.request();
    await settle();

    expect(container.read(myClientsProvider).requireValue.items, hasLength(3));
    expect(states.where((state) => state.isLoading), isEmpty);
  });

  test('pull to refresh asks the server and keeps the rows meanwhile', () async {
    crm
      ..clients = clients(3)
      ..version = 'v2';
    await keep(clients(2));
    final states = watchList();
    await container.read(myClientsProvider.future);
    await settle();
    expect(crm.checks, 0);
    states.clear();

    container.invalidate(myClientsProvider);
    await settle();

    expect(crm.checks, greaterThan(0));
    expect(container.read(myClientsProvider).requireValue.items, hasLength(3));
    expect(states.every((state) => state.hasValue), isTrue);
    expect(states.any((state) => state.isReloading), isFalse);
  });

  test('pull to refresh offline keeps the list and shows no error', () async {
    await keep(clients(2));
    final states = watchList();
    await container.read(myClientsProvider.future);
    crm.offline = true;

    container.invalidate(myClientsProvider);
    await settle();

    expect(states.any((state) => state.hasError), isFalse);
    expect(container.read(myClientsProvider).requireValue.items, hasLength(2));
  });

  test('the search box narrows the open list in place', () async {
    await keep([client(2, name: 'Dr Meera'), client(1, name: 'Sunrise')]);
    final states = watchList();
    await container.read(myClientsProvider.future);
    await settle();
    states.clear();

    container.read(myClientsSearchProvider.notifier).set('MEE');
    await settle();

    final list = container.read(myClientsProvider).requireValue;
    expect(list.items.single.name, 'Dr Meera');
    expect(states.any((state) => state.isLoading), isFalse);

    container.read(myClientsSearchProvider.notifier).set('');
    await settle();
    expect(container.read(myClientsProvider).requireValue.items, hasLength(2));
  });

  test('search covers the same fields as the server', () async {
    await keep([
      client(1, name: 'All fields', and: {
        'mobile': '9876543210',
        'other_mobiles': ['9000000001', '9000000002'],
        'email': 'clinic@example.test',
        'area': 'Kothrud',
        'city': 'Pune',
        'state': 'Maharashtra',
        'pincode': '411038',
        'address': '12 Nashik Road',
        'landmark': 'Opposite Nashik Bank',
      }),
      client(2, name: 'Bare row'),
    ]);

    for (final text in [
      'all f', '765432', '9000000002', 'CLINIC@', 'kothrud', ' pune ',
      'maharashtra', '411038',
    ]) {
      expect(await found(text), ['All fields'], reason: text);
    }
    // Not the first address line or the landmark, as on the server.
    expect(await found('nashik'), isEmpty);
    // Nor text that only exists across two fields.
    expect(await found('kothrudpune'), isEmpty);
  });

  test('wildcards and quotes in a search are ordinary characters', () async {
    await keep([
      client(1, name: '50% Off_Medicals'),
      client(2, name: "D'Souza Clinic"),
      client(3, name: 'Plain'),
    ]);

    expect(await found('%'), ['50% Off_Medicals']);
    expect(await found('_'), ['50% Off_Medicals']);
    expect(await found("d'souza"), ["D'Souza Clinic"]);
    expect(await found("' OR 1=1 --"), isEmpty);
  });

  testWidgets('it checks every 30 seconds, and never in the background', (
    tester,
  ) async {
    crm.clients = clients(1);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, _) {
            ref.watch(clientAutoSyncProvider);
            return const SizedBox();
          },
        ),
      ),
    );
    Future<int> checksAfter(Duration time) async {
      final before = crm.checks;
      await tester.pump(time);
      await tester.runAsync(settle);
      await tester.pump();
      return crm.checks - before;
    }

    void become(AppLifecycleState state) =>
        tester.binding.handleAppLifecycleStateChanged(state);

    // Opening reads the list: a check before it and one after.
    expect(await checksAfter(Duration.zero), 2);
    expect(await checksAfter(const Duration(seconds: 29)), 0);
    expect(await checksAfter(const Duration(seconds: 1)), 1);

    become(AppLifecycleState.inactive);
    become(AppLifecycleState.hidden);
    become(AppLifecycleState.paused);
    expect(await checksAfter(const Duration(minutes: 10)), 0);

    become(AppLifecycleState.hidden);
    become(AppLifecycleState.inactive);
    become(AppLifecycleState.resumed);
    expect(await checksAfter(Duration.zero), 1);

    // Unmounts the watcher and its timer before the test ends.
    container.invalidate(clientAutoSyncProvider);
    await tester.pumpWidget(const SizedBox());
    container.dispose();
  });
}
