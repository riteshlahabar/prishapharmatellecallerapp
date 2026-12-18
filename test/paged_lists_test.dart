import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:telecaller_app/core/api/api_envelope.dart';
import 'package:telecaller_app/core/state/providers.dart';
import 'package:telecaller_app/features/calls/data/calls_repository.dart';
import 'package:telecaller_app/features/calls/domain/call_log.dart';
import 'package:telecaller_app/features/calls/state/calls_controller.dart';
import 'package:telecaller_app/features/messages/data/messages_repository.dart';
import 'package:telecaller_app/features/messages/domain/sent_message.dart';
import 'package:telecaller_app/features/messages/state/messages_controller.dart';

/// 45 rows served 20 at a time, as the server does.
Paginated<T> _serve<T>(int page, T Function(int id) row) => Paginated<T>(
  items: [
    for (var i = (page - 1) * 20 + 1; i <= 45 && i <= page * 20; i++) row(i),
  ],
  page: page,
  lastPage: 3,
  total: 45,
  hasMore: page < 3,
);

class _Calls implements CallsRepository {
  final dueAsked = <bool>[];

  @override
  Future<Paginated<CallLog>> history({int page = 1}) async =>
      _serve(page, (id) => CallLog(id: id, statusLabel: ''));

  @override
  Future<Paginated<CallLog>> followUps({
    bool dueOnly = true,
    int page = 1,
  }) async {
    dueAsked.add(dueOnly);
    return _serve(page, (id) => CallLog(id: id, statusLabel: ''));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Messages implements MessagesRepository {
  @override
  Future<Paginated<SentMessage>> sent({int page = 1}) async => _serve(
    page,
    (id) => SentMessage(id: id, subject: '', body: '', isRead: true),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('history loads past the first 20 calls', () async {
    final c = ProviderContainer(
      overrides: [callsRepositoryProvider.overrideWithValue(_Calls())],
    );
    addTearDown(c.dispose);
    c.listen(callHistoryProvider, (_, _) {});

    expect((await c.read(callHistoryProvider.future)).items, hasLength(20));
    await c.read(callHistoryProvider.notifier).loadMore();
    await c.read(callHistoryProvider.notifier).loadMore();

    final list = c.read(callHistoryProvider).requireValue;
    expect(list.items, hasLength(45));
    expect(list.hasMore, isFalse);
  });

  test('every follow-up page keeps the due/all choice', () async {
    final calls = _Calls();
    final c = ProviderContainer(
      overrides: [callsRepositoryProvider.overrideWithValue(calls)],
    );
    addTearDown(c.dispose);
    c.listen(followUpsProvider, (_, _) {});

    await c.read(followUpsProvider.future);
    c.read(followUpsDueOnlyProvider.notifier).toggle();
    await c.read(followUpsProvider.future);
    await c.read(followUpsProvider.notifier).loadMore();

    expect(calls.dueAsked, [true, false, false]);
    expect(c.read(followUpsProvider).requireValue.items, hasLength(40));
  });

  test('sent messages load past the first 20', () async {
    final c = ProviderContainer(
      overrides: [messagesRepositoryProvider.overrideWithValue(_Messages())],
    );
    addTearDown(c.dispose);
    c.listen(sentMessagesProvider, (_, _) {});

    await c.read(sentMessagesProvider.future);
    await c.read(sentMessagesProvider.notifier).loadMore();

    expect(c.read(sentMessagesProvider).requireValue.items, hasLength(40));
  });
}
