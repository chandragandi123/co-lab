import 'package:material_ui/material_ui.dart';

import '../../../models/collab_request.dart';
import '../../../models/idea_post.dart';
import '../../../models/student_profile.dart';
import '../../../repositories/colab_scope.dart';

/// Modal allowing a student to pitch themselves for an open role on an idea.
class CollabRequestDialog extends StatefulWidget {
  const CollabRequestDialog({
    super.key,
    required this.idea,
    required this.currentUser,
  });

  final IdeaPost idea;
  final StudentProfile currentUser;

  @override
  State<CollabRequestDialog> createState() => _CollabRequestDialogState();
}

class _CollabRequestDialogState extends State<CollabRequestDialog> {
  late String _selectedRole;
  final _noteController = TextEditingController();
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.idea.neededRoles.isNotEmpty
        ? widget.idea.neededRoles.first
        : 'Builder / Contributor';
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _submitting = true);

    final request = CollabRequest(
      id: '',
      ideaId: widget.idea.id,
      ideaTitle: widget.idea.title,
      senderId: widget.currentUser.uid,
      senderName: widget.currentUser.name,
      senderHeadline: widget.currentUser.headline,
      receiverId: widget.idea.authorId,
      receiverName: widget.idea.authorName,
      role: _selectedRole,
      pitchNote: _noteController.text.trim().isEmpty
          ? 'Excited to contribute as $_selectedRole!'
          : _noteController.text.trim(),
      status: CollabRequestStatus.pending,
      isInvite: false,
      createdAt: DateTime.now(),
    );

    await ColabScope.of(context).ideaRepository.sendCollabRequest(request);
    if (mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final roles = widget.idea.neededRoles.isNotEmpty
        ? widget.idea.neededRoles
        : const ['Builder / Contributor', 'UI/UX', 'Product'];

    return AlertDialog(
      title: const Text('Request to Collaborate'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.idea.title,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            Text(
              'Select the role you want to take:',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: roles.map((role) {
                return ChoiceChip(
                  label: Text(role),
                  selected: _selectedRole == role,
                  onSelected: (_) => setState(() => _selectedRole = role),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _noteController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Short Pitch to Founder',
                hintText: 'Share relevant projects, coursework, or weekly hours...',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _submitting ? null : _submit,
          icon: const Icon(Icons.send_rounded, size: 17),
          label: const Text('Send Request'),
        ),
      ],
    );
  }
}
