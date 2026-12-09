import 'package:material_ui/material_ui.dart';

import '../../core/utils/time_ago.dart';
import '../../core/widgets/colab_avatar.dart';
import '../../core/widgets/unread_count_badge.dart';
import '../../models/chat_message.dart';
import '../../models/student_profile.dart';
import '../../repositories/colab_scope.dart';
import 'chat_thread_screen.dart';

/// Direct messages inbox and quick builder selector to start a new chat.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.currentUser});

  final StudentProfile currentUser;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openThread(StudentProfile currentUser, StudentProfile peer) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatThreadScreen(
          currentUser: currentUser,
          peer: peer,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scope = ColabScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final query = _searchController.text.trim().toLowerCase();

    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: StreamBuilder<List<StudentProfile>>(
        stream: scope.authRepository.watchBuilders(),
        builder: (context, builderSnap) {
          final allBuilders = builderSnap.data ?? const <StudentProfile>[];
          final liveUser = allBuilders
                  .where((b) => b.uid == widget.currentUser.uid)
                  .firstOrNull ??
              widget.currentUser;
          final builders =
              allBuilders.where((b) => b.uid != liveUser.uid).toList();
          final builderById = {for (final b in builders) b.uid: b};
          final connectedBuilders =
              builders.where(liveUser.canChatWith).toList();

          final filteredBuilders = query.isEmpty
              ? connectedBuilders
              : connectedBuilders
                  .where(
                    (b) =>
                        b.name.toLowerCase().contains(query) ||
                        b.headline.toLowerCase().contains(query),
                  )
                  .toList();

          return StreamBuilder<List<ChatThread>>(
            stream: scope.chatRepository.watchThreadsForUser(
              widget.currentUser.uid,
            ),
            builder: (context, threadSnap) {
              final allThreads = threadSnap.data ?? const <ChatThread>[];
              final unreadByPeer = {
                for (final t in allThreads)
                  t.peerIdFor(liveUser.uid): t.unreadCountFor(liveUser.uid),
              };
              final threads = query.isEmpty
                  ? allThreads
                  : allThreads
                      .where(
                        (t) =>
                            t
                                .peerNameFor(widget.currentUser.uid)
                                .toLowerCase()
                                .contains(query) ||
                            t.lastMessage.toLowerCase().contains(query),
                      )
                      .toList();

              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 740),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Search chats or campus builders...',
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
                      const SizedBox(height: 16),

                      // Quick Start a Chat strip (followed / connected builders)
                      Text(
                        'CONNECTED BUILDERS (${connectedBuilders.length})',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              letterSpacing: 0.7,
                              fontWeight: FontWeight.w800,
                              color: scheme.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 10),
                      if (filteredBuilders.isEmpty)
                        Text(
                          connectedBuilders.isEmpty
                              ? 'Follow builders from pitches or the Builders tab to unlock 1-on-1 chat.'
                              : 'No matching connected builders found.',
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        )
                      else
                        SizedBox(
                          height: 90,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: filteredBuilders.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 12),
                            itemBuilder: (context, index) {
                              final peer = filteredBuilders[index];
                              return InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => _openThread(liveUser, peer),
                                child: SizedBox(
                                  width: 74,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      UnreadCountBadge(
                                        count: unreadByPeer[peer.uid] ?? 0,
                                        top: -3,
                                        right: -3,
                                        child: ColabAvatar(
                                          name: peer.name,
                                          accentIndex: peer.accentIndex,
                                          radius: 23,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        peer.name.split(' ').first,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      const SizedBox(height: 16),

                      Text(
                        'CONVERSATIONS (${threads.length})',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              letterSpacing: 0.7,
                              fontWeight: FontWeight.w800,
                              color: scheme.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 10),
                      if (threads.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.forum_outlined,
                                  size: 40,
                                  color: scheme.onSurfaceVariant,
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'No conversations yet',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Tap any builder above to start chatting directly.',
                                  style: TextStyle(color: scheme.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        ...threads.map((thread) {
                          final peerId =
                              thread.peerIdFor(widget.currentUser.uid);
                          final peer = builderById[peerId] ??
                              StudentProfile(
                                uid: peerId,
                                name: thread.peerNameFor(widget.currentUser.uid),
                                email: '',
                                college: 'Campus',
                                major: 'Builder',
                                gradYear: '27',
                                bio: '',
                                skills: const [],
                                openToCollab: true,
                                accentIndex:
                                    thread.peerAccentFor(widget.currentUser.uid),
                              );
                          final isMine =
                              thread.lastSenderId == liveUser.uid;
                          final unreadCount =
                              thread.unreadCountFor(liveUser.uid);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Card(
                              child: ListTile(
                                onTap: () => _openThread(liveUser, peer),
                                leading: UnreadCountBadge(
                                  count: unreadCount,
                                  top: -3,
                                  right: -3,
                                  child: ColabAvatar(
                                    name: peer.name,
                                    accentIndex: peer.accentIndex,
                                    radius: 22,
                                  ),
                                ),
                                title: Text(
                                  peer.name,
                                  style: TextStyle(
                                    fontWeight: unreadCount > 0
                                        ? FontWeight.w800
                                        : FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  isMine
                                      ? 'You: ${thread.lastMessage}'
                                      : thread.lastMessage,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: unreadCount > 0
                                      ? TextStyle(
                                          color: scheme.onSurface,
                                          fontWeight: FontWeight.w600,
                                        )
                                      : null,
                                ),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      formatTimeAgo(thread.updatedAt),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: unreadCount > 0
                                            ? const Color(0xFFEF4444)
                                            : scheme.onSurfaceVariant,
                                        fontWeight: unreadCount > 0
                                            ? FontWeight.w700
                                            : FontWeight.w400,
                                      ),
                                    ),
                                    if (unreadCount > 0) ...[
                                      const SizedBox(height: 5),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEF4444),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          unreadCount > 99
                                              ? '99+'
                                              : '$unreadCount',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
