import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:telecaller_app/core/api/api_envelope.dart';
import 'package:telecaller_app/core/app_theme.dart';
import 'package:telecaller_app/core/dialer.dart';
import 'package:telecaller_app/core/state/paged_list.dart';
import 'package:telecaller_app/core/state/providers.dart';
import 'package:telecaller_app/features/calls/domain/call_log.dart';
import 'package:telecaller_app/features/calls/state/calls_controller.dart';
import 'package:telecaller_app/features/calls/ui/call_details_screen.dart';
import 'package:telecaller_app/features/calls/ui/follow_ups_screen.dart';
import 'package:telecaller_app/features/persons/domain/person.dart';
import 'package:telecaller_app/features/persons/state/persons_controller.dart';
import 'package:telecaller_app/features/persons/ui/home_screen.dart';
import 'package:telecaller_app/features/persons/ui/my_clients_screen.dart';

class _Dialer extends Dialer {
  _Dialer(this.dialled);

  final List<String?> dialled;

  @override
  Future<bool> call(String? number) async {
    dialled.add(number);

    return true;
  }
}

PagedList<T> _onePage<T>(T row, Object Function(T) keyOf) => PagedList.of([
  Paginated<T>(items: [row], page: 1, lastPage: 1, total: 1, hasMore: false),
], keyOf);

class _Queue extends Queue {
  _Queue(this.row);

  final Person row;

  @override
  Future<PagedList<Person>> build() async => _onePage(row, keyOf);
}

class _MyClients extends MyClients {
  _MyClients(this.row);

  final Person row;

  @override
  Future<PagedList<Person>> build() async => _onePage(row, keyOf);
}

class _FollowUps extends FollowUps {
  _FollowUps(this.row);

  final CallLog row;

  @override
  Future<PagedList<CallLog>> build() async => _onePage(row, keyOf);
}

/// Call, on each of the four screens that has it: several numbers ask which,
/// one dials at once, none leaves the button dead.
void main() {
  Person person(List<String> numbers) => Person.fromJson({
    'id': 7,
    'name': 'Dr Asha Rao',
    'type_label': 'Doctor',
    'mobile': numbers.firstOrNull,
    'other_mobiles': numbers.skip(1).toList(),
  });

  CallLog call(List<String> numbers) => CallLog.fromJson({
    'id': 3,
    'status_label': 'Call back',
    'person': {
      'id': 7,
      'name': 'Dr Asha Rao',
      'mobile': numbers.firstOrNull,
      'other_mobiles': numbers.skip(1).toList(),
    },
  });

  final screens = <String, (Widget Function(List<String>), String)>{
    'Home': ((_) => const HomeScreen(), 'Call'),
    'My clients': ((_) => const MyClientsScreen(), 'Call'),
    'Follow-ups': ((_) => const FollowUpsScreen(), 'Call'),
    'Call details': (
      (numbers) => CallDetailsScreen(call: call(numbers)),
      'Call again',
    ),
  };

  for (final MapEntry(key: name, value: (screen, label)) in screens.entries) {
    group(name, () {
      late List<String?> dialled;

      Future<void> pump(WidgetTester tester, List<String> numbers) async {
        dialled = [];
        // Tall, so the buttons at the foot of Call details are built.
        tester.view.physicalSize = const Size(1080, 4800);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              dialerProvider.overrideWithValue(_Dialer(dialled)),
              queueProvider.overrideWith(() => _Queue(person(numbers))),
              myClientsProvider.overrideWith(() => _MyClients(person(numbers))),
              followUpsProvider.overrideWith(() => _FollowUps(call(numbers))),
            ],
            child: MaterialApp(theme: AppTheme.light, home: screen(numbers)),
          ),
        );
        await tester.pumpAndSettle();
      }

      testWidgets('several numbers: pick one, and that one is dialled', (
        tester,
      ) async {
        await pump(tester, [for (var i = 1; i <= 5; i++) '900000000$i']);
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();

        expect(find.text('Call Dr Asha Rao'), findsOneWidget);
        final tiles = tester.widgetList<ListTile>(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(ListTile),
          ),
        );
        expect(
          [for (final tile in tiles) (tile.title! as Text).data],
          [for (var i = 1; i <= 5; i++) '900000000$i'],
        );
        expect((tiles.first.subtitle! as Text).data, 'Main number');
        expect(dialled, isEmpty);

        await tester.tap(find.widgetWithText(ListTile, '9000000003'));
        await tester.pumpAndSettle();

        expect(dialled, ['9000000003']);
      });

      testWidgets('one number: dialled straight away', (tester) async {
        await pump(tester, ['9000000001']);
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();

        expect(find.byType(BottomSheet), findsNothing);
        expect(dialled, ['9000000001']);
      });

      testWidgets('no number: the button says so and does nothing', (
        tester,
      ) async {
        await pump(tester, []);
        expect(find.text(label), findsNothing);

        await tester.tap(find.text('No number'), warnIfMissed: false);
        await tester.pumpAndSettle();

        expect(dialled, isEmpty);
      });
    });
  }

  test('a call from a server without the new key has its one number', () {
    final call = CallLog.fromJson(const {
      'id': 1,
      'person': {'id': 7, 'mobile': '9000000001'},
    });

    expect(call.personNumbers, ['9000000001']);
  });
}
