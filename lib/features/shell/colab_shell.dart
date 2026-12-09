import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/colab_theme.dart';
import '../../core/widgets/unread_count_badge.dart';
import '../../models/chat_message.dart';
import '../../models/collab_request.dart';
import '../../models/student_profile.dart';
import '../../repositories/colab_scope.dart';
import '../builders/builders_screen.dart';
import '../chat/chat_screen.dart';
import '../chat/chat_thread_screen.dart';
import '../feed/compose_idea_sheet.dart';
import '../feed/feed_screen.dart';
import '../freshers/fresher_hub_screen.dart';
import '../launchpad/launchpad_screen.dart';
import '../pixel_wall/pixel_wall_screen.dart';
import '../profile/profile_screen.dart';

/// Adaptive Material 3 navigation shell for mobile, tablet, and desktop.
class ColabShell extends StatefulWidget {
  const ColabShell({super.key, required this.currentUser});

  final StudentProfile currentUser;

  @override
  State<ColabShell> createState() => _ColabShellState();
}

class _ColabShellState extends State<ColabShell> {
  int _selectedIndex = 0;
  StreamSubscription<List<ChatThread>>? _chatSub;
  String? _subscribedUid;
  List<ChatThread> _chatThreads = const [];
  final Map<String, DateTime> _seenThreadUpdates = {};
  bool _chatSeeded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ensureChatListener();
  }

  @override
  void didUpdateWidget(covariant ColabShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentUser.uid != widget.currentUser.uid) {
      _ensureChatListener();
    }
  }

  void _ensureChatListener() {
    final uid = widget.currentUser.uid;
    if (_subscribedUid == uid && _chatSub != null) return;
    _chatSub?.cancel();
    _subscribedUid = uid;
    _chatThreads = const [];
    _seenThreadUpdates.clear();
    _chatSeeded = false;

    final scope = ColabScope.of(context);
    _chatSub = scope.chatRepository.watchThreadsForUser(uid).listen(
      (threads) {
        if (!mounted) return;
        setState(() => _chatThreads = threads);
        if (!_chatSeeded) {
          for (final t in threads) {
            _seenThreadUpdates[t.id] = t.updatedAt;
          }
          _chatSeeded = true;
          return;
        }

        ChatThread? newestIncoming;
        for (final t in threads) {
          final prevAt = _seenThreadUpdates[t.id];
          final isNewer = prevAt == null || t.updatedAt.isAfter(prevAt);
          _seenThreadUpdates[t.id] = t.updatedAt;
          if (isNewer &&
              t.lastSenderId != uid &&
              t.unreadCountFor(uid) > 0 &&
              (newestIncoming == null ||
                  t.updatedAt.isAfter(newestIncoming.updatedAt))) {
            newestIncoming = t;
          }
        }

        final incoming = newestIncoming;
        final isShellVisible = ModalRoute.of(context)?.isCurrent ?? true;
        if (incoming != null && isShellVisible) {
          final peerId = incoming.peerIdFor(uid);
          final peer = StudentProfile(
            uid: peerId,
            name: incoming.peerNameFor(uid),
            email: '',
            college: 'Campus',
            major: incoming.peerHeadlineFor(uid),
            gradYear: '27',
            bio: '',
            skills: const [],
            openToCollab: true,
            accentIndex: incoming.peerAccentFor(uid),
          );
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 3),
                content: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFFEF4444),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${peer.name}: ${incoming.lastMessage}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                action: SnackBarAction(
                  label: 'Open',
                  onPressed: () {
                    if (!mounted) return;
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ChatThreadScreen(
                          currentUser: widget.currentUser,
                          peer: peer,
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
        }
      },
      onError: (Object error, StackTrace stack) {
        debugPrint('Chat thread listener error: $error');
      },
    );
  }

  @override
  void dispose() {
    _chatSub?.cancel();
    super.dispose();
  }

  Future<void> _openComposer({StarterBlueprint? blueprint}) async {
    final published = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ComposeIdeaSheet(
        currentUser: widget.currentUser,
        initialTitle: blueprint?.title,
        initialHook: blueprint?.hook,
        initialDescription: blueprint?.description,
        initialDomain: blueprint?.domain,
        initialRoles: blueprint?.roles,
        initialTags: blueprint?.tags,
      ),
    );
    if (published == true && mounted) {
      setState(() => _selectedIndex = 0);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Idea published to campus feed!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = ColabScope.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 820;
    final isCompactMobile = width < 430;

    final unreadMessagesCount = _chatThreads.fold<int>(
      0,
      (sum, t) => sum + t.unreadCountFor(widget.currentUser.uid),
    );

    return StreamBuilder<List<CollabRequest>>(
      stream: scope.ideaRepository.watchRequestsForUser(widget.currentUser.uid),
      builder: (context, reqSnapshot) {
        final pendingIncoming = (reqSnapshot.data ?? const [])
            .where(
              (r) =>
                  r.receiverId == widget.currentUser.uid &&
                  r.status == CollabRequestStatus.pending,
            )
            .length;

        final pages = [
          FeedScreen(
            currentUser: widget.currentUser,
            onPitchIdea: _openComposer,
          ),
          LaunchpadScreen(
            currentUser: widget.currentUser,
            onPitchIdea: _openComposer,
          ),
          BuildersScreen(currentUser: widget.currentUser),
          FresherHubScreen(
            currentUser: widget.currentUser,
            onUseBlueprint: (bp) => _openComposer(blueprint: bp),
          ),
          ProfileScreen(currentUser: widget.currentUser),
        ];

        final destinations = [
          const NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore_rounded),
            label: 'Feed',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: pendingIncoming > 0,
              label: Text('$pendingIncoming'),
              child: const Icon(Icons.rocket_launch_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: pendingIncoming > 0,
              label: Text('$pendingIncoming'),
              child: const Icon(Icons.rocket_launch_rounded),
            ),
            label: 'Launchpad',
          ),
          const NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups_rounded),
            label: 'Builders',
          ),
          const NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school_rounded),
            label: 'Freshers',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ];

        return Scaffold(
          appBar: AppBar(
            titleSpacing: isCompactMobile ? 12 : null,
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: isCompactMobile ? 28 : 30,
                  height: isCompactMobile ? 28 : 30,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(9),
                    gradient: const LinearGradient(
                      colors: [ColabTheme.indigo, ColabTheme.teal],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Icon(
                    Icons.hub_rounded,
                    color: Colors.white,
                    size: isCompactMobile ? 16 : 17,
                  ),
                ),
                SizedBox(width: isCompactMobile ? 8 : 10),
                Flexible(
                  child: Text(
                    'CO-LAB',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: isCompactMobile
                        ? const TextStyle(fontSize: 18)
                        : null,
                  ),
                ),
              ],
            ),
            actions: [
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'Messages / Chat',
                visualDensity: isCompactMobile ? VisualDensity.compact : null,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ChatScreen(
                      currentUser: widget.currentUser,
                    ),
                  ),
                ),
                icon: UnreadCountBadge(
                  count: unreadMessagesCount,
                  child: const Icon(Icons.forum_outlined),
                ),
              ),
              Padding(
                padding: EdgeInsets.only(right: isCompactMobile ? 2 : 6),
                child: isWide
                    ? OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => PixelWallScreen(
                              currentUser: widget.currentUser,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.grid_view_rounded, size: 17),
                        label: const Text('Pixel Wall'),
                      )
                    : IconButton(
                        tooltip: 'Million Pixel Ad Wall',
                        visualDensity:
                            isCompactMobile ? VisualDensity.compact : null,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => PixelWallScreen(
                              currentUser: widget.currentUser,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.grid_view_rounded),
                      ),
              ),
              if (!isWide)
                Padding(
                  padding: EdgeInsets.only(right: isCompactMobile ? 4 : 6),
                  child: FilledButton.tonalIcon(
                    onPressed: _openComposer,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(isCompactMobile ? 'Pitch' : 'New Pitch'),
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.symmetric(
                        horizontal: isCompactMobile ? 10 : 12,
                        vertical: 8,
                      ),
                    ),
                  ),
                ),
              IconButton(
                tooltip: scope.isDarkMode ? 'Light mode' : 'Dark mode',
                visualDensity: isCompactMobile ? VisualDensity.compact : null,
                onPressed: scope.toggleThemeMode,
                icon: Icon(
                  scope.isDarkMode
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                ),
              ),
              SizedBox(width: isCompactMobile ? 2 : 4),
            ],
          ),
          body: Row(
            children: [
              if (isWide)
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (i) => setState(() => _selectedIndex = i),
                  labelType: NavigationRailLabelType.all,
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: FloatingActionButton.extended(
                      onPressed: _openComposer,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Pitch'),
                    ),
                  ),
                  destinations: [
                    const NavigationRailDestination(
                      icon: Icon(Icons.explore_outlined),
                      selectedIcon: Icon(Icons.explore_rounded),
                      label: Text('Feed'),
                    ),
                    NavigationRailDestination(
                      icon: Badge(
                        isLabelVisible: pendingIncoming > 0,
                        label: Text('$pendingIncoming'),
                        child: const Icon(Icons.rocket_launch_outlined),
                      ),
                      selectedIcon: Badge(
                        isLabelVisible: pendingIncoming > 0,
                        label: Text('$pendingIncoming'),
                        child: const Icon(Icons.rocket_launch_rounded),
                      ),
                      label: const Text('Launchpad'),
                    ),
                    const NavigationRailDestination(
                      icon: Icon(Icons.groups_outlined),
                      selectedIcon: Icon(Icons.groups_rounded),
                      label: Text('Builders'),
                    ),
                    const NavigationRailDestination(
                      icon: Icon(Icons.school_outlined),
                      selectedIcon: Icon(Icons.school_rounded),
                      label: Text('Freshers'),
                    ),
                    const NavigationRailDestination(
                      icon: Icon(Icons.person_outline_rounded),
                      selectedIcon: Icon(Icons.person_rounded),
                      label: Text('Profile'),
                    ),
                  ],
                ),
              if (isWide) const VerticalDivider(),
              Expanded(child: pages[_selectedIndex]),
            ],
          ),
          bottomNavigationBar: isWide
              ? null
              : NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (i) => setState(() => _selectedIndex = i),
                  destinations: destinations,
                ),
        );
      },
    );
  }
}
