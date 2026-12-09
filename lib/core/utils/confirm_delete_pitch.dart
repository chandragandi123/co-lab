import 'package:material_ui/material_ui.dart';

import '../../models/idea_post.dart';
import '../../repositories/colab_scope.dart';

/// Prompts the author to confirm permanent deletion of an idea pitch.
Future<void> confirmAndDeletePitch(BuildContext context, IdeaPost idea) async {
  final scheme = Theme.of(context).colorScheme;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Delete Pitch?'),
        content: Text(
          'This will permanently remove "${idea.title}" from the campus feed and your profile.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
            child: const Text('Delete'),
          ),
        ],
      );
    },
  );

  if (confirmed != true || !context.mounted) return;
  try {
    await ColabScope.of(context).ideaRepository.deleteIdea(idea.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pitch deleted')),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete pitch: $e')),
      );
    }
  }
}
