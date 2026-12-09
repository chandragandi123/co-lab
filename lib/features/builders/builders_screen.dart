import 'package:material_ui/material_ui.dart';

import '../../core/theme/colab_theme.dart';
import '../../core/widgets/colab_avatar.dart';
import '../../core/widgets/role_chip.dart';
import '../../core/widgets/unread_count_badge.dart';
import '../../models/chat_message.dart';
import '../../models/collab_request.dart';
import '../../models/idea_post.dart';
import '../../models/student_profile.dart';
import '../../repositories/colab_scope.dart';
import '../chat/chat_thread_screen.dart';
import '../profile/profile_screen.dart';

/// LinkedIn "My Network"-inspired campus talent directory for finding co-builders.
class BuildersScreen extends StatefulWidget {
  const BuildersScreen({super.key, required this.currentUser});

  final StudentProfile currentUser;

  @override
  State<BuildersScreen> createState() => _BuildersScreenState();
}

class _BuildersScreenState extends State<BuildersScreen> {
  String _selectedSkill = 'All';
  bool _onlyAvailable = false;
  bool _onlyFollowing = false;
  final Set<String> _pendingFollowIds = {};

  Future<void> _toggleFollow(
    BuildContext context,
    StudentProfile currentUser,
    StudentProfile peer,
  ) async {
    if (_pendingFollowIds.contains(peer.uid)) return;
    setState(() => _pendingFollowIds.add(peer.uid));
    try {
      await ColabScope.of(context).authRepository.toggleFollow(
            currentUid: currentUser.uid,
            targetUid: peer.uid,
          );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update follow status: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _pendingFollowIds.remove(peer.uid));
      }
    }
  }

  static const List<String> _skillFilters = [
    'All',
    'Flutter',
    'UI/UX',
    'ML/AI',
    'Backend',
    'Product',
    'Growth',
  ];

  Future<void> _inviteBuilder(
    BuildContext context,
    StudentProfile builder,
    List<IdeaPost> myIdeas,
  ) async {
    if (myIdeas.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pitch an idea first before inviting teammates!'),
        ),
      );
      return;
    }

    IdeaPost selectedIdea = myIdeas.first;
    final noteController = TextEditingController(
      text: 'Think your ${builder.skills.firstOrNull ?? 'skills'} would be a huge boost!',
    );

    final sent = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('Invite ${builder.name}'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<IdeaPost>(
                    initialValue: selectedIdea,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Select Your Idea'),
                    items: myIdeas
                        .map(
                          (idea) => DropdownMenuItem(
                            value: idea,
                            child: Text(
                              idea.title,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => selectedIdea = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Personal Invite Note',
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    final req = CollabRequest(
                      id: '',
                      ideaId: selectedIdea.id,
                      ideaTitle: selectedIdea.title,
                      senderId: widget.currentUser.uid,
                      senderName: widget.currentUser.name,
                      senderHeadline: widget.currentUser.headline,
                      receiverId: builder.uid,
                      receiverName: builder.name,
                      role: builder.skills.firstOrNull ?? 'Collaborator',
                      pitchNote: noteController.text.trim(),
                      status: CollabRequestStatus.pending,
                      isInvite: true,
                      createdAt: DateTime.now(),
                    );
                    await ColabScope.of(context)
                        .ideaRepository
                        .sendCollabRequest(req);
                    if (dialogContext.mounted) {
                      Navigator.pop(dialogContext, true);
                    }
                  },
                  child: const Text('Send Invite'),
                ),
              ],
            );
          },
        );
      },
    );

    noteController.dispose();

    if (sent == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Invite sent to ${builder.name}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = ColabScope.of(context);
    final scheme = Theme.of(context).colorScheme;

    return StreamBuilder<List<IdeaPost>>(
      stream: scope.ideaRepository.watchIdeas(),
      builder: (context, ideaSnapshot) {
        final myIdeas = (ideaSnapshot.data ?? const [])
            .where((i) => i.authorId == widget.currentUser.uid)
            .toList();

        return StreamBuilder<List<StudentProfile>>(
          stream: scope.authRepository.watchBuilders(),
          builder: (context, builderSnapshot) {
            final allBuilders = builderSnapshot.data ?? const [];
            final liveUser = allBuilders
                    .where((b) => b.uid == widget.currentUser.uid)
                    .firstOrNull ??
                widget.currentUser;
            final peers = allBuilders
                .where((b) => b.uid != liveUser.uid)
                .where((b) => !_onlyAvailable || b.openToCollab)
                .where(
                  (b) =>
                      !_onlyFollowing ||
                      b.isFollowedBy(liveUser.uid) ||
                      liveUser.followingIds.contains(b.uid),
                )
                .where(
                  (b) =>
                      _selectedSkill == 'All' ||
                      b.skills.any(
                        (s) => s.toLowerCase().contains(
                              _selectedSkill.toLowerCase(),
                            ),
                      ),
                )
                .toList();

            return StreamBuilder<List<ChatThread>>(
              stream: scope.chatRepository.watchThreadsForUser(liveUser.uid),
              builder: (context, chatSnapshot) {
                final unreadByPeer = {
                  for (final t in (chatSnapshot.data ?? const <ChatThread>[]))
                    t.peerIdFor(liveUser.uid): t.unreadCountFor(liveUser.uid),
                };

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 740),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                Text(
                                  'Campus Builders',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    FilterChip(
                                      label: const Text('Following'),
                                      selected: _onlyFollowing,
                                      onSelected: (v) =>
                                          setState(() => _onlyFollowing = v),
                                    ),
                                    FilterChip(
                                      label: const Text('Open to Collab'),
                                      selected: _onlyAvailable,
                                      onSelected: (v) =>
                                          setState(() => _onlyAvailable = v),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 36,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: _skillFilters.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (context, index) {
                                final skill = _skillFilters[index];
                                return ChoiceChip(
                                  label: Text(skill),
                                  selected: _selectedSkill == skill,
                                  onSelected: (_) =>
                                      setState(() => _selectedSkill = skill),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: peers.isEmpty
                          ? Center(
                              child: Text(
                                'No builders match this filter.',
                                style: TextStyle(color: scheme.onSurfaceVariant),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                              itemCount: peers.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final peer = peers[index];
                                return Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        InkWell(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          onTap: () {
                                            Navigator.of(context).push(
                                              MaterialPageRoute<void>(
                                                builder: (_) => ProfileScreen(
                                                  currentUser: liveUser,
                                                  viewedUser: peer,
                                                ),
                                              ),
                                            );
                                          },
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              ColabAvatar(
                                                name: peer.name,
                                                accentIndex: peer.accentIndex,
                                                radius: 23,
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      peer.name,
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        fontSize: 15.5,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      '${peer.headline} • ${peer.followerIds.length} follower${peer.followerIds.length == 1 ? '' : 's'}',
                                                      style: TextStyle(
                                                        color: scheme
                                                            .onSurfaceVariant,
                                                        fontSize: 12.5,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              if (peer.openToCollab)
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 9,
                                                    vertical: 4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: ColabTheme.teal
                                                        .withValues(
                                                            alpha: 0.12),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            20),
                                                  ),
                                                  child: const Text(
                                                    'Available',
                                                    style: TextStyle(
                                                      color: ColabTheme.teal,
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        if (peer.bio.isNotEmpty) ...[
                                          const SizedBox(height: 10),
                                          Text(
                                            peer.bio,
                                            style: TextStyle(
                                              color: scheme.onSurfaceVariant,
                                              height: 1.4,
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 12),
                                        Wrap(
                                          spacing: 7,
                                          runSpacing: 7,
                                          children: peer.skills
                                              .map((s) => RoleChip(label: s))
                                              .toList(),
                                        ),
                                        const SizedBox(height: 12),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          alignment: WrapAlignment.end,
                                          children: [
                                            OutlinedButton.icon(
                                              onPressed: _pendingFollowIds
                                                      .contains(peer.uid)
                                                  ? null
                                                  : () => _toggleFollow(
                                                        context,
                                                        liveUser,
                                                        peer,
                                                      ),
                                              icon: Icon(
                                                (peer.isFollowedBy(
                                                            liveUser.uid) ||
                                                        liveUser.followingIds
                                                            .contains(peer.uid))
                                                    ? Icons.how_to_reg_rounded
                                                    : Icons.person_add_outlined,
                                                size: 17,
                                              ),
                                              label: Text(
                                                (peer.isFollowedBy(
                                                            liveUser.uid) ||
                                                        liveUser.followingIds
                                                            .contains(peer.uid))
                                                    ? 'Following'
                                                    : 'Follow',
                                              ),
                                            ),
                                            if (liveUser.canChatWith(peer))
                                              OutlinedButton.icon(
                                                onPressed: () {
                                                  Navigator.of(context).push(
                                                    MaterialPageRoute<void>(
                                                      builder: (_) =>
                                                          ChatThreadScreen(
                                                        currentUser: liveUser,
                                                        peer: peer,
                                                      ),
                                                    ),
                                                  );
                                                },
                                                icon: UnreadCountBadge(
                                                  count:
                                                      unreadByPeer[peer.uid] ??
                                                          0,
                                                  top: -6,
                                                  right: -6,
                                                  child: const Icon(
                                                    Icons
                                                        .chat_bubble_outline_rounded,
                                                    size: 16,
                                                  ),
                                                ),
                                                label: const Text('Chat'),
                                              )
                                            else
                                              OutlinedButton.icon(
                                                onPressed: null,
                                                icon: const Icon(
                                                  Icons.lock_outline_rounded,
                                                  size: 15,
                                                ),
                                                label:
                                                    const Text('Follow to Chat'),
                                              ),
                                            FilledButton.tonalIcon(
                                              onPressed: () => _inviteBuilder(
                                                context,
                                                peer,
                                                myIdeas,
                                              ),
                                              icon: const Icon(
                                                Icons.person_add_alt_1_rounded,
                                                size: 17,
                                              ),
                                              label: const Text('Invite to Idea'),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            );
              },
            );
          },
        );
      },
    );
  }
}
