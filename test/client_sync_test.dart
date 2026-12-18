import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:telecaller_app/core/database/app_database.dart';
import 'package:telecaller_app/core/state/providers.dart';
import 'package:telecaller_app/features/auth/state/auth_controller.dart';
import 'package:telecaller_app/features/persons/data/client_feed.dart';
import 'package:telecaller_app/features/persons/data/client_store.dart';
import 'package:telecaller_app/features/persons/data/client_syncer.dart';
import 'package:telecaller_app/features/persons/state/client_sync_controller.dart';

import 'client_sync_harness.dart';

/// The sync between the CRM's client list and the copy on the phone.
void main() {
  late FakeCrm crm;
  late AppDatabase database;
  late ClientStore store;
  late ProviderContainer container;

  setUp(() async {
    crm = FakeCrm()..clients = clients(250);
    database = memoryDatabase();
    store = ClientStore(database);
    container = await signedIn(crm, database);
  });

  tearDown(() async {
    container.dispose();
    await database.close();
  });

  ClientSyncer syncer() => container.read(clientSyncerProvider)!;

  Future<List<int>?> stored([int userId = 4]) async => [
    ...?(await store.read(userId, ''))?.map((person) => person.id),
  ];

  test('the first sync stores every page, in the server order', () async {
    await syncer().request();

    expect(crm.pulls, ['1/100', '2/100', '3/100']);
    expect(crm.queries.first['mine'], 1);
    expect(await stored(), [for (var id = 250; id >= 1; id--) id]);
    expect((await store.syncOf(4))!.version, 'v1');
  });

  test('the same version fetches nothing', () async {
    await syncer().request();
    crm.pulls.clear();

    await syncer().request();
    await syncer().request(scheduled: true);

    expect(crm.pulls, isEmpty);
    expect(crm.checks, greaterThan(2));
  });

  test('a new version replaces the copy; a removed client is gone', () async {
    await syncer().request();

    crm
      ..version = 'v2'
      ..clients = [client(251, name: 'Dr New'), ...clients(249)];
    await syncer().request();

    final people = (await store.read(4, ''))!;
    expect(people.first.name, 'Dr New');
    expect(people.map((person) => person.id), isNot(contains(250)));
    expect(people, hasLength(250));
  });

  test('an empty list is stored as a list, not as "no copy"', () async {
    crm.clients = [];
    expect(await store.read(4, ''), isNull);

    await syncer().request();

    expect(await store.read(4, ''), isEmpty);
  });

  test('a read that fails midway leaves the old copy untouched', () async {
    await syncer().request();

    crm
      ..version = 'v2'
      ..clients = clients(220)
      ..onPage = (page) => crm.offline = page == 2;

    await expectLater(syncer().request(), throwsA(anything));
    expect(await stored(), hasLength(250));
    expect((await store.syncOf(4))!.version, 'v1');
  });

  test('a total that moves between pages is read again', () async {
    crm.onPage = (page) {
      if (page == 2 && crm.clients.length == 250) crm.clients = clients(249);
    };
    await syncer().request();

    expect(await stored(), [for (var id = 249; id >= 1; id--) id]);
  });

  test('a version that moves during the read is read again', () async {
    crm.onPage = (page) {
      if (page == 3 && crm.version == 'v1') {
        // Same total: a client edited on a page already read.
        crm
          ..version = 'v2'
          ..clients = [client(250, name: 'Renamed'), ...clients(249)];
      }
    };
    await syncer().request();

    expect((await store.read(4, ''))!.first.name, 'Renamed');
    expect((await store.syncOf(4))!.version, 'v2');
  });

  test('a list that never settles is not stored', () async {
    var counter = 0;
    crm.onPage = (_) => crm.version = 'v${counter++}';

    await expectLater(syncer().request(), throwsA(anything));
    expect(await store.read(4, ''), isNull);
  });

  test('clients sharing a creation time are never lost between pages', () async {
    // Ties let the server order the same rows differently per page size.
    final rows = clients(250);
    crm.onPage = (page) {
      final swapped = page == 2 && crm.pulls.last.endsWith('/100');
      crm.clients = [...rows];
      if (swapped) {
        crm.clients[99] = rows[100];
        crm.clients[100] = rows[99];
      }
    };
    await syncer().request();

    expect((await stored())!.toSet(), hasLength(250));
    // The first read listed one client twice and missed another.
    expect(crm.pulls, ['1/100', '2/100', '3/100', '1/90', '2/90', '3/90']);
  });

  group('a server without sync-state', () {
    for (final status in [404, 405]) {
      test('answering $status is read in full', () async {
        crm
          ..version = null
          ..missingStatus = status;
        await syncer().request();

        expect(await stored(), hasLength(250));
        expect((await store.syncOf(4))!.version, isNull);

        // Asked for by the rep or the app opening: read again.
        crm.pulls.clear();
        await syncer().request();
        expect(crm.pulls, hasLength(3));
      });
    }

    test('is read at most every five minutes by the timer', () async {
      crm.version = null;
      var now = DateTime(2026, 12, 18, 10);
      final timed = ClientSyncer(
        userId: 4,
        feed: ClientFeed(container.read(apiClientProvider)),
        store: store,
        isSignedIn: () => true,
        now: () => now,
      );
      await timed.request();
      crm.pulls.clear();

      now = now.add(const Duration(minutes: 4, seconds: 30));
      await timed.request(scheduled: true);
      expect(crm.pulls, isEmpty);

      now = now.add(const Duration(seconds: 30));
      await timed.request(scheduled: true);
      expect(crm.pulls, hasLength(3));
    });
  });

  test('syncs never overlap; requests meanwhile cause one more', () async {
    final gate = Completer<void>();
    crm.gate = gate.future;

    final first = syncer().request();
    while (crm.pulls.isEmpty) {
      await Future<void>.delayed(Duration.zero);
    }
    final others = [for (var i = 0; i < 5; i++) syncer().request()];
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(crm.pulls, ['1/100'], reason: 'one read is waiting, none beside it');

    gate.complete();
    await Future.wait([first, ...others]);

    // Before and after the first read, then the one queued check.
    expect(crm.checks, 3);
    expect(crm.pulls, hasLength(3));
  });

  group('accounts', () {
    test('one rep never reads another rep’s copy', () async {
      await store.replace(
        9,
        [client(900, name: 'Not yours')],
        version: 'x',
        syncedAt: DateTime(2026),
      );
      await syncer().request();

      expect(await stored(), isNot(contains(900)));
      expect(await stored(9), [900]);
      expect(await store.read(4, 'not yours'), isEmpty);
    });

    test('signing out removes every copy', () async {
      await syncer().request();
      await container.read(authControllerProvider.notifier).signOut();

      expect(await store.read(4, ''), isNull);
      expect(container.read(clientSyncerProvider), isNull);
    });

    test('a rejected session removes the copy and returns to login', () async {
      await syncer().request();
      crm.sessionRevoked = true;

      await expectLater(syncer().request(), throwsA(anything));
      await pumpEventQueue();

      expect(await store.read(4, ''), isNull);
      expect(container.read(isSignedInProvider), isFalse);
      expect(container.read(sessionEndedProvider), isNotNull);
    });

    test('a read that ends after sign-out stores nothing', () async {
      final gate = Completer<void>();
      crm.gate = gate.future;
      final running = syncer().request();
      while (crm.pulls.isEmpty) {
        await Future<void>.delayed(Duration.zero);
      }

      await container.read(authControllerProvider.notifier).signOut();
      gate.complete();
      await running;

      expect(await store.read(4, ''), isNull);
    });
  });
}
