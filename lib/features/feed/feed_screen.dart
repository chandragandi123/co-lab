import 'package:material_ui/material_ui.dart';

import '../../core/utils/confirm_delete_pitch.dart';
import '../../models/collab_request.dart';
import '../../models/idea_post.dart';
import '../../models/student_profile.dart';
import '../../repositories/colab_scope.dart';
import '../profile/profile_screen.dart';
import 'widgets/collab_request_dialog.dart';
import 'widgets/comments_sheet.dart';
import 'widgets/idea_card.dart';

/// Real-time idea discovery feed with domain/stage filtering and instant search.
class FeedScreen extends StatefulWidget {
  const FeedScreen({
    super.key,
    required this.currentUser,
    required this.onPitchIdea,
  });

  final StudentProfile currentUser;
  final VoidCallback onPitchIdea;

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final _searchController = TextEditingController();
  String _selectedDomain = 'All';
  bool _sortTrending = false;

  static const List<String> _filters = [
    'All',
    'Campus Life',
    'EdTech & AI',
    'Sustainability',
    'Developer Tools',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<IdeaPost> _applyFilters(List<IdeaPost> source) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = source.where((idea) {
      final domainMatches =
          _selectedDomain == 'All' || idea.domain == _selectedDomain;
      if (!domainMatches) return false;
      if (query.isEmpty) return true;
      return idea.title.toLowerCase().contains(query) ||
          idea.hook.toLowerCase().contains(query) ||
          idea.authorName.toLowerCase().contains(query) ||
          idea.neededRoles.any((r) => r.toLowerCase().contains(query)) ||
          idea.tags.any((t) => t.toLowerCase().contains(query));
    }).toList();

    if (_sortTrending) {
      filtered.sort(
        (a, b) => (b.likedBy.length + b.commentCount)
            .compareTo(a.likedBy.length + a.commentCount),
      );
    }
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final scope = ColabScope.of(context);
    final ideaRepo = scope.ideaRepository;
    final scheme = Theme.of(context).colorScheme;

    return StreamBuilder<List<StudentProfile>>(
      stream: scope.authRepository.watchBuilders(),
      builder: (context, builderSnapshot) {
        final builderById = {
          for (final b in (builderSnapshot.data ?? const <StudentProfile>[]))
            b.uid: b,
        };

        return StreamBuilder<List<CollabRequest>>(
      stream: ideaRepo.watchRequestsForUser(widget.currentUser.uid),
      builder: (context, reqSnapshot) {
        final requestedIdeaIds = (reqSnapshot.data ?? const [])
            .where((r) => r.senderId == widget.currentUser.uid && !r.isInvite)
            .map((r) => r.ideaId)
            .toSet();

        return StreamBuilder<List<IdeaPost>>(
          stream: ideaRepo.watchIdeas(),
          builder: (context, ideaSnapshot) {
            final allIdeas = ideaSnapshot.data ?? const [];
            final visibleIdeas = _applyFilters(allIdeas);

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 740),
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Quick pitch prompt banner (LinkedIn "Start a post" inspired)
                            Card(
                              child: InkWell(
                                onTap: widget.onPitchIdea,
                                borderRadius: BorderRadius.circular(16),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 14,
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        backgroundColor:
                                            scheme.primary.withValues(alpha: 0.12),
                                        child: Icon(
                                          Icons.lightbulb_outline_rounded,
                                          color: scheme.primary,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          'Got a campus problem worth solving? Pitch an idea...',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.copyWith(
                                                color: scheme.onSurfaceVariant,
                                                fontWeight: FontWeight.w500,
                                              ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      FilledButton(
                                        onPressed: widget.onPitchIdea,
                                        style: FilledButton.styleFrom(
                                          backgroundColor: Colors.red,
                                          foregroundColor: Colors.white,
                                        ),
                                        child: const Text('Pitch'),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Search & Trending toggle
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _searchController,
                                    onChanged: (_) => setState(() {}),
                                    decoration: InputDecoration(
                                      hintText: 'Search ideas, roles (e.g. Flutter), tags...',
                                      prefixIcon: const Icon(Icons.search_rounded),
                                      suffixIcon: _searchController.text.isNotEmpty
                                          ? IconButton(
                                              onPressed: () {
                                                _searchController.clear();
                                                setState(() {});
                                              },
                                              icon: const Icon(Icons.close_rounded),
                                            )
                                          : null,
                                      isDense: true,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                FilterChip(
                                  avatar: Icon(
                                    Icons.trending_up_rounded,
                                    size: 17,
                                    color: _sortTrending
                                        ? scheme.primary
                                        : scheme.onSurfaceVariant,
                                  ),
                                  label: const Text('Top'),
                                  selected: _sortTrending,
                                  onSelected: (v) =>
                                      setState(() => _sortTrending = v),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            // Domain filter pills
                            SizedBox(
                              height: 38,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: _filters.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (context, index) {
                                  final filter = _filters[index];
                                  return ChoiceChip(
                                    label: Text(filter),
                                    selected: _selectedDomain == filter,
                                    onSelected: (_) =>
                                        setState(() => _selectedDomain = filter),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (ideaSnapshot.connectionState == ConnectionState.waiting &&
                        allIdeas.isEmpty)
                      const SliverFillRemaining(
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (visibleIdeas.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.travel_explore_rounded,
                                  size: 48,
                                  color: scheme.onSurfaceVariant,
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'No matching ideas yet',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Try clearing filters or pitch the first spark in this domain.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: scheme.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                        sliver: SliverList.separated(
                          itemCount: visibleIdeas.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final idea = visibleIdeas[index];
                            final authorProfile = builderById[idea.authorId] ??
                                StudentProfile(
                                  uid: idea.authorId,
                                  name: idea.authorName,
                                  email: '',
                                  college: 'Campus',
                                  major: idea.authorHeadline,
                                  gradYear: '27',
                                  bio: '',
                                  skills: const [],
                                  openToCollab: true,
                                  accentIndex: idea.authorAccentIndex,
                                );
                            return IdeaCard(
                              idea: idea,
                              currentUserId: widget.currentUser.uid,
                              hasRequestedCollab:
                                  requestedIdeaIds.contains(idea.id),
                              onOpenAuthorProfile: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => ProfileScreen(
                                      currentUser: widget.currentUser,
                                      viewedUser: authorProfile,
                                    ),
                                  ),
                                );
                              },
                              onToggleLike: () => ideaRepo.toggleLike(
                                ideaId: idea.id,
                                uid: widget.currentUser.uid,
                              ),
                              onDeleteIdea: idea.authorId == widget.currentUser.uid
                                  ? () => confirmAndDeletePitch(context, idea)
                                  : null,
                              onToggleBookmark: () => ideaRepo.toggleBookmark(
                                ideaId: idea.id,
                                uid: widget.currentUser.uid,
                              ),
                              onOpenComments: () {
                                showModalBottomSheet<void>(
                                  context: context,
                                  isScrollControlled: true,
                                  builder: (_) => CommentsSheet(
                                    idea: idea,
                                    currentUser: widget.currentUser,
                                  ),
                                );
                              },
                              onRequestCollab: () async {
                                final sent = await showDialog<bool>(
                                  context: context,
                                  builder: (_) => CollabRequestDialog(
                                    idea: idea,
                                    currentUser: widget.currentUser,
                                  ),
                                );
                                if (sent == true && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Collaboration request sent to ${idea.authorName}',
                                      ),
                                    ),
                                  );
                                }
                              },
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
