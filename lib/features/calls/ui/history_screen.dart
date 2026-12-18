import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/app_time.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/paged_list_view.dart';
import '../domain/call_log.dart';
import '../state/calls_controller.dart';
import 'log_call_sheet.dart';

/// Every call this telecaller has logged, newest first. Scoped to them by
/// the server — a call log is a personal working record, not the region's.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(callHistoryProvider);

    return Scaffold(
      appBar: const BrandAppBar(
        title: 'My calls',
        subtitle: 'Everything you have logged',
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(callHistoryProvider.notifier).reload(),
        child: history.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => ListView(
            children: [
              SizedBox(height: MediaQuery.sizeOf(context).height * 0.25),
              ErrorPanel(
                error: error,
                onRetry: () => ref.read(callHistoryProvider.notifier).reload(),
              ),
            ],
          ),
          data: (page) {
            if (page.items.isEmpty) {
              return ListView(
                children: [
                  SizedBox(height: MediaQuery.sizeOf(context).height * 0.2),
                  const EmptyPanel(
                    icon: Icons.history,
                    title: 'No calls logged',
                    message: 'Calls you log from Home appear here.',
                  ),
                ],
              );
            }

            return PagedListView<CallLog>(
              list: page,
              onLoadMore: ref.read(callHistoryProvider.notifier).loadMore,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, call) => _HistoryTile(call: call),
            );
          },
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.call});

  final CallLog call;

  /// The call itself rides along as `extra` — it is already here, with its
  /// person and product lines, and there is no endpoint to fetch one by id.
  void _openDetails(BuildContext context) =>
      context.push('/calls/${call.id}', extra: call);

  /// A sheet, like logging one: an amendment is the same five fields, so it
  /// opens the same way rather than as a screen of its own.
  void _openEdit(BuildContext context) =>
      showAmendCallSheet(context, call: call);

  @override
  Widget build(BuildContext context) {
    // One hue per outcome, used for the row's icon and its chip together,
    // so a long history can be read by colour before it is read by word.
    final colour = switch (call.status?.value) {
      'converted' => AppTheme.success,
      'interested' => AppTheme.teal,
      'callback' => AppTheme.warning,
      'not_interested' => AppTheme.danger,
      _ => AppTheme.textSecondary,
    };

    final icon = switch (call.status?.value) {
      'converted' => Icons.verified_outlined,
      'interested' => Icons.thumb_up_outlined,
      'callback' => Icons.event_repeat_outlined,
      'not_interested' => Icons.thumb_down_outlined,
      _ => Icons.phone_missed_outlined,
    };

    return Card(
      // The whole card opens the details; the two buttons at the foot are
      // for the caller who aims, and the card is for the one who taps
      // anywhere on the row — as on the MR app's visit list.
      child: InkWell(
        onTap: () => _openDetails(context),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconPad(icon: icon, colour: colour, size: 38),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      call.personName ?? 'Unknown client',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  StatusChip(label: call.statusLabel, colour: colour),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 10,
                runSpacing: 2,
                children: [
                  if (call.calledAt != null)
                    Text(
                      AppTime.stamp(call.calledAt!),
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  if (call.followUpOpen && call.followUpAt != null)
                    Text(
                      'call back ${AppTime.day(call.followUpAt!)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: call.followUpDue
                            ? AppTheme.warning
                            : AppTheme.textSecondary,
                      ),
                    ),
                  if (call.followUpDoneAt != null)
                    const Text(
                      'call back closed',
                      style: TextStyle(color: AppTheme.success, fontSize: 12),
                    ),
                  // Only when there are any: a "no products" fact on every
                  // ordinary call would be noise.
                  if (call.products.isNotEmpty)
                    Text(
                      '${call.products.length} product'
                      '${call.products.length == 1 ? '' : 's'} '
                      '· ${call.productsTotalLabel}',
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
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
              // Right-aligned and labelled: two bare icons in a corner are a
              // guess, and the wrong guess here rewrites a logged call.
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _CardAction(
                    icon: Icons.edit_outlined,
                    label: 'Edit',
                    onTap: () => _openEdit(context),
                  ),
                  const SizedBox(width: 4),
                  _CardAction(
                    icon: Icons.visibility_outlined,
                    label: 'View details',
                    onTap: () => _openDetails(context),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One of the two actions at the foot of a history card. The twin of the MR
/// app's visit-card action, so a card reads the same in both apps.
class _CardAction extends StatelessWidget {
  const _CardAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 12.5)),
      style: TextButton.styleFrom(
        foregroundColor: AppTheme.teal,
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        minimumSize: const Size(0, 34),
      ),
    );
  }
}
