import 'package:material_ui/material_ui.dart';

import '../../../core/utils/time_ago.dart';
import '../../../core/widgets/colab_avatar.dart';
import '../../../models/idea_comment.dart';
import '../../../models/idea_post.dart';
import '../../../models/student_profile.dart';
import '../../../repositories/colab_scope.dart';
import '../../profile/profile_screen.dart';

/// Real-time discussion sheet for an idea pitch.
class CommentsSheet extends StatefulWidget {
  const CommentsSheet({
    super.key,
    required this.idea,
    required this.currentUser,
  });

  final IdeaPost idea;
  final StudentProfile currentUser;

  @override
  State<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<CommentsSheet> {
  final _controller = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);
    try {
      final comment = IdeaComment(
        id: '',
        ideaId: widget.idea.id,
        authorId: widget.currentUser.uid,
        authorName: widget.currentUser.name,
        authorHeadline: widget.currentUser.headline,
        authorAccentIndex: widget.currentUser.accentIndex,
        text: text,
        createdAt: DateTime.now(),
      );
      await ColabScope.of(context).ideaRepository.addComment(
            ideaId: widget.idea.id,
            comment: comment,
          );
      if (preset == null) _controller.clear();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = ColabScope.of(context);
    final ideaRepo = scope.ideaRepository;
    final scheme = Theme.of(context).colorScheme;

    void openAuthorProfile(
      IdeaComment item,
      Map<String, StudentProfile> builderById,
    ) {
      final peer = builderById[item.authorId] ??
          StudentProfile(
            uid: item.authorId,
            name: item.authorName,
            email: '',
            college: 'Campus',
            major: item.authorHeadline,
            gradYear: '27',
            bio: '',
            skills: const [],
            openToCollab: true,
            accentIndex: item.authorAccentIndex,
          );
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ProfileScreen(
            currentUser: widget.currentUser,
            viewedUser: peer,
          ),
        ),
      );
    }
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        builder: (context, scrollController) {
          return Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Builder Discussion',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            widget.idea.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Expanded(
                child: StreamBuilder<List<StudentProfile>>(
                  stream: scope.authRepository.watchBuilders(),
                  builder: (context, buildersSnapshot) {
                    final builderById = {
                      for (final b
                          in (buildersSnapshot.data ?? const <StudentProfile>[]))
                        b.uid: b,
                    };
                    return StreamBuilder<List<IdeaComment>>(
                  stream: ideaRepo.watchComments(widget.idea.id),
                  builder: (context, snapshot) {
                    final comments = snapshot.data ?? const [];
                    if (comments.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.forum_outlined,
                                size: 42,
                                color: scheme.onSurfaceVariant,
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'No feedback yet. Share constructive thoughts or ask about the stack!',
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: comments.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 14),
                      itemBuilder: (context, index) {
                        final item = comments[index];
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () =>
                                  openAuthorProfile(item, builderById),
                              child: ColabAvatar(
                                name: item.authorName,
                                accentIndex: item.authorAccentIndex,
                                radius: 17,
                                verified: false,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: scheme.surfaceContainerHighest
                                      .withValues(alpha: 0.4),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: InkWell(
                                            borderRadius:
                                                BorderRadius.circular(6),
                                            onTap: () => openAuthorProfile(
                                              item,
                                              builderById,
                                            ),
                                            child: Text(
                                              item.authorName,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ),
                                        ),
                                        Text(
                                          formatTimeAgo(item.createdAt),
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      item.text,
                                      style: const TextStyle(fontSize: 13.5, height: 1.4),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                );
                  },
                ),
              ),
              const Divider(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        decoration: const InputDecoration(
                          hintText: 'Add feedback or ask a question...',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _sending ? null : () => _send(),
                      icon: const Icon(Icons.send_rounded, size: 19),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
