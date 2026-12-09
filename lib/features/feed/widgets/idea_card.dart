import 'package:material_ui/material_ui.dart';

import '../../../core/theme/colab_theme.dart';
import '../../../core/utils/time_ago.dart';
import '../../../core/widgets/colab_avatar.dart';
import '../../../core/widgets/role_chip.dart';
import '../../../core/widgets/stage_badge.dart';
import '../../../models/idea_post.dart';

/// LinkedIn-inspired idea pitch card tailored for student collaboration.
class IdeaCard extends StatefulWidget {
  const IdeaCard({
    super.key,
    required this.idea,
    required this.currentUserId,
    required this.hasRequestedCollab,
    required this.onToggleLike,
    required this.onToggleBookmark,
    required this.onOpenComments,
    required this.onRequestCollab,
    this.onOpenAuthorProfile,
    this.onDeleteIdea,
  });

  final IdeaPost idea;
  final String currentUserId;
  final bool hasRequestedCollab;
  final VoidCallback onToggleLike;
  final VoidCallback onToggleBookmark;
  final VoidCallback onOpenComments;
  final VoidCallback onRequestCollab;
  final VoidCallback? onOpenAuthorProfile;
  final VoidCallback? onDeleteIdea;

  @override
  State<IdeaCard> createState() => _IdeaCardState();
}

class _IdeaCardState extends State<IdeaCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final idea = widget.idea;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isLiked = idea.isLikedBy(widget.currentUserId);
    final isSaved = idea.isBookmarkedBy(widget.currentUserId);
    final isAuthor = idea.authorId == widget.currentUserId;
    final isTeammate = idea.isCollaborator(widget.currentUserId);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Author & Stage header
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: MouseRegion(
                    cursor: widget.onOpenAuthorProfile != null
                        ? SystemMouseCursors.click
                        : MouseCursor.defer,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: widget.onOpenAuthorProfile,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ColabAvatar(
                              name: idea.authorName,
                              accentIndex: idea.authorAccentIndex,
                              radius: 21,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          idea.authorName,
                                          style: textTheme.titleSmall?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (widget.onOpenAuthorProfile !=
                                          null) ...[
                                        const SizedBox(width: 4),
                                        Icon(
                                          Icons.chevron_right_rounded,
                                          size: 16,
                                          color: scheme.primary,
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${idea.authorHeadline} • ${formatTimeAgo(idea.createdAt)}',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                StageBadge(stage: idea.stage),
              ],
            ),
            const SizedBox(height: 14),

            // Domain & Team count eyebrow
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    idea.domain,
                    style: TextStyle(
                      color: scheme.primary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.groups_outlined,
                      size: 15,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${idea.collaboratorIds.length} builder${idea.collaboratorIds.length == 1 ? '' : 's'} active',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Idea Title & Hook
            Text(
              idea.title,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.25,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              idea.hook,
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: scheme.onSurface.withValues(alpha: 0.88),
              ),
            ),
            const SizedBox(height: 6),

            // Expandable pitch body
            InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              borderRadius: BorderRadius.circular(6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    idea.description,
                    maxLines: _expanded ? null : 3,
                    overflow: _expanded ? TextOverflow.visible : TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                  if (idea.description.length > 130)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        _expanded ? 'Show less' : 'Read full pitch',
                        style: TextStyle(
                          color: scheme.primary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Open Roles Needed
            if (idea.neededRoles.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                'LOOKING FOR',
                style: textTheme.labelSmall?.copyWith(
                  letterSpacing: 0.7,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 7),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: idea.neededRoles
                    .map(
                      (role) => RoleChip(
                        label: role,
                        highlighted: true,
                        icon: Icons.person_search_rounded,
                      ),
                    )
                    .toList(),
              ),
            ],

            if (idea.tags.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: idea.tags
                    .map(
                      (tag) => Text(
                        '#$tag',
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.primary.withValues(alpha: 0.85),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],

            const SizedBox(height: 14),
            const Divider(),
            const SizedBox(height: 8),

            // Action bar
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ActionPill(
                        icon: isLiked
                            ? Icons.local_fire_department_rounded
                            : Icons.local_fire_department_outlined,
                        label: '${idea.likedBy.length}',
                        active: isLiked,
                        activeColor: ColabTheme.rose,
                        onTap: widget.onToggleLike,
                      ),
                      const SizedBox(width: 4),
                      _ActionPill(
                        icon: Icons.chat_bubble_outline_rounded,
                        label: '${idea.commentCount}',
                        onTap: widget.onOpenComments,
                      ),
                      const SizedBox(width: 2),
                      IconButton(
                        tooltip: isSaved ? 'Remove bookmark' : 'Save idea',
                        visualDensity: VisualDensity.compact,
                        onPressed: widget.onToggleBookmark,
                        icon: Icon(
                          isSaved
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          color: isSaved
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                          size: 21,
                        ),
                      ),
                    ],
                  ),
                  if (isAuthor)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const RoleChip(
                          label: 'Your Pitch',
                          icon: Icons.edit_note_rounded,
                        ),
                        if (widget.onDeleteIdea != null) ...[
                          const SizedBox(width: 4),
                          IconButton(
                            tooltip: 'Delete pitch',
                            visualDensity: VisualDensity.compact,
                            onPressed: widget.onDeleteIdea,
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              color: scheme.error,
                              size: 20,
                            ),
                          ),
                        ],
                      ],
                    )
                  else if (isTeammate)
                    const RoleChip(
                      label: 'Teammate',
                      highlighted: true,
                      icon: Icons.check_circle_outline_rounded,
                    )
                  else if (widget.hasRequestedCollab)
                    const RoleChip(
                      label: 'Requested',
                      icon: Icons.hourglass_top_rounded,
                    )
                  else
                    FilledButton.tonalIcon(
                      onPressed: widget.onRequestCollab,
                      icon: const Icon(Icons.handshake_outlined, size: 17),
                      label: const Text('Collab'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.activeColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final Color? activeColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = active ? (activeColor ?? scheme.primary) : scheme.onSurfaceVariant;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: active ? color.withValues(alpha: 0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 19, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
