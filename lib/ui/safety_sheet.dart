import 'package:material_ui/material_ui.dart';

Future<void> showSafetyNumber(
  BuildContext context,
  Future<String?> pending,
) async {
  final number = await pending;
  if (!context.mounted) {
    return;
  }
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Safety number'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Read this with the other person. The numbers match when each phone has the other\'s real key. A mismatch means one phone learned a different key.',
          ),
          const SizedBox(height: 12),
          SelectableText(
            number ?? 'This phone has not announced a key yet.',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}
