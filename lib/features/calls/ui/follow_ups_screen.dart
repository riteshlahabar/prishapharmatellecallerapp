import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/app_time.dart';
import '../../../core/state/providers.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/number_picker_sheet.dart';
import '../../../core/widgets/paged_list_view.dart';
import '../domain/call_log.dart';
import '../state/calls_controller.dart';

/// Promised call-backs. Opens on the ones already due, which is what the
/// telecaller needs first thing; the toggle shows everything still open.
class FollowUpsScreen extends ConsumerWidget {
  const FollowUpsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dueOnly = ref.watch(followUpsDueOnlyProvider);
    final followUps = ref.watch(followUpsProvider);

    return Scaffold(
      appBar: BrandAppBar(
        title: 'Call backs',
        subtitle: dueOnly ? 'Due now' : 'Everything still promised',
        actions: [
          TextButton(
            onPressed: () =>
                ref.read(followUpsDueOnlyProvider.notifier).toggle(),
            child: Text(dueOnly ? 'Show all open' : 'Show due only'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(followUpsProvider),
        child: followUps.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => ListView(
            children: [
              SizedBox(height: MediaQuery.sizeOf(context).height * 0.25),
              ErrorPanel(
                error: error,
                onRetry: () => ref.invalidate(followUpsProvider),
              ),
            ],
          ),
          data: (page) {
            if (page.items.isEmpty) {
              return ListView(
                children: [
                  SizedBox(height: MediaQuery.sizeOf(context).height * 0.2),
                  EmptyPanel(
                    icon: Icons.event_available_outlined,
                    title: dueOnly ? 'Nothing due' : 'No call backs open',
                    message: dueOnly
                        ? 'Call-backs appear here when their time comes.'
                        : 'Promise one by logging a call as "Call back".',
                  ),
                ],
              );
            }

            return PagedListView<CallLog>(
              list: page,
              onLoadMore: ref.read(followUpsProvider.notifier).loadMore,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, call) => _FollowUpTile(call: call),
            );
          },
        ),
      ),
    );
  }
}

class _FollowUpTile extends ConsumerStatefulWidget {
  const _FollowUpTile({required this.call});

  final CallLog call;

  @override
  ConsumerState<_FollowUpTile> createState() => _FollowUpTileState();
}

class _FollowUpTileState extends ConsumerState<_FollowUpTile> {
  bool _busy = false;

  Future<void> _complete() async {
    setState(() => _busy = true);

    try {
      await ref.read(callActionsProvider).completeFollowUp(widget.call.id);
      if (mounted) showNotice(context, 'Call back closed.');
    } on Object catch (error) {
      if (mounted) showNotice(context, describeError(error), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _dial() async {
    final number = await chooseNumber(
      context,
      name: widget.call.personName ?? 'client',
      numbers: widget.call.personNumbers,
    );

    if (number == null) return;

    final ok = await ref.read(dialerProvider).call(number);

    if (!ok && mounted) {
      showNotice(context, 'No dialler on this device.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final call = widget.call;
    final due = call.followUpDue;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconPad(
                  icon: Icons.event_repeat,
                  // Overdue is the whole point of this screen, so the row
                  // changes hue rather than only gaining a word.
                  colour: due ? AppTheme.warning : AppTheme.tileTeal,
                  size: 38,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    call.personName ?? 'Unknown client',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (due)
                  const StatusChip(label: 'Due', colour: AppTheme.warning),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.event_repeat,
                  size: 14,
                  color: AppTheme.textSecondary,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    call.followUpAt == null
                        ? '—'
                        : AppTime.weekdayClock(call.followUpAt!),
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            if ((call.notes ?? '').isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                call.notes!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13),
              ),
            ],
            const Divider(height: 18),
            Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: _busy || call.personNumbers.isEmpty
                        ? null
                        : _dial,
                    icon: const Icon(Icons.call, size: 18),
                    label: Text(
                      call.personNumbers.isEmpty ? 'No number' : 'Call',
                    ),
                  ),
                ),
                Expanded(
                  child: TextButton.icon(
                    onPressed: _busy ? null : _complete,
                    icon: _busy
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check, size: 18),
                    label: const Text('Done'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
