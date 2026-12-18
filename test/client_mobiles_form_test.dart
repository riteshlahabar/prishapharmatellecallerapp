import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:telecaller_app/core/api/api_client.dart';
import 'package:telecaller_app/core/api/token_store.dart';
import 'package:telecaller_app/core/app_theme.dart';
import 'package:telecaller_app/core/state/providers.dart';
import 'package:telecaller_app/features/persons/data/persons_repository.dart';
import 'package:telecaller_app/features/persons/domain/client_type.dart';
import 'package:telecaller_app/features/persons/domain/person.dart';
import 'package:telecaller_app/features/persons/state/persons_controller.dart';
import 'package:telecaller_app/features/persons/ui/client_form_screen.dart';

/// Records the last save and answers it; the body is what is under test.
class _Server implements HttpClientAdapter {
  int status = 200;
  Map<String, dynamic> errors = const {};
  Map<String, dynamic>? body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.method != 'GET') {
      body = (options.data as Map).cast<String, dynamic>();
    }

    return ResponseBody.fromString(
      jsonEncode({
        'success': status < 400,
        'message': status < 400 ? 'Saved.' : 'Please check the form.',
        'data': {'id': 7},
        if (status >= 400) 'errors': {'reason': 'validation', ...errors},
      }),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Up to five numbers on a client: reading them, and the form that edits them.
void main() {
  group('parsing', () {
    test('a server that does not send the key yet means no extras', () {
      final person = Person.fromJson(const {'id': 1, 'mobile': '9000000001'});

      expect(person.otherMobiles, isEmpty);
      expect(person.numbers, ['9000000001']);
    });

    test('the primary leads and the extras keep their order', () {
      final person = Person.fromJson(const {
        'id': 1,
        'mobile': '9000000001',
        'other_mobiles': ['9000000003', '9000000002'],
      });

      expect(person.numbers, ['9000000001', '9000000003', '9000000002']);
    });

    test('null is tolerated in either field', () {
      final person = Person.fromJson(const {
        'id': 1,
        'mobile': null,
        'other_mobiles': null,
      });

      expect(person.numbers, isEmpty);
    });
  });

  group('form', () {
    const client = Person(
      id: 7,
      name: 'Dr Asha Rao',
      type: 'doctor',
      typeLabel: 'Doctor',
      mobile: '9000000001',
      otherMobiles: ['9000000002', '9000000003'],
    );

    late _Server server;

    final add = find.text('Add another number');
    final remove = find.byTooltip('Remove this number');
    Finder box(String label) => find.widgetWithText(TextFormField, label);

    Future<void> tap(WidgetTester tester, Finder target) async {
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    Future<void> save(WidgetTester tester) async {
      await tester.ensureVisible(find.byType(FilledButton));
      await tester.pumpAndSettle();
      // A real request, so real time has to pass for it to come back.
      await tester.runAsync(() async {
        await tester.tap(find.byType(FilledButton));
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pumpAndSettle();
    }

    Future<void> pump(WidgetTester tester, {Person? client}) async {
      server = _Server();
      SharedPreferences.setMockInitialValues({'auth_token': 't'});
      tester.view.physicalSize = const Size(1080, 4800);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final tokens = (await tester.runAsync(TokenStore.open))!;
      final repository = PersonsRepository(
        ApiClient(tokens: tokens, dio: Dio()..httpClientAdapter = server),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            personsRepositoryProvider.overrideWithValue(repository),
            clientTypesProvider.overrideWith(
              (ref) async => const [
                ClientType(
                  slug: 'doctor',
                  label: 'Doctor',
                  hasSpecialization: true,
                ),
              ],
            ),
            assignableMrsProvider.overrideWith((ref) async => const []),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: ClientFormScreen(client: client),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('adds boxes up to five numbers, then hides the button', (
      tester,
    ) async {
      await pump(tester);
      expect(remove, findsNothing);

      for (var i = 0; i < 4; i++) {
        await tap(tester, add);
      }

      expect(box('Mobile 5'), findsOneWidget);
      expect(add, findsNothing);

      await tap(tester, remove.first);

      expect(box('Mobile 5'), findsNothing);
      expect(add, findsOneWidget);
    });

    testWidgets('names the extra number that is malformed or repeated', (
      tester,
    ) async {
      await pump(tester, client: client);
      await tester.enterText(box('Mobile 2'), '12');
      await tester.enterText(box('Mobile 3'), '90000 00001');
      await save(tester);

      expect(find.text('Enter a valid mobile number'), findsOneWidget);
      expect(
        find.text('This number is already entered above'),
        findsOneWidget,
      );
      expect(server.body, isNull);
    });

    testWidgets('untouched extras are left out of the request', (tester) async {
      await pump(tester, client: client);
      expect(box('Mobile 3'), findsOneWidget);
      await save(tester);

      expect(server.body, containsPair('mobile', '9000000001'));
      expect(server.body, isNot(contains('other_mobiles')));
    });

    testWidgets('a removed extra is sent as the list that is left', (
      tester,
    ) async {
      await pump(tester, client: client);
      await tap(tester, remove.first);
      await save(tester);

      expect(server.body?['other_mobiles'], ['9000000003']);
    });

    testWidgets('removing them all sends an empty list', (tester) async {
      await pump(tester, client: client);
      await tap(tester, remove.first);
      await tap(tester, remove.first);
      await save(tester);

      expect(server.body?['other_mobiles'], isEmpty);
    });

    testWidgets('the server\'s message lands on the number it is about', (
      tester,
    ) async {
      await pump(tester, client: client);
      server
        ..status = 422
        ..errors = {
          'other_mobiles.1': ['Somebody else has this number.'],
        };
      await tester.enterText(box('Mobile 3'), '9000000009');
      await save(tester);

      expect(
        find.descendant(
          of: box('Mobile 3'),
          matching: find.text('Somebody else has this number.'),
        ),
        findsOneWidget,
      );

      // Removing the box above must not hand the message to another number.
      await tap(tester, remove.first);
      expect(find.text('Somebody else has this number.'), findsNothing);
    });
  });
}
