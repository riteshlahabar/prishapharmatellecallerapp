import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:telecaller_app/core/database/app_database.dart';
import 'package:telecaller_app/features/persons/state/client_sync_controller.dart';
import 'package:telecaller_app/features/persons/state/persons_controller.dart';
import 'package:telecaller_app/features/persons/ui/my_clients_screen.dart';

import 'client_sync_harness.dart';

/// A background sync must not disturb someone reading the list.
void main() {
  final crm = FakeCrm()..clients = clients(200);
  late AppDatabase database;
  late ProviderContainer container;

  // Outside the widget test's fake clock, which a database cannot run on.
  setUp(() async {
    database = memoryDatabase();
    container = await signedIn(crm, database);
  });
  tearDown(() => database.close());

  testWidgets('new rows arrive in place, at the same scroll offset', (
    tester,
  ) async {
    // The database answers in real time, the widgets in test time: step both.
    Future<void> settle() async {
      for (var i = 0; i < 30; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 2)),
        );
        await tester.pump(const Duration(milliseconds: 1));
      }
    }

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: MyClientsScreen()),
      ),
    );
    await settle();
    expect(find.text('Client 200'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pump();
    double offset() =>
        tester.state<ScrollableState>(find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )).position.pixels;
    final before = offset();
    expect(before, greaterThan(1000));

    crm
      ..version = 'v2'
      ..clients = [for (final row in clients(200)) {...row, 'name': 'Renamed'}];
    var spinners = 0;
    container.listen(myClientsProvider, (_, next) {
      if (next.isLoading) spinners++;
    });
    container.read(clientSyncerProvider)!.request().ignore();
    await settle();

    expect(find.text('Renamed'), findsWidgets);
    expect(offset(), before);
    expect(spinners, 0);

    await tester.pumpWidget(const SizedBox());
    container.dispose();
  });
}
