import 'package:material_ui/material_ui.dart';

import '../../core/theme/colab_theme.dart';
import '../../models/idea_post.dart';
import '../../models/student_profile.dart';
import '../../repositories/colab_scope.dart';
import 'animated_agent_face.dart';
import 'colab_ai_service.dart';

class _ChatMessage {
  const _ChatMessage({required this.fromAgent, required this.text});
  final bool fromAgent;
  final String text;
}

/// Persistent, draggable AI Agent ("Nova") visible across every screen and route.
///
/// Anchors to the bottom-right corner by default and can be dragged freely
/// up, sideways, and down anywhere inside the viewport.
class ColabAiOverlay extends StatefulWidget {
  const ColabAiOverlay({super.key});

  @override
  State<ColabAiOverlay> createState() => _ColabAiOverlayState();
}

class _ColabAiOverlayState extends State<ColabAiOverlay> {
  static const double _bubbleWidth = 64;
  static const double _bubbleHeight = 72;
  static const double _margin = 16;

  Offset? _position;
  bool _isDragging = false;
  bool _isOpen = false;
  AgentMood _mood = AgentMood.idle;

  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [
    const _ChatMessage(
      fromAgent: true,
      text:
          'Hi! I\'m Nova, your CO-LAB AI co-pilot. Drag me anywhere on screen or tap a prompt below!',
    ),
  ];

  static const List<String> _quickPrompts = [
    'Match me to ideas',
    'Fresher guide',
    'Find teammates',
    'Pitch tips',
    'What\'s trending?',
  ];

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Offset _clampPosition(Offset desired, Size viewport) {
    final maxX = (viewport.width - _bubbleWidth - _margin).clamp(_margin, double.infinity);
    final maxY = (viewport.height - _bubbleHeight - _margin).clamp(_margin, double.infinity);
    return Offset(
      desired.dx.clamp(_margin, maxX),
      desired.dy.clamp(_margin, maxY),
    );
  }

  Future<void> _sendPrompt(
    String rawText, {
    required StudentProfile? user,
    required List<IdeaPost> ideas,
    required List<StudentProfile> builders,
  }) async {
    final text = rawText.trim();
    if (text.isEmpty) return;

    _inputController.clear();
    setState(() {
      _messages.add(_ChatMessage(fromAgent: false, text: text));
      _mood = AgentMood.thinking;
    });
    _scrollToBottom();

    await Future<void>.delayed(const Duration(milliseconds: 260));
    if (!mounted) return;

    final reply = ColabAiService.generateReply(
      prompt: text,
      user: user,
      ideas: ideas,
      builders: builders,
    );

    setState(() {
      _messages.add(_ChatMessage(fromAgent: true, text: reply));
      _mood = AgentMood.happy;
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final scope = ColabScope.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = Size(constraints.maxWidth, constraints.maxHeight);

        return StreamBuilder<StudentProfile?>(
          initialData: scope.authRepository.currentUser,
          stream: scope.authRepository.authStateChanges(),
          builder: (context, userSnap) {
            final user = userSnap.data;
            final hasBottomNav = user != null && viewport.width < 820;
            final defaultBottom = hasBottomNav ? 92.0 : _margin;
            final defaultPos = Offset(
              viewport.width - _bubbleWidth - _margin,
              viewport.height - _bubbleHeight - defaultBottom,
            );
            final currentPos = _clampPosition(_position ?? defaultPos, viewport);

            if (user == null) {
              return _buildOverlayStack(
                context,
                viewport: viewport,
                currentPos: currentPos,
                user: null,
                ideas: const [],
                builders: const [],
              );
            }

            return StreamBuilder<List<IdeaPost>>(
              stream: scope.ideaRepository.watchIdeas(),
              builder: (context, ideaSnap) {
                return StreamBuilder<List<StudentProfile>>(
                  stream: scope.authRepository.watchBuilders(),
                  builder: (context, builderSnap) {
                    return _buildOverlayStack(
                      context,
                      viewport: viewport,
                      currentPos: currentPos,
                      user: user,
                      ideas: ideaSnap.data ?? const [],
                      builders: builderSnap.data ?? const [],
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildOverlayStack(
    BuildContext context, {
    required Size viewport,
    required Offset currentPos,
    required StudentProfile? user,
    required List<IdeaPost> ideas,
    required List<StudentProfile> builders,
  }) {
    return Stack(
      children: [
        if (_isOpen)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => setState(() {
                _isOpen = false;
                _mood = AgentMood.idle;
              }),
              child: const SizedBox.expand(),
            ),
          ),
        if (_isOpen)
          _buildChatPanel(
            context,
            viewport: viewport,
            anchor: currentPos,
            user: user,
            ideas: ideas,
            builders: builders,
          ),
        Positioned(
          left: currentPos.dx,
          top: currentPos.dy,
          child: GestureDetector(
            key: const Key('colab_ai_agent_fab'),
            onPanStart: (_) => setState(() {
              _isDragging = true;
              _mood = AgentMood.listening;
            }),
            onPanUpdate: (details) {
              setState(() {
                final defaultPos = Offset(
                  viewport.width - _bubbleWidth - _margin,
                  viewport.height -
                      _bubbleHeight -
                      ((user != null && viewport.width < 820) ? 92.0 : _margin),
                );
                final next = (_position ?? defaultPos) + details.delta;
                _position = _clampPosition(next, viewport);
              });
            },
            onPanEnd: (_) => setState(() {
              _isDragging = false;
              _mood = _isOpen ? AgentMood.happy : AgentMood.idle;
            }),
            onTap: () {
              setState(() {
                _isOpen = !_isOpen;
                _mood = _isOpen ? AgentMood.happy : AgentMood.idle;
              });
            },
            child: Semantics(
              button: true,
              label: 'CO-LAB AI Agent Nova',
              child: AnimatedAgentFace(
                size: _bubbleWidth,
                mood: _mood,
                isDragging: _isDragging,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChatPanel(
    BuildContext context, {
    required Size viewport,
    required Offset anchor,
    required StudentProfile? user,
    required List<IdeaPost> ideas,
    required List<StudentProfile> builders,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final panelWidth = (viewport.width - 24).clamp(260.0, 340.0);
    final panelHeight = (viewport.height - 130).clamp(260.0, 390.0);

    // Position the panel cleanly near the agent without leaving the viewport.
    final preferLeft = (anchor.dx + _bubbleWidth) > panelWidth + 12
        ? anchor.dx + _bubbleWidth - panelWidth
        : _margin;
    final left = preferLeft.clamp(12.0, (viewport.width - panelWidth - 12).clamp(12.0, double.infinity));

    final showAbove = anchor.dy > panelHeight + 24;
    final desiredTop = showAbove
        ? anchor.dy - panelHeight - 10
        : anchor.dy + _bubbleHeight + 10;
    final top = desiredTop.clamp(16.0, (viewport.height - panelHeight - 16).clamp(16.0, double.infinity));

    return Positioned(
      left: left,
      top: top,
      width: panelWidth,
      height: panelHeight,
      child: Material(
        elevation: 10,
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: Overlay(
          initialEntries: [
            OverlayEntry(
              builder: (overlayContext) => Column(
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [ColabTheme.indigo, ColabTheme.teal],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Row(
                      children: [
                        const AnimatedAgentFace(
                          size: 32,
                          mood: AgentMood.happy,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Nova • CO-LAB AI',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                ),
                              ),
                              Text(
                                'Drag avatar anywhere • Ask anything',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => setState(() {
                            _isOpen = false;
                            _mood = AgentMood.idle;
                          }),
                          icon: const Icon(Icons.close_rounded, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.separated(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(12),
                      itemCount: _messages.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final msg = _messages[index];
                        return Align(
                          alignment: msg.fromAgent
                              ? Alignment.centerLeft
                              : Alignment.centerRight,
                          child: Container(
                            constraints: BoxConstraints(maxWidth: panelWidth * 0.8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: msg.fromAgent
                                  ? scheme.surfaceContainerHighest.withValues(alpha: 0.65)
                                  : scheme.primary,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              msg.text,
                              style: TextStyle(
                                color: msg.fromAgent ? scheme.onSurface : Colors.white,
                                fontSize: 12.5,
                                height: 1.38,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      scrollDirection: Axis.horizontal,
                      itemCount: _quickPrompts.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 6),
                      itemBuilder: (context, index) {
                        final prompt = _quickPrompts[index];
                        return ActionChip(
                          label: Text(
                            prompt,
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _sendPrompt(
                            prompt,
                            user: user,
                            ideas: ideas,
                            builders: builders,
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _inputController,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (v) => _sendPrompt(
                              v,
                              user: user,
                              ideas: ideas,
                              builders: builders,
                            ),
                            decoration: const InputDecoration(
                              hintText: 'Ask Nova about ideas or teams...',
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton.filled(
                          onPressed: () => _sendPrompt(
                            _inputController.text,
                            user: user,
                            ideas: ideas,
                            builders: builders,
                          ),
                          icon: const Icon(Icons.send_rounded, size: 18),
                        ),
                      ],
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
