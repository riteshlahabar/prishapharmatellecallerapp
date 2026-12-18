import 'package:material_ui/material_ui.dart';

/// A client's numbers while the form is open: the primary, and up to four
/// more.
///
/// Holds what the server said about each number too, because a removed box
/// moves the ones after it and a message must never land on its neighbour.
class MobileNumbersController extends ChangeNotifier {
  MobileNumbersController({String? primary, List<String> others = const []})
    : primary = TextEditingController(text: primary),
      others = [for (final number in others) TextEditingController(text: number)],
      _initialOthers = List.of(others);

  /// Five in total, the server's own limit.
  static const maxOthers = 4;

  final TextEditingController primary;
  final List<TextEditingController> others;
  final List<String> _initialOthers;

  Map<String, List<String>> _errors = const {};

  bool get canAdd => others.length < maxOthers;

  /// The extra numbers as typed, blanks included so that the server's
  /// `other_mobiles.2` is the third box — or null when nothing changed.
  ///
  /// Null matters: it keeps the key out of the request, so saving a client
  /// that was loaded before the server sent extras cannot wipe them.
  List<String>? get changedOthers {
    final typed = [for (final box in others) box.text.trim()];
    final kept = typed.where((number) => number.isNotEmpty).toList();
    final same =
        kept.length == _initialOthers.length &&
        [
          for (var i = 0; i < kept.length; i++) kept[i] == _initialOthers[i],
        ].every((equal) => equal);

    return same ? null : typed;
  }

  set errors(Map<String, List<String>> value) {
    _errors = value;
    notifyListeners();
  }

  bool get hasErrors => _errors.keys.any(
    (key) => key == 'mobile' || key.startsWith('other_mobiles'),
  );

  String? errorFor(String field) => _errors[field]?.firstOrNull;

  void add() {
    if (!canAdd) return;
    others.add(TextEditingController());
    notifyListeners();
  }

  void removeAt(int index) {
    final removed = others.removeAt(index);
    _errors = {
      for (final entry in _errors.entries)
        if (!entry.key.startsWith('other_mobiles')) entry.key: entry.value,
    };
    notifyListeners();
    // After the frame: the box on screen still holds the controller.
    WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
  }

  /// Why this extra number cannot be saved, or null when it can. A blank box
  /// is fine: it is dropped.
  String? problemWith(int index) {
    final number = others[index].text.trim();

    if (number.isEmpty) return null;
    if (!_format.hasMatch(number)) {
      return 'Enter a valid mobile number';
    }

    final earlier = [primary, ...others.take(index)];
    final repeated = earlier.any((box) => _key(box.text) == _key(number));

    return repeated ? 'This number is already entered above' : null;
  }

  /// The server's rule for every number (docs/api/v1-clients.md).
  static final _format = RegExp(r'^[0-9+\- ]{7,20}$');

  static String _key(String number) => number.replaceAll(RegExp(r'[ -]'), '');

  @override
  void dispose() {
    primary.dispose();
    for (final box in others) {
      box.dispose();
    }
    super.dispose();
  }
}

/// The Mobile field, the extra ones under it, and the button that adds one.
class MobileNumbersField extends StatelessWidget {
  const MobileNumbersField({required this.controller, super.key});

  final MobileNumbersController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final limitError = controller.errorFor('other_mobiles');

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: controller.primary,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Mobile',
                prefixIcon: const Icon(Icons.phone_outlined),
                // The server refuses a number already on the books; that
                // arrives here rather than only in a snackbar.
                errorText: controller.errorFor('mobile'),
              ),
              validator: (value) => (value ?? '').trim().isEmpty
                  ? 'Enter a mobile number'
                  : null,
            ),
            for (final (index, box) in controller.others.indexed) ...[
              const SizedBox(height: 10),
              TextFormField(
                key: ObjectKey(box),
                controller: box,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Mobile ${index + 2}',
                  prefixIcon: const Icon(Icons.phone_outlined),
                  errorText: controller.errorFor('other_mobiles.$index'),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: 'Remove this number',
                    onPressed: () => controller.removeAt(index),
                  ),
                ),
                validator: (_) => controller.problemWith(index),
              ),
            ],
            if (limitError != null)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 12),
                child: Text(
                  limitError,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
              ),
            if (controller.canAdd)
              TextButton.icon(
                onPressed: controller.add,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add another number'),
              ),
          ],
        );
      },
    );
  }
}
