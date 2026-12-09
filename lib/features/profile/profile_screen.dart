import 'package:material_ui/material_ui.dart';

import '../../core/theme/colab_theme.dart';
import '../../core/utils/confirm_delete_pitch.dart';
import '../../core/utils/time_ago.dart';
import '../../core/widgets/colab_avatar.dart';
import '../../core/widgets/role_chip.dart';
import '../../core/widgets/stage_badge.dart';
import '../../core/widgets/unread_count_badge.dart';
import '../../models/chat_message.dart';
import '../../models/idea_post.dart';
import '../../models/student_profile.dart';
import '../../repositories/colab_scope.dart';
import '../chat/chat_thread_screen.dart';
import '../feed/widgets/comments_sheet.dart';

enum _ProfileStatView { pitches, sparks, teams, followers }

/// Builder portfolio, live stats, availability toggle, and app settings.
///
/// When [viewedUser] is provided, displays that builder's profile using the
/// exact same layout and interactive stats cards in a standalone screen.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.currentUser,
    this.viewedUser,
  });

  final StudentProfile currentUser;
  final StudentProfile? viewedUser;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  _ProfileStatView _selectedStat = _ProfileStatView.pitches;
  bool _showFollowingList = false;
  final Set<String> _pendingFollowIds = {};

  Future<void> _toggleFollow(
    BuildContext context,
    StudentProfile currentUser,
    StudentProfile peer,
  ) async {
    if (_pendingFollowIds.contains(peer.uid)) return;
    setState(() => _pendingFollowIds.add(peer.uid));
    try {
      await ColabScope.of(context).authRepository
          .toggleFollow(currentUid: currentUser.uid, targetUid: peer.uid);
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

  Future<void> _editProfile(BuildContext context) async {
    final updated = await showDialog<StudentProfile>(
      context: context,
      builder: (_) => _EditProfileDialog(user: widget.currentUser),
    );

    if (updated != null && context.mounted) {
      await ColabScope.of(context).authRepository.updateProfile(updated);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Profile updated!')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = ColabScope.of(context);
    final scheme = Theme.of(context).colorScheme;

    return StreamBuilder<List<StudentProfile>>(
      stream: scope.authRepository.watchBuilders(),
      builder: (context, buildersSnapshot) {
        final builders = buildersSnapshot.data ?? const [];
        final liveCurrentUser = builders
                .where((b) => b.uid == widget.currentUser.uid)
                .firstOrNull ??
            widget.currentUser;
        final targetUid = widget.viewedUser?.uid ?? liveCurrentUser.uid;
        final isSelf = targetUid == liveCurrentUser.uid;
        final isPeerScreen = widget.viewedUser != null;
        final user = isSelf
            ? liveCurrentUser
            : (builders.where((b) => b.uid == targetUid).firstOrNull ??
                widget.viewedUser!);
        final isFollowingTarget = user.isFollowedBy(liveCurrentUser.uid) ||
            liveCurrentUser.followingIds.contains(user.uid);
        return StreamBuilder<List<ChatThread>>(
          stream: scope.chatRepository.watchThreadsForUser(liveCurrentUser.uid),
          builder: (context, chatSnapshot) {
            final unreadByPeer = {
              for (final t in (chatSnapshot.data ?? const <ChatThread>[]))
                t.peerIdFor(liveCurrentUser.uid):
                    t.unreadCountFor(liveCurrentUser.uid),
            };
        return StreamBuilder<List<IdeaPost>>(
          stream: scope.ideaRepository.watchIdeas(),
          builder: (context, snapshot) {
            final allIdeas = snapshot.data ?? const [];
            final myIdeas = allIdeas
                .where((i) => i.authorId == user.uid)
                .toList();
            final sparkedByMe = allIdeas
                .where((i) => i.isLikedBy(user.uid))
                .toList();
            final teamIdeas = allIdeas
                .where((i) => i.collaboratorIds.contains(user.uid))
                .toList();
            final authoredCount = myIdeas.length;
            final totalSparks = myIdeas.fold<int>(
              0,
              (sum, idea) => sum + idea.likedBy.length,
            );
            final activeTeams = teamIdeas.length;

        final body = Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ColabAvatar(
                              name: user.name,
                              accentIndex: user.accentIndex,
                              radius: 30,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    user.headline,
                                    style: TextStyle(
                                      color: scheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  if (user.email.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      user.email,
                                      style: TextStyle(
                                        color: scheme.onSurfaceVariant,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (!isSelf && user.openToCollab)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: ColabTheme.teal.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  'Available',
                                  style: TextStyle(
                                    color: ColabTheme.teal,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          user.bio.isEmpty
                              ? (isSelf
                                  ? 'Add a short about section so teammates know what you love building.'
                                  : 'Campus builder on CO-LAB.')
                              : user.bio,
                          style: const TextStyle(height: 1.45),
                        ),
                        if (user.skills.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: user.skills
                                .map((s) => RoleChip(label: s, highlighted: true))
                                .toList(),
                          ),
                        ],
                        const SizedBox(height: 16),
                        if (isSelf)
                          Align(
                            alignment: Alignment.centerRight,
                            child: OutlinedButton.icon(
                              onPressed: () => _editProfile(context),
                              icon: const Icon(Icons.edit_outlined, size: 17),
                              label: const Text('Edit Profile'),
                            ),
                          )
                        else
                          Align(
                            alignment: Alignment.centerRight,
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _pendingFollowIds.contains(user.uid)
                                      ? null
                                      : () => _toggleFollow(
                                            context,
                                            liveCurrentUser,
                                            user,
                                          ),
                                  icon: Icon(
                                    isFollowingTarget
                                        ? Icons.how_to_reg_rounded
                                        : Icons.person_add_outlined,
                                    size: 17,
                                  ),
                                  label: Text(
                                    isFollowingTarget ? 'Following' : 'Follow',
                                  ),
                                ),
                                if (liveCurrentUser.canChatWith(user))
                                  FilledButton.tonalIcon(
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => ChatThreadScreen(
                                            currentUser: liveCurrentUser,
                                            peer: user,
                                          ),
                                        ),
                                      );
                                    },
                                    icon: UnreadCountBadge(
                                      count: unreadByPeer[user.uid] ?? 0,
                                      top: -6,
                                      right: -6,
                                      child: const Icon(
                                        Icons.chat_bubble_outline_rounded,
                                        size: 17,
                                      ),
                                    ),
                                    label: const Text('Chat'),
                                  )
                                else
                                  OutlinedButton.icon(
                                    onPressed: null,
                                    icon: const Icon(
                                      Icons.lock_outline_rounded,
                                      size: 16,
                                    ),
                                    label: const Text('Follow to Chat'),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Stats strip (tap any stat card to inspect its results below)
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        label: 'Pitches',
                        value: '$authoredCount',
                        icon: Icons.lightbulb_outline_rounded,
                        selected: _selectedStat == _ProfileStatView.pitches,
                        accentColor: scheme.primary,
                        onTap: () => setState(
                          () => _selectedStat = _ProfileStatView.pitches,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatCard(
                        label: 'Sparks',
                        value: '$totalSparks',
                        icon: Icons.local_fire_department_outlined,
                        selected: _selectedStat == _ProfileStatView.sparks,
                        accentColor: ColabTheme.rose,
                        onTap: () => setState(
                          () => _selectedStat = _ProfileStatView.sparks,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatCard(
                        label: 'Teams',
                        value: '$activeTeams',
                        icon: Icons.groups_outlined,
                        selected: _selectedStat == _ProfileStatView.teams,
                        accentColor: ColabTheme.teal,
                        onTap: () => setState(
                          () => _selectedStat = _ProfileStatView.teams,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatCard(
                        label: 'Followers',
                        value: '${user.followerIds.length}',
                        icon: Icons.people_outline_rounded,
                        selected: _selectedStat == _ProfileStatView.followers,
                        accentColor: ColabTheme.amber,
                        onTap: () => setState(
                          () => _selectedStat = _ProfileStatView.followers,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Dynamic result section for the selected stat card
                ..._buildStatResults(
                  context,
                  currentUser: liveCurrentUser,
                  user: user,
                  isSelf: isSelf,
                  builders: builders,
                  myIdeas: myIdeas,
                  sparkedByMe: sparkedByMe,
                  teamIdeas: teamIdeas,
                  totalSparks: totalSparks,
                  unreadByPeer: unreadByPeer,
                ),
                if (!isPeerScreen) ...[
                  const SizedBox(height: 6),

                  // Preferences & Status
                  Card(
                    child: Column(
                      children: [
                        SwitchListTile(
                          title: const Text(
                            'Open to Collaborate',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: const Text(
                            'Show "Available" badge in the Campus Builders directory',
                          ),
                          value: user.openToCollab,
                          onChanged: (value) => scope.authRepository
                              .updateProfile(user.copyWith(openToCollab: value)),
                        ),
                        const Divider(),
                        SwitchListTile(
                          title: const Text(
                            'Dark Theme',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: const Text('Switch Material 3 appearance'),
                          value: scope.isDarkMode,
                          onChanged: (_) => scope.toggleThemeMode(),
                        ),
                        const Divider(),
                        const ListTile(
                          leading: Icon(
                            Icons.cloud_done_outlined,
                            color: ColabTheme.teal,
                          ),
                          title: Text(
                            'Connected to Cloud Firestore',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            'Real-time auth & Firestore sync active.',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () => scope.authRepository.signOut(),
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Sign Out'),
                  ),
                ],
              ],
            ),
          ),
        );

        if (isPeerScreen) {
          return Scaffold(
            appBar: AppBar(title: Text(user.name)),
            body: body,
          );
        }
        return body;
          },
        );
          },
        );
      },
    );
  }

  List<Widget> _buildStatResults(
    BuildContext context, {
    required StudentProfile currentUser,
    required StudentProfile user,
    required bool isSelf,
    required List<StudentProfile> builders,
    required List<IdeaPost> myIdeas,
    required List<IdeaPost> sparkedByMe,
    required List<IdeaPost> teamIdeas,
    required int totalSparks,
    required Map<String, int> unreadByPeer,
  }) {
    final firstName = user.name.split(' ').first;
    void openComments(IdeaPost idea) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => CommentsSheet(idea: idea, currentUser: currentUser),
      );
    }

    switch (_selectedStat) {
      case _ProfileStatView.pitches:
        return [
          _SectionHeader(
            title: isSelf
                ? 'My Pitches (${myIdeas.length})'
                : '$firstName\'s Pitches (${myIdeas.length})',
            subtitle: myIdeas.isEmpty
                ? 'None posted yet'
                : 'Tap a pitch to view comments',
          ),
          const SizedBox(height: 10),
          if (myIdeas.isEmpty)
            _EmptyResultCard(
              icon: Icons.lightbulb_outline_rounded,
              message: isSelf
                  ? 'You haven\'t posted any pitches yet. Head to Feed or Freshers to pitch your first idea!'
                  : '$firstName hasn\'t posted any pitches yet.',
            )
          else
            ...myIdeas.map(
              (idea) => _ProfileIdeaTile(
                idea: idea,
                onTap: () => openComments(idea),
                onDelete: isSelf
                    ? () => confirmAndDeletePitch(context, idea)
                    : null,
              ),
            ),
        ];

      case _ProfileStatView.sparks:
        final sparkedItems = {
          for (final idea in [...myIdeas, ...sparkedByMe]) idea.id: idea,
        }.values.toList();
        return [
          _SectionHeader(
            title: 'Sparks Activity ($totalSparks earned)',
            subtitle: sparkedItems.isEmpty
                ? 'None posted yet'
                : '${myIdeas.length} pitch${myIdeas.length == 1 ? '' : 'es'} • ${sparkedByMe.length} sparked • Tap a pitch to view comments',
          ),
          const SizedBox(height: 10),
          if (sparkedItems.isEmpty)
            const _EmptyResultCard(
              icon: Icons.local_fire_department_outlined,
              message: 'No sparks or pitches yet. Pitch an idea or spark peers in the Feed!',
            )
          else
            ...sparkedItems.map(
              (idea) => _ProfileIdeaTile(
                idea: idea,
                badgeText: idea.authorId == user.uid
                    ? (isSelf
                        ? '${idea.likedBy.length} sparks on your pitch'
                        : '${idea.likedBy.length} sparks on pitch')
                    : (isSelf ? 'Sparked by you' : 'Sparked by $firstName'),
                badgeColor: ColabTheme.rose,
                onTap: () => openComments(idea),
                onDelete: isSelf && idea.authorId == currentUser.uid
                    ? () => confirmAndDeletePitch(context, idea)
                    : null,
              ),
            ),
        ];

      case _ProfileStatView.teams:
        return [
          _SectionHeader(
            title: 'Active Teams (${teamIdeas.length})',
            subtitle: teamIdeas.isEmpty
                ? 'No active teams yet'
                : (isSelf
                    ? 'Projects you lead or collaborate on'
                    : 'Projects $firstName leads or collaborates on'),
          ),
          const SizedBox(height: 10),
          if (teamIdeas.isEmpty)
            _EmptyResultCard(
              icon: Icons.groups_outlined,
              message: isSelf
                  ? 'Request to collaborate on an idea in the Feed or pitch your own to form a team.'
                  : '$firstName hasn\'t joined a team yet.',
            )
          else
            ...teamIdeas.map(
              (idea) => _ProfileIdeaTile(
                idea: idea,
                badgeText: idea.authorId == user.uid ? 'Founder' : 'Teammate',
                badgeColor: ColabTheme.teal,
                onTap: () => openComments(idea),
                onDelete: isSelf && idea.authorId == currentUser.uid
                    ? () => confirmAndDeletePitch(context, idea)
                    : null,
              ),
            ),
        ];

      case _ProfileStatView.followers:
        final byId = {for (final b in builders) b.uid: b};
        final followers = user.followerIds
            .map((id) => byId[id])
            .whereType<StudentProfile>()
            .toList();
        final following = user.followingIds
            .map((id) => byId[id])
            .whereType<StudentProfile>()
            .toList();
        final visiblePeers = _showFollowingList ? following : followers;

        return [
          _SectionHeader(
            title: 'Followers & Network',
            subtitle:
                '${user.followerIds.length} followers • ${user.followingIds.length} following',
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  label: Text('Followers (${followers.length})'),
                ),
                ButtonSegment(
                  value: true,
                  label: Text('Following (${following.length})'),
                ),
              ],
              selected: {_showFollowingList},
              onSelectionChanged: (sel) =>
                  setState(() => _showFollowingList = sel.first),
            ),
          ),
          const SizedBox(height: 10),
          if (visiblePeers.isEmpty)
            _EmptyResultCard(
              icon: Icons.people_outline_rounded,
              message: _showFollowingList
                  ? (isSelf
                      ? 'You aren\'t following any builders yet. Visit the Builders tab to follow peers!'
                      : '$firstName isn\'t following anyone yet.')
                  : (isSelf
                      ? 'No followers yet. Share your ideas in the Feed to grow your network!'
                      : '$firstName doesn\'t have any followers yet.'),
            )
          else
            ...visiblePeers.map(
              (peer) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ProfileScreen(
                            currentUser: currentUser,
                            viewedUser: peer,
                          ),
                        ),
                      );
                    },
                    leading: ColabAvatar(
                      name: peer.name,
                      accentIndex: peer.accentIndex,
                      radius: 21,
                    ),
                    title: Text(
                      peer.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      peer.headline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: peer.uid == currentUser.uid
                        ? null
                        : Wrap(
                            spacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              IconButton(
                                tooltip: 'Chat with ${peer.name}',
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => ChatThreadScreen(
                                        currentUser: currentUser,
                                        peer: peer,
                                      ),
                                    ),
                                  );
                                },
                                icon: UnreadCountBadge(
                                  count: unreadByPeer[peer.uid] ?? 0,
                                  top: -6,
                                  right: -6,
                                  child: const Icon(
                                    Icons.chat_bubble_outline_rounded,
                                  ),
                                ),
                              ),
                              OutlinedButton(
                                onPressed: _pendingFollowIds.contains(peer.uid)
                                    ? null
                                    : () => _toggleFollow(
                                          context,
                                          currentUser,
                                          peer,
                                        ),
                                child: Text(
                                  (peer.isFollowedBy(currentUser.uid) ||
                                          currentUser.followingIds
                                              .contains(peer.uid))
                                      ? 'Following'
                                      : 'Follow',
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
        ];
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          Text(
            subtitle,
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _EmptyResultCard extends StatelessWidget {
  const _EmptyResultCard({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Icon(icon, color: scheme.onSurfaceVariant),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileIdeaTile extends StatelessWidget {
  const _ProfileIdeaTile({
    required this.idea,
    required this.onTap,
    this.onDelete,
    this.badgeText,
    this.badgeColor,
  });

  final IdeaPost idea;
  final VoidCallback onTap;
  final VoidCallback? onDelete;
  final String? badgeText;
  final Color? badgeColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StageBadge(stage: idea.stage),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        idea.domain,
                        style: TextStyle(
                          color: scheme.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (badgeText != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: (badgeColor ?? scheme.primary).withValues(
                            alpha: 0.12,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          badgeText!,
                          style: TextStyle(
                            color: badgeColor ?? scheme.primary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      formatTimeAgo(idea.createdAt),
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  idea.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  idea.hook,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.local_fire_department_outlined,
                      size: 16,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text('${idea.likedBy.length}'),
                    const SizedBox(width: 14),
                    Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 15,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text('${idea.commentCount}'),
                    const SizedBox(width: 14),
                    Icon(
                      Icons.groups_outlined,
                      size: 16,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text('${idea.collaboratorIds.length} team'),
                    if (onDelete != null) ...[
                      const Spacer(),
                      IconButton(
                        tooltip: 'Delete pitch',
                        visualDensity: VisualDensity.compact,
                        onPressed: onDelete,
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          color: scheme.error,
                          size: 20,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.selected,
    required this.accentColor,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: selected ? accentColor.withValues(alpha: 0.08) : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? accentColor : scheme.outlineVariant,
          width: selected ? 1.6 : 1.0,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          child: Column(
            children: [
              Icon(icon, color: accentColor, size: 21),
              const SizedBox(height: 6),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  color: selected ? accentColor : scheme.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog({required this.user});

  final StudentProfile user;

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _collegeController;
  late final TextEditingController _majorController;
  late final TextEditingController _gradYearController;
  late final TextEditingController _bioController;
  late final Set<String> _selectedSkills;

  static const List<String> _skillOptions = [
    'Flutter',
    'Dart',
    'Firebase',
    'UI/UX',
    'Python',
    'ML/AI',
    'Backend',
    'Product',
    'Growth',
    'Hardware',
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.name);
    _collegeController = TextEditingController(text: widget.user.college);
    _majorController = TextEditingController(text: widget.user.major);
    _gradYearController = TextEditingController(text: widget.user.gradYear);
    _bioController = TextEditingController(text: widget.user.bio);
    _selectedSkills = Set<String>.from(widget.user.skills);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _collegeController.dispose();
    _majorController.dispose();
    _gradYearController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final updated = widget.user.copyWith(
      name: _nameController.text.trim(),
      college: _collegeController.text.trim(),
      major: _majorController.text.trim(),
      gradYear: _gradYearController.text.trim(),
      bio: _bioController.text.trim(),
      skills: _selectedSkills.toList(),
    );
    Navigator.pop(context, updated);
  }

  @override
  Widget build(BuildContext context) {
    final allSkills = {..._skillOptions, ..._selectedSkills}.toList();

    return AlertDialog(
      title: const Text('Edit Profile'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Student Name',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: (v) => (v == null || v.trim().length < 2)
                      ? 'Enter your name'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _collegeController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'College / University Name',
                    prefixIcon: Icon(Icons.school_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Enter your college name'
                      : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _majorController,
                        decoration: const InputDecoration(
                          labelText: 'Major / Branch',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 1,
                      child: TextFormField(
                        controller: _gradYearController,
                        decoration: const InputDecoration(
                          labelText: 'Class',
                          prefixText: "'",
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _bioController,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'About You',
                    hintText: 'Share your interests, hackathon goals, or what you want to build...',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Skills & Stack',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: allSkills.map((skill) {
                    final selected = _selectedSkills.contains(skill);
                    return FilterChip(
                      label: Text(skill),
                      selected: selected,
                      onSelected: (value) {
                        setState(() {
                          if (value) {
                            _selectedSkills.add(skill);
                          } else if (_selectedSkills.length > 1) {
                            _selectedSkills.remove(skill);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save Profile')),
      ],
    );
  }
}
