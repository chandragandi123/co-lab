import 'package:material_ui/material_ui.dart';

import '../../core/theme/colab_theme.dart';
import '../../core/utils/time_ago.dart';
import '../../core/widgets/role_chip.dart';
import '../../core/widgets/stage_badge.dart';
import '../../models/collab_request.dart';
import '../../models/idea_post.dart';
import '../../models/student_profile.dart';
import '../../repositories/colab_scope.dart';

/// Workspace hub for incoming/outgoing collaboration requests, own pitches, and saved ideas.
class LaunchpadScreen extends StatelessWidget {
  const LaunchpadScreen({
    super.key,
    required this.currentUser,
    required this.onPitchIdea,
  });

  final StudentProfile currentUser;
  final VoidCallback onPitchIdea;

  @override
  Widget build(BuildContext context) {
    final ideaRepo = ColabScope.of(context).ideaRepository;

    return DefaultTabController(
      length: 3,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 740),
          child: Column(
            children: [
              const TabBar(
                tabs: [
                  Tab(text: 'Requests'),
                  Tab(text: 'My Pitches'),
                  Tab(text: 'Saved'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _RequestsTab(currentUser: currentUser),
                    StreamBuilder<List<IdeaPost>>(
                      stream: ideaRepo.watchIdeas(),
                      builder: (context, snapshot) {
                        final myIdeas = (snapshot.data ?? const [])
                            .where((i) => i.authorId == currentUser.uid)
                            .toList();
                        if (myIdeas.isEmpty) {
                          return _EmptyState(
                            icon: Icons.rocket_launch_outlined,
                            title: 'No pitches published yet',
                            subtitle:
                                'Turn a raw dorm-room thought into a structured pitch to attract teammates.',
                            actionLabel: 'Pitch Your First Idea',
                            onAction: onPitchIdea,
                          );
                        }
                        return _CompactIdeaList(ideas: myIdeas);
                      },
                    ),
                    StreamBuilder<List<IdeaPost>>(
                      stream: ideaRepo.watchIdeas(),
                      builder: (context, snapshot) {
                        final saved = (snapshot.data ?? const [])
                            .where((i) => i.isBookmarkedBy(currentUser.uid))
                            .toList();
                        if (saved.isEmpty) {
                          return const _EmptyState(
                            icon: Icons.bookmark_border_rounded,
                            title: 'No saved ideas yet',
                            subtitle:
                                'Bookmark interesting pitches from the Feed to revisit them later.',
                          );
                        }
                        return _CompactIdeaList(ideas: saved);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RequestsTab extends StatelessWidget {
  const _RequestsTab({required this.currentUser});

  final StudentProfile currentUser;

  @override
  Widget build(BuildContext context) {
    final ideaRepo = ColabScope.of(context).ideaRepository;
    final scheme = Theme.of(context).colorScheme;

    return StreamBuilder<List<CollabRequest>>(
      stream: ideaRepo.watchRequestsForUser(currentUser.uid),
      builder: (context, snapshot) {
        final requests = snapshot.data ?? const [];
        if (requests.isEmpty) {
          return const _EmptyState(
            icon: Icons.handshake_outlined,
            title: 'Your Collaboration Hub is quiet',
            subtitle:
                'Request to join an idea in the Feed or invite builders from the Builders tab.',
          );
        }

        final incoming =
            requests.where((r) => r.receiverId == currentUser.uid).toList();
        final outgoing =
            requests.where((r) => r.senderId == currentUser.uid).toList();

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (incoming.isNotEmpty) ...[
              Text(
                'INCOMING (${incoming.length})',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: scheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 10),
              ...incoming.map(
                (req) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _RequestCard(
                    request: req,
                    isIncoming: true,
                    onAccept: () => ideaRepo.respondToCollabRequest(
                      request: req,
                      status: CollabRequestStatus.accepted,
                    ),
                    onDecline: () => ideaRepo.respondToCollabRequest(
                      request: req,
                      status: CollabRequestStatus.declined,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (outgoing.isNotEmpty) ...[
              Text(
                'SENT BY YOU (${outgoing.length})',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: scheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 10),
              ...outgoing.map(
                (req) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _RequestCard(request: req, isIncoming: false),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.request,
    required this.isIncoming,
    this.onAccept,
    this.onDecline,
  });

  final CollabRequest request;
  final bool isIncoming;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final statusColor = switch (request.status) {
      CollabRequestStatus.pending => ColabTheme.amber,
      CollabRequestStatus.accepted => ColabTheme.teal,
      CollabRequestStatus.declined => scheme.onSurfaceVariant,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    isIncoming
                        ? '${request.senderName} • ${request.isInvite ? "Invited you" : "Wants to join"}'
                        : 'To ${request.receiverName} • ${request.isInvite ? "Invite sent" : "Applied"}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    request.status.label,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              request.ideaTitle,
              style: TextStyle(
                color: scheme.primary,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                RoleChip(
                  label: request.role,
                  highlighted: true,
                  icon: Icons.work_outline_rounded,
                ),
                const Spacer(),
                Text(
                  formatTimeAgo(request.createdAt),
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            if (request.pitchNote.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                '"${request.pitchNote}"',
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                  height: 1.4,
                ),
              ),
            ],
            if (isIncoming &&
                request.status == CollabRequestStatus.pending) ...[
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: onDecline,
                    child: const Text('Decline'),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: onAccept,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Accept to Team'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CompactIdeaList extends StatelessWidget {
  const _CompactIdeaList({required this.ideas});

  final List<IdeaPost> ideas;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: ideas.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final idea = ideas[index];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StageBadge(stage: idea.stage),
                    const SizedBox(width: 8),
                    Text(
                      idea.domain,
                      style: TextStyle(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    const Spacer(),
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
                    fontSize: 15.5,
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
                    Icon(Icons.local_fire_department_outlined,
                        size: 16, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Text('${idea.likedBy.length}'),
                    const SizedBox(width: 14),
                    Icon(Icons.chat_bubble_outline_rounded,
                        size: 15, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Text('${idea.commentCount}'),
                    const SizedBox(width: 14),
                    Icon(Icons.groups_outlined,
                        size: 16, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Text('${idea.collaboratorIds.length} team'),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 46, color: scheme.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: TextStyle(color: scheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
