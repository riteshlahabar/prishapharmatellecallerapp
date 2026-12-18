import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_envelope.dart';
import '../../../core/state/paged_list.dart';
import '../../../core/state/providers.dart';
import '../../persons/state/client_sync_controller.dart';
import '../../products/domain/product.dart';
import '../domain/call_log.dart';
import '../domain/call_status.dart';

/// This telecaller's own call history, paged in as they scroll.
class CallHistory extends PagedNotifier<CallLog> {
  @override
  Future<PagedList<CallLog>> build() {
    ref.watch(callsRepositoryProvider);

    return loadFirst();
  }

  @override
  Future<Paginated<CallLog>> fetchPage(int page) =>
      ref.read(callsRepositoryProvider).history(page: page);

  @override
  Object keyOf(CallLog item) => item.id;
}

final callHistoryProvider =
    AsyncNotifierProvider<CallHistory, PagedList<CallLog>>(CallHistory.new);

/// Whether the follow-up screen is showing only what is due, or everything
/// still promised.
class FollowUpsDueOnly extends Notifier<bool> {
  @override
  bool build() => true;

  void toggle() => state = !state;
}

final followUpsDueOnlyProvider = NotifierProvider<FollowUpsDueOnly, bool>(
  FollowUpsDueOnly.new,
);

/// The promised call-backs, re-fetched when the due/all toggle moves and
/// paged in as the telecaller scrolls.
class FollowUps extends PagedNotifier<CallLog> {
  @override
  Future<PagedList<CallLog>> build() {
    ref.watch(followUpsDueOnlyProvider);
    ref.watch(callsRepositoryProvider);

    return loadFirst();
  }

  @override
  Future<Paginated<CallLog>> fetchPage(int page) => ref
      .read(callsRepositoryProvider)
      .followUps(dueOnly: ref.read(followUpsDueOnlyProvider), page: page);

  @override
  Object keyOf(CallLog item) => item.id;
}

final followUpsProvider =
    AsyncNotifierProvider<FollowUps, PagedList<CallLog>>(FollowUps.new);

/// The one place a call is written, so every list that shows the result is
/// refreshed together and none of them can go stale on their own.
class CallActions {
  const CallActions(this._ref);

  final Ref _ref;

  Future<CallLog> log({
    required int personId,
    required CallStatus status,
    String? notes,
    DateTime? followUpAt,
    List<ProductLineInput> products = const [],
  }) async {
    final call = await _ref
        .read(callsRepositoryProvider)
        .log(
          personId: personId,
          status: status,
          notes: notes,
          followUpAt: followUpAt,
          products: products,
        );

    _refreshAll();

    return call;
  }

  /// Corrects a call already logged. The outcome, the notes, the call-back
  /// and the lines are all amendable; who was rung is not, so there is no
  /// `personId` here — the server refuses one.
  Future<CallLog> amend({
    required int id,
    required CallStatus status,
    String? notes,
    DateTime? followUpAt,
    List<ProductLineInput>? products,
  }) async {
    final call = await _ref
        .read(callsRepositoryProvider)
        .update(
          id: id,
          status: status,
          notes: notes,
          followUpAt: followUpAt,
          products: products,
        );

    _refreshAll();

    return call;
  }

  Future<CallLog> completeFollowUp(int id) async {
    final call = await _ref.read(callsRepositoryProvider).completeFollowUp(id);

    _refreshAll();

    return call;
  }

  /// Logging a call closes any open call-back on that person server-side and
  /// changes the queue row's `last_call`, so all three views move together.
  void _refreshAll() {
    // The client lists follow the copy on the phone, so one sync moves them.
    _ref.read(clientSyncerProvider)?.request().ignore();
    // Reload, not invalidate: re-fetches the pages already scrolled through
    // so the telecaller is not thrown back to the top after every call.
    _ref.read(followUpsProvider.notifier).reload();
    _ref.read(callHistoryProvider.notifier).reload();
  }
}

final callActionsProvider = Provider<CallActions>(CallActions.new);
