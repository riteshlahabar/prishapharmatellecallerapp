import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_envelope.dart';
import '../../../core/state/paged_list.dart';
import '../../../core/state/providers.dart';
import '../domain/recipient.dart';
import '../domain/sent_message.dart';

/// Who this telecaller may write to.
///
/// Keyed by the person being written about, because naming one widens the
/// picker to include that person's own rep even when they are based in
/// another region — the common "I spoke to this doctor, their rep should
/// visit" case.
final recipientsProvider =
    FutureProvider.family<List<Recipient>, int?>((ref, personId) {
  return ref.watch(messagesRepositoryProvider).recipients(personId: personId);
});

/// What this telecaller has sent, paged in as they scroll.
class SentMessages extends PagedNotifier<SentMessage> {
  @override
  Future<PagedList<SentMessage>> build() {
    ref.watch(messagesRepositoryProvider);

    return loadFirst();
  }

  @override
  Future<Paginated<SentMessage>> fetchPage(int page) =>
      ref.read(messagesRepositoryProvider).sent(page: page);

  @override
  Object keyOf(SentMessage item) => item.id;
}

final sentMessagesProvider =
    AsyncNotifierProvider<SentMessages, PagedList<SentMessage>>(
  SentMessages.new,
);
