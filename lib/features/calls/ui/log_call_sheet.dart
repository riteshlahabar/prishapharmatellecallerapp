import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/app_theme.dart';
import '../../../core/app_time.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../messages/ui/send_message_sheet.dart';
import '../../persons/domain/person.dart';
import '../../products/domain/product.dart';
import '../../products/ui/product_lines_field.dart';
import '../domain/call_log.dart';
import '../domain/call_status.dart';
import '../state/calls_controller.dart';

/// Logs the outcome of a call, from wherever the telecaller is.
Future<void> showLogCallSheet(BuildContext context, {required Person person}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => _CallSheet(person: person),
  );
}

/// Corrects a call already logged — the same fields, opened on what was
/// filed. Resolves `true` when the amendment saved, so a screen holding the
/// old copy knows it is now stale.
///
/// Who was rung is not offered: the server refuses to re-point a call, and
/// logging it again against the right person is the honest fix.
Future<bool?> showAmendCallSheet(
  BuildContext context, {
  required CallLog call,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => _CallSheet(call: call),
  );
}

/// One sheet, two jobs: a new call when [person] is given, an amendment when
/// [call] is. The fields are the same either way, which is why they are not
/// written out twice.
class _CallSheet extends ConsumerStatefulWidget {
  const _CallSheet({this.person, this.call})
    : assert(
        (person == null) != (call == null),
        'A sheet logs a new call or amends one, never both or neither.',
      );

  final Person? person;
  final CallLog? call;

  @override
  ConsumerState<_CallSheet> createState() => _CallSheetState();
}

class _CallSheetState extends ConsumerState<_CallSheet> {
  final _notes = TextEditingController();

  CallStatus? _status;
  List<ProductLineInput> _products = const [];
  DateTime? _followUpAt;
  bool _busy = false;
  Map<String, List<String>> _serverErrors = const {};

  /// Whether [_followUpAt] is a time picked here, rather than the one the
  /// call came in with. Only a picked time is sent: an untouched one is
  /// already what the server holds, and re-wiring a server instant through
  /// the device's zone could move it.
  bool _followUpPicked = false;

  /// Whether [_products] is known to be the call's real lines yet.
  ///
  /// The field publishes its rows once the catalogue has loaded, so until it
  /// does, an empty [_products] means "not read yet", not "no products" —
  /// and sending that on an amendment would wipe lines nobody touched. An
  /// absent key leaves them alone, so silence is the safe default.
  bool _productsKnown = false;

  CallLog? get _editing => widget.call;

  bool get _isEdit => widget.call != null;

  String get _personName =>
      widget.person?.name ?? widget.call?.personName ?? 'Unknown client';

  @override
  void initState() {
    super.initState();

    final call = widget.call;
    if (call == null) return;

    _status = call.status;
    _notes.text = call.notes ?? '';
    _followUpAt = call.followUpAt;
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickFollowUp() async {
    final now = DateTime.now();

    final date = await showDatePicker(
      context: context,
      // The server requires a future date, so there is no point offering
      // yesterday and letting it come back a 422.
      firstDate: now.add(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365)),
      initialDate: now.add(const Duration(days: 1)),
    );

    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 10, minute: 0),
    );

    if (!mounted) return;

    setState(() {
      _followUpAt = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? 10,
        time?.minute ?? 0,
      );
      _followUpPicked = true;
    });
  }

  /// The call-back as it should read: a time picked here is shown back
  /// exactly as it was set, while one that came from the server is an
  /// instant and goes through IST like every other stamp.
  String get _followUpLabel => _followUpPicked
      ? AppTime.pickedWeekdayClock(_followUpAt!)
      : AppTime.weekdayClock(_followUpAt!);

  /// A promised call-back needs a time that has not already passed. An
  /// amendment can open on one that has — the call-back was promised for
  /// last Tuesday — and moving the outcome back onto `callback` then means
  /// naming a new time, not re-promising the old one.
  bool get _needsFollowUpTime {
    final at = _followUpAt;

    return at == null || !at.isAfter(DateTime.now());
  }

  Future<void> _save() async {
    final status = _status;

    if (status == null) {
      showNotice(context, 'Pick what happened on the call.', isError: true);

      return;
    }

    // The server requires a date on `callback` and refuses one otherwise.
    // Catching it here saves a round trip and explains it in place.
    if (status.needsFollowUp && _needsFollowUpTime) {
      setState(
        () => _serverErrors = {
          'follow_up_at': [
            _followUpAt == null
                ? 'Pick when to call back.'
                : 'That call back has passed — pick a new time.',
          ],
        },
      );

      return;
    }

    setState(() {
      _busy = true;
      _serverErrors = const {};
    });

    try {
      final editing = _editing;

      if (editing != null) {
        await ref
            .read(callActionsProvider)
            .amend(
              id: editing.id,
              status: status,
              notes: _notes.text,
              followUpAt: _followUpPicked ? _followUpAt : null,
              products: _productsKnown ? _products : null,
            );

        if (!mounted) return;
        // `true` says it saved: a screen that opened this amendment is
        // holding the version the server has just replaced.
        Navigator.of(context).pop(true);
        showNotice(context, 'Call updated.');

        return;
      }

      final person = widget.person!;

      final call = await ref
          .read(callActionsProvider)
          .log(
            personId: person.id,
            status: status,
            notes: _notes.text,
            products: _products,
            followUpAt: _followUpAt,
          );

      if (!mounted) return;
      Navigator.of(context).pop();
      showNotice(context, 'Call logged.');

      // An interested or converted call is usually worth telling the rep
      // about, so offer it rather than making them find the other screen.
      if (status == CallStatus.interested || status == CallStatus.converted) {
        await showSendMessageSheet(
          context,
          person: person,
          callLogId: call.id,
          prefillSubject: '${person.name}: ${status.label}',
        );
      }
    } on ApiFailure catch (failure) {
      setState(() => _serverErrors = failure.fieldErrors);
      if (mounted) showNotice(context, failure.message, isError: true);
    } on Object catch (error) {
      if (mounted) showNotice(context, describeError(error), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final needsDate = _status?.needsFollowUp ?? false;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isEdit ? 'Edit this call' : 'Log a call',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 2),
            Text(
              // On an amendment, say what cannot move before they look for
              // it: the client is fixed once a call is filed.
              _isEdit
                  ? '$_personName — who you rang cannot be changed'
                  : _personName,
              style: const TextStyle(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final status in CallStatus.values)
                  ChoiceChip(
                    label: Text(status.label),
                    selected: _status == status,
                    onSelected: (_) => setState(() {
                      _status = status;
                      // Dropping out of `callback` retires the promise with
                      // it, exactly as the server does.
                      if (!status.needsFollowUp) {
                        _followUpAt = null;
                        _followUpPicked = false;
                      }
                    }),
                  ),
              ],
            ),
            if (_serverErrors['status'] != null) ...[
              const SizedBox(height: 6),
              Text(
                _serverErrors['status']!.first,
                style: const TextStyle(color: AppTheme.danger, fontSize: 12),
              ),
            ],
            if (needsDate) ...[
              const SizedBox(height: 14),
              InkWell(
                onTap: _pickFollowUp,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Call back on',
                    prefixIcon: const Icon(Icons.event_repeat),
                    errorText: _serverErrors['follow_up_at']?.first,
                  ),
                  child: Text(
                    _followUpAt == null
                        ? 'Pick a date and time'
                        : _followUpLabel,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              controller: _notes,
              maxLines: 4,
              maxLength: 2000,
              decoration: InputDecoration(
                labelText: 'Notes (optional)',
                alignLabelWithHint: true,
                errorText: _serverErrors['notes']?.first,
              ),
            ),
            const SizedBox(height: 10),
            // Below the notes, as on the MR app's visit form: the same
            // field in both apps.
            ProductLinesField(
              subtitle:
                  'Optional — what you talked through, and how many boxes',
              initial: [
                for (final line in _editing?.products ?? const []) line.input,
              ],
              onChanged: (lines) {
                _products = lines;
                _productsKnown = true;
              },
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _busy ? null : _save,
              child: _busy
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(_isEdit ? 'Save changes' : 'Save call'),
            ),
          ],
        ),
      ),
    );
  }
}
