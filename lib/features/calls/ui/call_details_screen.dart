import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/app_time.dart';
import '../../../core/state/providers.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/number_picker_sheet.dart';
import '../domain/call_log.dart';
import 'log_call_sheet.dart';

/// Everything on one logged call — the outcome, the promise it carries, the
/// notes and the lines, in the same order as the panel's call page, so a
/// telecaller and the office are reading one record and not two summaries
/// of it.
///
/// The call rides in from the history list rather than being fetched: there
/// is no `GET /call-logs/{id}`, and the list row already carries every field
/// shown here, products included.
class CallDetailsScreen extends ConsumerStatefulWidget {
  const CallDetailsScreen({required this.call, super.key});

  final CallLog call;

  @override
  ConsumerState<CallDetailsScreen> createState() => _CallDetailsScreenState();
}

class _CallDetailsScreenState extends ConsumerState<CallDetailsScreen> {
  CallLog get _call => widget.call;

  /// Opens the amendment sheet. This screen holds one call, handed to it
  /// with the list — once it has been amended that copy is stale, so the
  /// screen closes rather than show an outcome the server has already
  /// replaced. The history behind it has reloaded itself by then.
  Future<void> _edit() async {
    final saved = await showAmendCallSheet(context, call: _call);

    if ((saved ?? false) && mounted) context.pop();
  }

  Future<void> _dial() async {
    final number = await chooseNumber(
      context,
      name: _call.personName ?? 'client',
      numbers: _call.personNumbers,
    );

    if (number == null) return;

    final ok = await ref.read(dialerProvider).call(number);

    if (!ok && mounted) {
      showNotice(context, 'No dialler on this device.', isError: true);
    }
  }

  /// One hue per outcome, as on the history card, so the two screens read
  /// the same way.
  Color get _colour => switch (_call.status?.value) {
    'converted' => AppTheme.success,
    'interested' => AppTheme.teal,
    'callback' => AppTheme.warning,
    'not_interested' => AppTheme.danger,
    _ => AppTheme.textSecondary,
  };

  IconData get _icon => switch (_call.status?.value) {
    'converted' => Icons.verified_outlined,
    'interested' => Icons.thumb_up_outlined,
    'callback' => Icons.event_repeat_outlined,
    'not_interested' => Icons.thumb_down_outlined,
    _ => Icons.phone_missed_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: BrandAppBar(
        title: 'Call details',
        subtitle: _call.personName ?? 'Unknown client',
        actions: [
          IconButton(
            onPressed: _edit,
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit call',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          _header(),
          const SizedBox(height: 12),
          _Section(
            title: 'The client',
            rows: [
              _Row('Name', _call.personName ?? '—'),
              _Row(
                'Mobile',
                _call.personNumbers.isEmpty
                    ? '—'
                    : _call.personNumbers.join(', '),
              ),
              _Row('City', _call.personCity ?? '—'),
            ],
          ),
          const SizedBox(height: 12),
          _Section(
            title: 'The call',
            // Both clocks on purpose: when it was made, and what was
            // promised off the back of it.
            subtitle: 'What happened, and what was promised',
            rows: [
              _Row(
                'Outcome',
                _call.statusLabel.isEmpty ? '—' : _call.statusLabel,
              ),
              _Row(
                'Called at',
                _call.calledAt == null ? '—' : AppTime.stamp(_call.calledAt!),
              ),
              _Row('Call back', _followUpLabel),
              _Row('Call back closed', _followUpClosedLabel),
            ],
          ),
          const SizedBox(height: 12),
          _notes(),
          const SizedBox(height: 12),
          _products(),
          const SizedBox(height: 16),
          _actions(),
        ],
      ),
    );
  }

  /// A promised call-back reads as the promise it is: when, and whether it
  /// has come round yet. The server computes both, so neither answer
  /// depends on this handset's clock.
  String get _followUpLabel {
    final at = _call.followUpAt;

    if (at == null) return 'None promised';

    final when = AppTime.weekdayClock(at);

    if (_call.followUpDue) return '$when — due now';
    if (_call.followUpOpen) return '$when — open';

    return when;
  }

  String get _followUpClosedLabel => _call.followUpDoneAt == null
      ? (_call.followUpOpen ? 'Not yet' : '—')
      : AppTime.stamp(_call.followUpDoneAt!);

  /// Who was rung and how it went, the two things read first, so they lead
  /// rather than sit in a table.
  Widget _header() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            IconPad(icon: _icon, colour: _colour, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _call.personName ?? 'Unknown client',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _call.calledAt == null
                        ? 'Time not recorded'
                        : AppTime.stamp(_call.calledAt!),
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            StatusChip(label: _call.statusLabel, colour: _colour),
          ],
        ),
      ),
    );
  }

  Widget _notes() {
    final notes = _call.notes ?? '';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Notes', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              notes.isEmpty ? 'Nothing was noted on this call.' : notes,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: notes.isEmpty
                    ? AppTheme.textSecondary
                    : AppTheme.textPrimary,
                fontStyle: notes.isEmpty ? FontStyle.italic : FontStyle.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// What was discussed, at the prices the call was logged at — not today's.
  Widget _products() {
    final lines = _call.products;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Products',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (lines.isNotEmpty)
                  StatusChip(
                    label: _call.productsTotalLabel,
                    colour: AppTheme.tileGreen,
                  ),
              ],
            ),
            if (lines.isEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Nothing was discussed on this call.',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ] else
              for (final line in lines)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              line.name,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              '${line.boxQty} × ${line.unitCostLabel}',
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        line.totalLabel,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }

  /// Ringing back and correcting the record are the two things a telecaller
  /// comes to this screen to do, so both are here as full-width buttons
  /// rather than only as an icon in the bar.
  Widget _actions() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _call.personNumbers.isEmpty ? null : _dial,
            icon: const Icon(Icons.call, size: 18),
            label: Text(
              _call.personNumbers.isEmpty ? 'No number' : 'Call again',
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton.icon(
            onPressed: _edit,
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Edit call'),
          ),
        ),
      ],
    );
  }
}

/// One titled card of label-and-value rows, as the MR app's visit details
/// does it — the label in a fixed column so a long value wraps under itself
/// and not around the label.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.rows, this.subtitle});

  final String title;
  final String? subtitle;
  final List<_Row> rows;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            if (subtitle != null)
              Text(
                subtitle!,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 11.5,
                ),
              ),
            const SizedBox(height: 4),
            for (final row in rows) row,
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(
              label,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12.5,
              ),
            ),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13.5))),
        ],
      ),
    );
  }
}
