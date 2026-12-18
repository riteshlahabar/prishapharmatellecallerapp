import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/app_theme.dart';
import '../../../core/state/providers.dart';
import '../../../core/widgets/app_feedback.dart';
import '../domain/assignee.dart';
import '../domain/client_type.dart';
import '../domain/person.dart';
import '../state/persons_controller.dart';
import 'mobile_numbers_field.dart';

/// Add Client — or correct one, when [client] is given.
///
/// This telecaller becomes the client's telecaller — the server takes that
/// from the token — and the MR may be chosen here, or left unassigned for an
/// admin to set from the panel. The region is not asked for: the server files
/// the client in the chosen MR's territory, because the MR is the one who has
/// one, and a telecaller covering several could not identify it. With no MR
/// there is no territory either, so the client stays region-less until one is
/// named.
///
/// Both dropdowns come from the server: the kinds of client are a master an
/// admin edits, and the MR list is every active one, because handing a client
/// across territories is the point of the feature.
///
/// Editing is the same form with nothing taken away: a client is a record of
/// who someone *is*, so a mistyped name or a moved clinic is a correction,
/// not an amendment to evidence. The one thing an edit cannot do is hand the
/// client to another telecaller — the server refuses it, because the client
/// would then vanish from the list this telecaller is standing in.
class ClientFormScreen extends ConsumerStatefulWidget {
  const ClientFormScreen({this.client, super.key});

  /// The client being corrected, or null to add one.
  final Person? client;

  @override
  ConsumerState<ClientFormScreen> createState() => _ClientFormScreenState();
}

class _ClientFormScreenState extends ConsumerState<ClientFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  late final MobileNumbersController _mobiles;
  final _mobilesKey = GlobalKey();
  final _email = TextEditingController();
  final _city = TextEditingController();
  final _address = TextEditingController();
  final _specialization = TextEditingController();

  /// The dropdowns hold the *value the server wants* — a type slug and an MR
  /// id — rather than the objects they were picked from. That is what makes
  /// reopening the form on a saved client straightforward: the client carries
  /// the slug and the id, and neither has to be matched back to an item in a
  /// list that may still be loading.
  String? _typeSlug;
  int? _mrId;

  bool _busy = false;

  /// Field errors the server sent back, keyed as it named them.
  Map<String, List<String>> _serverErrors = const {};

  Person? get _editing => widget.client;

  bool get _isEdit => _editing != null;

  @override
  void initState() {
    super.initState();

    final client = _editing;

    _mobiles = MobileNumbersController(
      primary: client?.mobile,
      others: client?.otherMobiles ?? const [],
    );

    if (client != null) {
      // An edit opens on what is on file, so the telecaller changes one
      // thing and leaves the rest alone.
      _name.text = client.name;
      _email.text = client.email ?? '';
      _city.text = client.city ?? '';
      _address.text = client.address ?? '';
      _specialization.text = client.specialization ?? '';
      _typeSlug = client.type.isEmpty ? null : client.type;
      _mrId = client.mrId;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _mobiles.dispose();
    _email.dispose();
    _city.dispose();
    _address.dispose();
    _specialization.dispose();
    super.dispose();
  }

  /// Whether the kind of client currently picked carries a specialization.
  ///
  /// Read off the loaded master rather than remembered from the picked item,
  /// because on an edit the slug arrives before the list does. Until the list
  /// is in, an existing specialization is reason enough to keep showing the
  /// field — so reopening a doctor never hides text already on record.
  bool _hasSpecialization(List<ClientType>? types) {
    final match = types?.where((type) => type.slug == _typeSlug).firstOrNull;

    return match?.hasSpecialization ?? _specialization.text.isNotEmpty;
  }

  /// Brings a field that needs attention back on screen.
  void _reveal(BuildContext? field) {
    if (field == null) return;
    Scrollable.ensureVisible(
      field,
      alignment: 0.1,
      duration: const Duration(milliseconds: 250),
    );
  }

  Future<void> _save() async {
    final invalid = _formKey.currentState?.validateGranularly() ?? const {};

    if (invalid.isNotEmpty) {
      _reveal(invalid.first.context);
      return;
    }

    setState(() {
      _busy = true;
      _serverErrors = const {};
    });
    _mobiles.errors = const {};

    final keepsSpecialization = _hasSpecialization(
      ref.read(clientTypesProvider).value,
    );

    try {
      final repository = ref.read(personsRepositoryProvider);
      final client = _editing;

      if (client == null) {
        await repository.create(
          name: _name.text,
          type: _typeSlug!,
          mobile: _mobiles.primary.text,
          otherMobiles: _mobiles.changedOthers,
          mrId: _mrId,
          email: _email.text,
          city: _city.text,
          address: _address.text,
          // Only sent for a kind that keeps one; the server nulls it on the
          // others anyway, and this keeps the two from disagreeing.
          specialization: keepsSpecialization ? _specialization.text : null,
        );
      } else {
        await repository.update(
          id: client.id,
          name: _name.text,
          type: _typeSlug!,
          mobile: _mobiles.primary.text,
          otherMobiles: _mobiles.changedOthers,
          mrId: _mrId,
          email: _email.text,
          city: _city.text,
          address: _address.text,
          specialization: keepsSpecialization ? _specialization.text : null,
        );
      }

      invalidateClientLists(ref);

      if (mounted) {
        showNotice(context, _isEdit ? 'Client updated.' : 'Client added.');
        Navigator.of(context).pop();
      }
    } on ApiFailure catch (failure) {
      if (mounted) {
        setState(() => _serverErrors = failure.fieldErrors);
        _mobiles.errors = failure.fieldErrors;
        if (_mobiles.hasErrors) _reveal(_mobilesKey.currentContext);
        showNotice(context, failure.message, isError: true);
      }
    } on Object catch (error) {
      if (mounted) showNotice(context, describeError(error), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final types = ref.watch(clientTypesProvider);
    final mrs = ref.watch(assignableMrsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit client' : 'Add client')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Name',
                  prefixIcon: const Icon(Icons.badge_outlined),
                  errorText: _serverErrors['name']?.first,
                ),
                validator: (value) => (value ?? '').trim().isEmpty
                    ? 'Enter the client\'s name'
                    : null,
              ),
              const SizedBox(height: 14),
              types.when(
                loading: () => const LinearProgressIndicator(),
                error: (error, _) => ErrorPanel(
                  error: error,
                  onRetry: () => ref.invalidate(clientTypesProvider),
                ),
                data: (list) => DropdownButtonFormField<String>(
                  // A retired type stays on a client already carrying it, but
                  // is not in this list — the field then opens empty rather
                  // than on a slug the dropdown cannot show.
                  initialValue: list.any((type) => type.slug == _typeSlug)
                      ? _typeSlug
                      : null,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Type',
                    prefixIcon: const Icon(Icons.category_outlined),
                    errorText: _serverErrors['type']?.first,
                  ),
                  items: [
                    for (final type in list)
                      DropdownMenuItem(
                        value: type.slug,
                        child: Text(
                          type.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _typeSlug = value),
                  validator: (value) =>
                      value == null ? 'Pick what kind of client this is' : null,
                ),
              ),
              const SizedBox(height: 14),
              MobileNumbersField(key: _mobilesKey, controller: _mobiles),
              // Only the kinds flagged for it carry one — a doctor does, a
              // medical store does not.
              if (_hasSpecialization(types.value)) ...[
                const SizedBox(height: 14),
                TextFormField(
                  controller: _specialization,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Specialization (optional)',
                    prefixIcon: const Icon(Icons.medical_services_outlined),
                    errorText: _serverErrors['specialization']?.first,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Email (optional)',
                  prefixIcon: const Icon(Icons.mail_outline),
                  errorText: _serverErrors['email']?.first,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _city,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'City (optional)',
                  prefixIcon: const Icon(Icons.location_city_outlined),
                  errorText: _serverErrors['city']?.first,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _address,
                maxLines: 3,
                maxLength: 1000,
                decoration: InputDecoration(
                  labelText: 'Address (optional)',
                  alignLabelWithHint: true,
                  errorText: _serverErrors['address']?.first,
                ),
              ),
              const SizedBox(height: 4),
              mrs.when(
                loading: () => const LinearProgressIndicator(),
                error: (error, _) => ErrorPanel(
                  error: error,
                  onRetry: () => ref.invalidate(assignableMrsProvider),
                ),
                data: (list) => DropdownButtonFormField<int?>(
                  initialValue: list.any((person) => person.id == _mrId)
                      // An MR since deactivated drops off the list; the field
                      // opens unassigned rather than offering an id the
                      // server will refuse.
                      ? _mrId
                      : null,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Assign to MR (optional)',
                    prefixIcon: const Icon(Icons.badge_outlined),
                    errorText: _serverErrors['assigned_mr_id']?.first,
                  ),
                  items: [
                    // Leaving it unassigned is a choice the form has to offer,
                    // not just a validator it skips.
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Not assigned'),
                    ),
                    for (final person in list)
                      DropdownMenuItem(
                        value: person.id,
                        child: _MrOption(person: person),
                      ),
                  ],
                  // The closed field is one text line tall, far shorter than
                  // a menu row, so the chosen rep shows as a name alone
                  // here. Without this the two-line option widget is laid
                  // out inside the field and overflows it.
                  selectedItemBuilder: (context) => [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Not assigned'),
                    ),
                    for (final person in list)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          person.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _mrId = value),
                ),
              ),
              const SizedBox(height: 16),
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
                    : Text(_isEdit ? 'Save changes' : 'Save client'),
              ),
              const SizedBox(height: 8),
              Text(
                _isEdit
                    ? 'You stay the telecaller on this client. Only an admin '
                          'can move it to another telecaller.'
                    : 'You will be the telecaller on this client. You can '
                          'leave the rep unassigned and an admin can set it '
                          'later.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One MR in the dropdown: the name, and where they work under it.
///
/// The region line matters more here than in the other app — the client is
/// filed in the region of whichever rep is chosen, so the telecaller needs
/// to see the territory they are picking.
class _MrOption extends StatelessWidget {
  const _MrOption({required this.person});

  final Assignee person;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      // Takes only the height the two lines need, so a row shorter than a
      // menu item leaves it alone instead of overflowing it.
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(person.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        if (person.subtitle.isNotEmpty)
          Text(
            person.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 11.5,
            ),
          ),
      ],
    );
  }
}
