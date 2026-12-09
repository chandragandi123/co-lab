import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/colab_theme.dart';
import '../../models/idea_post.dart';
import '../../models/pixel_block.dart';
import '../../models/student_profile.dart';
import '../../repositories/colab_scope.dart';
import 'widgets/claim_pixel_dialog.dart';
import 'widgets/pixel_brand_tokens.dart';

/// Spark-earned Pixel Wall canvas where more Sparks unlock larger pixel sizes.
class PixelWallScreen extends StatefulWidget {
  const PixelWallScreen({super.key, this.currentUser});

  final StudentProfile? currentUser;

  @override
  State<PixelWallScreen> createState() => _PixelWallScreenState();
}

class _PixelWallScreenState extends State<PixelWallScreen> {
  static const double _cellSize = 22.0;

  final TransformationController _transformController = TransformationController();
  String _selectedCategory = 'All';
  String? _highlightedBlockId;

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }

  Future<void> _openClaimDialog(
    List<PixelBlock> existing, {
    required int userSparks,
    int initialX = 0,
    int initialY = 0,
  }) async {
    if (widget.currentUser == null) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Sign In Required'),
          content: const Text(
            'Please sign in or create a student account to claim pixel space with your earned Sparks.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Stay Here'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                Navigator.pop(context);
              },
              child: const Text('Go to Sign In'),
            ),
          ],
        ),
      );
      return;
    }

    final claimed = await showDialog<bool>(
      context: context,
      builder: (_) => ClaimPixelDialog(
        existingBlocks: existing,
        currentUser: widget.currentUser!,
        userSparks: userSparks,
        initialX: initialX,
        initialY: initialY,
      ),
    );
    if (claimed == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pixel space claimed and published to the Wall!'),
        ),
      );
    }
  }

  void _inspectBlock(PixelBlock block) {
    setState(() => _highlightedBlockId = block.id);
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        final scheme = Theme.of(sheetContext).colorScheme;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 56,
                    height: 56,
                    child: PixelBlockTile(block: block),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          block.title,
                          style: Theme.of(sheetContext)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${block.category} • By ${block.ownerName}',
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (block.tagline.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  block.tagline,
                  style: const TextStyle(fontSize: 15, height: 1.4),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Chip(
                    avatar: const Icon(Icons.grid_on_rounded, size: 16),
                    label: Text(
                      '(${block.x}, ${block.y}) • ${block.width}×${block.height}',
                    ),
                  ),
                  Chip(
                    avatar: const Icon(Icons.aspect_ratio_rounded, size: 16),
                    label: Text('${block.pixelCount} pixels'),
                  ),
                  Chip(
                    avatar: const Icon(
                      Icons.local_fire_department_outlined,
                      size: 16,
                    ),
                    label: Text('${block.earnedSparks} Sparks tier'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: SelectableText(
                      block.url,
                      style: TextStyle(
                        color: scheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(sheetContext);
                      await Clipboard.setData(ClipboardData(text: block.url));
                      if (sheetContext.mounted) {
                        Navigator.pop(sheetContext);
                        messenger.showSnackBar(
                          SnackBar(content: Text('Copied ${block.url}')),
                        );
                      }
                    },
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Copy Link'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scope = ColabScope.of(context);
    final pixelRepo = scope.pixelRepository;
    final user = widget.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Million Pixel Ad Wall'),
        actions: [
          IconButton(
            tooltip: 'Reset canvas zoom',
            onPressed: () => _transformController.value = Matrix4.identity(),
            icon: const Icon(Icons.center_focus_strong_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: StreamBuilder<List<PixelBlock>>(
        stream: pixelRepo.watchBlocks(),
        builder: (context, blockSnap) {
          final blocks = blockSnap.data ?? const [];
          if (user == null) {
            return _buildBody(context, blocks: blocks, userSparks: 0);
          }
          return StreamBuilder<List<IdeaPost>>(
            stream: scope.ideaRepository.watchIdeas(),
            builder: (context, ideaSnap) {
              final userSparks = (ideaSnap.data ?? const [])
                  .where((i) => i.authorId == user.uid)
                  .fold<int>(0, (sum, idea) => sum + idea.likedBy.length);
              return _buildBody(context, blocks: blocks, userSparks: userSparks);
            },
          );
        },
      ),
    );
  }

  Widget _buildBody(
    BuildContext context, {
    required List<PixelBlock> blocks,
    required int userSparks,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final pixelsClaimed =
        blocks.fold<int>(0, (sum, block) => sum + block.pixelCount);
    final claimedProgress =
        (pixelsClaimed / PixelBlock.totalCanvasPixels).clamp(0.0, 1.0);
    final maxCells = PixelBlock.maxCellsForSparks(userSparks);
    final maxPixels = PixelBlock.maxPixelsForSparks(userSparks);

    final filteredBlocks = _selectedCategory == 'All'
        ? blocks
        : blocks.where((b) => b.category == _selectedCategory).toList();

    const canvasWidth = PixelBlock.gridColumns * _cellSize;
    const canvasHeight = PixelBlock.gridRows * _cellSize;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1020),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Stats, Spark Allowance & Claim CTA Banner
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: ColabTheme.indigo.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  '1,000,000 Pixel Canvas',
                                  style: TextStyle(
                                    color: ColabTheme.indigo,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: ColabTheme.rose.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  widget.currentUser == null
                                      ? 'More Sparks = Bigger Pixels'
                                      : '$userSparks Sparks • Max $maxPixels px ($maxCells cells)',
                                  style: const TextStyle(
                                    color: ColabTheme.rose,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          FilledButton.icon(
                            onPressed: () => _openClaimDialog(
                              blocks,
                              userSparks: userSparks,
                            ),
                            icon: const Icon(
                              Icons.local_fire_department_outlined,
                              size: 18,
                            ),
                            label: const Text('Claim Pixel Space'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '$pixelsClaimed / ${PixelBlock.totalCanvasPixels} pixels claimed',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${blocks.length} active blocks',
                          style: TextStyle(
                            color: scheme.secondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: claimedProgress,
                      minHeight: 7,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Earn more Sparks on your pitches to unlock larger pixel blocks (+3,000 px per Spark). Tap an empty cell to claim or tap any block to inspect.',
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Interactive Zoomable Pixel Canvas
            Card(
              clipBehavior: Clip.antiAlias,
              child: SizedBox(
                height: 430,
                child: InteractiveViewer(
                  transformationController: _transformController,
                  constrained: false,
                  boundaryMargin: const EdgeInsets.all(60),
                  minScale: 0.45,
                  maxScale: 3.5,
                  child: Container(
                    width: canvasWidth,
                    height: canvasHeight,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF0F172A)
                        : const Color(0xFFFAFBFF),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (details) {
                        final col = (details.localPosition.dx / _cellSize)
                            .floor()
                            .clamp(0, PixelBlock.gridColumns - 1);
                        final row = (details.localPosition.dy / _cellSize)
                            .floor()
                            .clamp(0, PixelBlock.gridRows - 1);
                        _openClaimDialog(
                          blocks,
                          userSparks: userSparks,
                          initialX: col,
                          initialY: row,
                        );
                      },
                      child: Stack(
                        children: [
                          CustomPaint(
                            size: const Size(canvasWidth, canvasHeight),
                            painter: _GridPainter(
                              columns: PixelBlock.gridColumns,
                              rows: PixelBlock.gridRows,
                              cellSize: _cellSize,
                              lineColor:
                                  scheme.outlineVariant.withValues(alpha: 0.45),
                            ),
                          ),
                          ...blocks.map((block) {
                            return Positioned(
                              left: block.x * _cellSize,
                              top: block.y * _cellSize,
                              width: block.width * _cellSize,
                              height: block.height * _cellSize,
                              child: PixelBlockTile(
                                block: block,
                                highlighted: _highlightedBlockId == block.id,
                                onTap: () => _inspectBlock(block),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Featured Showcase Directory
            Text(
              'Featured Pixel Showcase',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: PixelBrandTokens.categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final category = PixelBrandTokens.categories[index];
                  return ChoiceChip(
                    label: Text(category),
                    selected: _selectedCategory == category,
                    onSelected: (_) => setState(() => _selectedCategory = category),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: filteredBlocks.map((block) {
                return SizedBox(
                  width: 295,
                  child: Card(
                    child: ListTile(
                      onTap: () => _inspectBlock(block),
                      leading: SizedBox(
                        width: 42,
                        height: 42,
                        child: PixelBlockTile(block: block),
                      ),
                      title: Text(
                        block.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        block.tagline.isEmpty ? block.url : block.tagline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Text(
                        '${block.width}×${block.height}',
                        style: TextStyle(
                          color: scheme.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter({
    required this.columns,
    required this.rows,
    required this.cellSize,
    required this.lineColor,
  });

  final int columns;
  final int rows;
  final double cellSize;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 0.75;

    for (var c = 0; c <= columns; c++) {
      final x = c * cellSize;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var r = 0; r <= rows; r++) {
      final y = r * cellSize;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) {
    return oldDelegate.lineColor != lineColor;
  }
}
