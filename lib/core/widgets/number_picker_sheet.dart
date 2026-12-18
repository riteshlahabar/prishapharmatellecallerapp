import 'package:material_ui/material_ui.dart';

/// Which of a client's [numbers] to ring, the main one first.
///
/// One number is no choice, so it comes straight back and the call is one tap
/// as it always was. Null when the sheet is dismissed or there is nothing to
/// ring. Choosing only answers the question: the phone's own dialler still
/// opens next, and nothing rings until it is pressed there.
Future<String?> chooseNumber(
  BuildContext context, {
  required String name,
  required List<String> numbers,
}) async {
  if (numbers.length < 2) return numbers.firstOrNull;

  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                'Call $name',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final (index, number) in numbers.indexed)
              ListTile(
                leading: const Icon(Icons.call_outlined),
                title: Text(number),
                subtitle: Text(
                  index == 0 ? 'Main number' : 'Mobile ${index + 1}',
                ),
                onTap: () => Navigator.of(context).pop(number),
              ),
          ],
        ),
      ),
    ),
  );
}
