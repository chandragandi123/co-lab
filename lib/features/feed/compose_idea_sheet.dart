import 'package:material_ui/material_ui.dart';

import '../../models/idea_post.dart';
import '../../models/student_profile.dart';
import '../../repositories/colab_scope.dart';

/// Structured modal sheet for pitching a new idea to the campus feed.
class ComposeIdeaSheet extends StatefulWidget {
  const ComposeIdeaSheet({
    super.key,
    required this.currentUser,
    this.initialTitle,
    this.initialHook,
    this.initialDescription,
    this.initialDomain,
    this.initialRoles,
    this.initialTags,
  });

  final StudentProfile currentUser;
  final String? initialTitle;
  final String? initialHook;
  final String? initialDescription;
  final String? initialDomain;
  final List<String>? initialRoles;
  final List<String>? initialTags;

  @override
  State<ComposeIdeaSheet> createState() => _ComposeIdeaSheetState();
}

class _ComposeIdeaSheetState extends State<ComposeIdeaSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _hookController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _tagsController;

  late String _domain;
  IdeaStage _stage = IdeaStage.spark;
  late final Set<String> _neededRoles;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle ?? '');
    _hookController = TextEditingController(text: widget.initialHook ?? '');
    _descriptionController = TextEditingController(
      text: widget.initialDescription ?? '',
    );
    _tagsController = TextEditingController(
      text: widget.initialTags?.join(', ') ?? 'Campus, Flutter',
    );
    _domain = _domains.contains(widget.initialDomain)
        ? widget.initialDomain!
        : 'Campus Life';
    _neededRoles = widget.initialRoles != null && widget.initialRoles!.isNotEmpty
        ? Set<String>.from(widget.initialRoles!)
        : {'Flutter Dev', 'UI/UX Designer'};
  }

  static const List<String> _domains = [
    'Campus Life',
    'EdTech & AI',
    'Sustainability',
    'Developer Tools',
    'Health & Wellness',
    'FinTech',
  ];

  static const List<String> _roleOptions = [
    'Flutter Dev',
    'UI/UX Designer',
    'Backend / Firebase',
    'ML/AI Engineer',
    'Product / Growth',
    'Hardware / IoT',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _hookController.dispose();
    _descriptionController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    if (!_formKey.currentState!.validate() || _submitting) return;
    setState(() => _submitting = true);

    final tags = _tagsController.text
        .split(',')
        .map((e) => e.trim().replaceAll('#', ''))
        .where((e) => e.isNotEmpty)
        .take(4)
        .toList();

    final post = IdeaPost(
      id: '',
      authorId: widget.currentUser.uid,
      authorName: widget.currentUser.name,
      authorHeadline: widget.currentUser.headline,
      authorAccentIndex: widget.currentUser.accentIndex,
      title: _titleController.text.trim(),
      hook: _hookController.text.trim(),
      description: _descriptionController.text.trim(),
      domain: _domain,
      stage: _stage,
      neededRoles: _neededRoles.toList(),
      tags: tags,
      likedBy: [widget.currentUser.uid],
      bookmarkedBy: const [],
      collaboratorIds: [widget.currentUser.uid],
      commentCount: 0,
      createdAt: DateTime.now(),
    );

    await ColabScope.of(context).ideaRepository.createIdea(post);
    if (mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.88,
        minChildSize: 0.6,
        maxChildSize: 0.95,
        builder: (context, scrollController) {
          return Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 16, 10),
                child: Row(
                  children: [
                    Text(
                      'Pitch a New Idea',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const Spacer(),
                    FilledButton(
                      onPressed: _submitting ? null : _publish,
                      child: _submitting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Publish'),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextFormField(
                          controller: _titleController,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            labelText: 'Project Name & Headline',
                            hintText: 'e.g. LabMate — Shared Equipment Booking for Makerspaces',
                          ),
                          validator: (v) => (v == null || v.trim().length < 5)
                              ? 'Add a clear project title'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _hookController,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            labelText: 'One-Line Problem Hook',
                            hintText: 'Why does this matter to students today?',
                          ),
                          validator: (v) => (v == null || v.trim().length < 8)
                              ? 'Add a concise hook'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _descriptionController,
                          minLines: 4,
                          maxLines: 6,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            labelText: 'Solution & Collaboration Plan',
                            hintText: 'Describe the core workflow, tech stack, and MVP scope...',
                            alignLabelWithHint: true,
                          ),
                          validator: (v) => (v == null || v.trim().length < 20)
                              ? 'Share a few more details (20+ chars)'
                              : null,
                        ),
                        const SizedBox(height: 18),
                        DropdownButtonFormField<String>(
                          initialValue: _domain,
                          decoration: const InputDecoration(labelText: 'Domain'),
                          items: _domains
                              .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                              .toList(),
                          onChanged: (value) {
                            if (value != null) setState(() => _domain = value);
                          },
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Current Stage',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: IdeaStage.values.map((stage) {
                            return ChoiceChip(
                              label: Text(stage.label),
                              selected: _stage == stage,
                              onSelected: (_) => setState(() => _stage = stage),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Roles You Are Recruiting',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _roleOptions.map((role) {
                            final selected = _neededRoles.contains(role);
                            return FilterChip(
                              label: Text(role),
                              selected: selected,
                              onSelected: (value) {
                                setState(() {
                                  if (value) {
                                    _neededRoles.add(role);
                                  } else {
                                    _neededRoles.remove(role);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _tagsController,
                          decoration: const InputDecoration(
                            labelText: 'Tags (comma-separated)',
                            hintText: 'Flutter, AI, Hackathon',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
