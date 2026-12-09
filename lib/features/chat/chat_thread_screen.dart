import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/colab_theme.dart';
import '../../core/utils/time_ago.dart';
import '../../core/widgets/colab_avatar.dart';
import '../../models/chat_message.dart';
import '../../models/student_profile.dart';
import '../../repositories/colab_scope.dart';
import '../profile/profile_screen.dart';

/// Real-time 1-on-1 direct message thread between two CO-LAB builders.
class ChatThreadScreen extends StatefulWidget {
  const ChatThreadScreen({
    super.key,
    required this.currentUser,
    required this.peer,
  });

  final StudentProfile currentUser;
  final StudentProfile peer;

  @override
  State<ChatThreadScreen> createState() => _ChatThreadScreenState();
}

class _ChatThreadScreenState extends State<ChatThreadScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  bool _sending = false;
  bool _togglingFollow = false;
  bool _showSentPop = false;
  Timer? _sentPopTimer;
  int _lastMarkedCount = -1;
  String? _latestAnimatedId;

  String get _threadId =>
      ChatThread.threadIdFor(widget.currentUser.uid, widget.peer.uid);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ColabScope.of(context).chatRepository.markThreadRead(
              threadId: _threadId,
              uid: widget.currentUser.uid,
            );
      }
    });
  }

  @override
  void dispose() {
    _sentPopTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _followToUnlock(
    StudentProfile liveUser,
    StudentProfile livePeer,
  ) async {
    if (_togglingFollow) return;
    setState(() => _togglingFollow = true);
    try {
      await ColabScope.of(context).authRepository.toggleFollow(
            currentUid: liveUser.uid,
            targetUid: livePeer.uid,
          );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not follow ${livePeer.name}: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _togglingFollow = false);
    }
  }

  Future<void> _send(StudentProfile liveUser, StudentProfile livePeer) async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);
    try {
      await ColabScope.of(context).chatRepository.sendMessage(
            sender: liveUser,
            peer: livePeer,
            text: text,
          );
      _messageController.clear();
      HapticFeedback.lightImpact();
      _sentPopTimer?.cancel();
      if (mounted) {
        setState(() => _showSentPop = true);
        _sentPopTimer = Timer(const Duration(milliseconds: 1400), () {
          if (mounted) setState(() => _showSentPop = false);
        });
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          );
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not deliver message: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = ColabScope.of(context);
    final chatRepo = scope.chatRepository;
    final scheme = Theme.of(context).colorScheme;

    return StreamBuilder<List<StudentProfile>>(
      stream: scope.authRepository.watchBuilders(),
      builder: (context, builderSnap) {
        final builders = builderSnap.data ?? const <StudentProfile>[];
        final liveUser = builders
                .where((b) => b.uid == widget.currentUser.uid)
                .firstOrNull ??
            widget.currentUser;
        final livePeer =
            builders.where((b) => b.uid == widget.peer.uid).firstOrNull ??
                widget.peer;
        final canChat = liveUser.canChatWith(livePeer);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ProfileScreen(
                  currentUser: liveUser,
                  viewedUser: livePeer,
                ),
              ),
            );
          },
          child: Row(
            children: [
              ColabAvatar(
                name: livePeer.name,
                accentIndex: livePeer.accentIndex,
                radius: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      livePeer.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      livePeer.headline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 740),
          child: Column(
            children: [
              Expanded(
                child: StreamBuilder<List<ChatMessage>>(
                  stream: chatRepo.watchMessages(_threadId),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Unable to load messages: ${snapshot.error}',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: scheme.error),
                          ),
                        ),
                      );
                    }
                    final messages = snapshot.data ?? const [];
                    if (messages.isNotEmpty &&
                        messages.length != _lastMarkedCount) {
                      _lastMarkedCount = messages.length;
                      _latestAnimatedId = messages.last.id;
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) {
                          chatRepo.markThreadRead(
                            threadId: _threadId,
                            uid: liveUser.uid,
                          );
                        }
                      });
                    }
                    if (messages.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ColabAvatar(
                                name: widget.peer.name,
                                accentIndex: widget.peer.accentIndex,
                                radius: 28,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Start chatting with ${widget.peer.name}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Discuss ideas, hackathon roles, or share project links directly.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: scheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: messages.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final msg = messages[index];
                        final isMine = msg.senderId == liveUser.uid;
                        final shouldPop =
                            isMine && msg.id == _latestAnimatedId;
                        final bubble = Align(
                          alignment: isMine
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 420),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: isMine
                                    ? scheme.primary
                                    : scheme.surfaceContainerHighest
                                        .withValues(alpha: 0.6),
                                boxShadow: isMine
                                    ? [
                                        BoxShadow(
                                          color: scheme.primary
                                              .withValues(alpha: 0.22),
                                          blurRadius: 10,
                                          offset: const Offset(0, 3),
                                        ),
                                      ]
                                    : null,
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(16),
                                  topRight: const Radius.circular(16),
                                  bottomLeft:
                                      Radius.circular(isMine ? 16 : 4),
                                  bottomRight:
                                      Radius.circular(isMine ? 4 : 16),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: isMine
                                    ? CrossAxisAlignment.end
                                    : CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    msg.text,
                                    style: TextStyle(
                                      color: isMine
                                          ? Colors.white
                                          : scheme.onSurface,
                                      height: 1.38,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        formatTimeAgo(msg.createdAt),
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          color: isMine
                                              ? Colors.white70
                                              : scheme.onSurfaceVariant,
                                        ),
                                      ),
                                      if (isMine) ...[
                                        const SizedBox(width: 4),
                                        const Icon(
                                          Icons.done_all_rounded,
                                          size: 13,
                                          color: Colors.white70,
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );

                        if (!shouldPop) return bubble;
                        return TweenAnimationBuilder<double>(
                          key: ValueKey('pop_${msg.id}'),
                          tween: Tween<double>(begin: 0.88, end: 1.0),
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutBack,
                          builder: (context, scale, child) => Transform.scale(
                            scale: scale,
                            alignment: Alignment.centerRight,
                            child: child,
                          ),
                          child: bubble,
                        );
                      },
                    );
                  },
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, anim) => ScaleTransition(
                  scale: anim,
                  child: FadeTransition(opacity: anim, child: child),
                ),
                child: _showSentPop
                    ? Padding(
                        key: const ValueKey('sent_pop'),
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: ColabTheme.teal.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: ColabTheme.teal.withValues(alpha: 0.35),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                size: 15,
                                color: ColabTheme.teal,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Sent',
                                style: TextStyle(
                                  color: ColabTheme.teal,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              const Divider(),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                  child: canChat
                      ? Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _messageController,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _send(liveUser, livePeer),
                                decoration: InputDecoration(
                                  hintText: 'Message ${livePeer.name}...',
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filled(
                              onPressed: _sending
                                  ? null
                                  : () => _send(liveUser, livePeer),
                              icon: const Icon(Icons.send_rounded, size: 19),
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Follow ${livePeer.name.split(' ').first} to unlock direct chat.',
                                style: TextStyle(
                                  color: scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            FilledButton.icon(
                              onPressed: _togglingFollow
                                  ? null
                                  : () => _followToUnlock(liveUser, livePeer),
                              icon: const Icon(
                                Icons.person_add_outlined,
                                size: 17,
                              ),
                              label: const Text('Follow to Chat'),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
      },
    );
  }
}
