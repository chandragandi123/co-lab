import 'package:material_ui/material_ui.dart';

import '../../../models/pixel_block.dart';

/// Shared visual palette, icons, and tile renderer for Pixel Wall blocks.
class PixelBrandTokens {
  PixelBrandTokens._();

  static const List<Color> palette = [
    Color(0xFF4F46E5),
    Color(0xFF0D9488),
    Color(0xFFD97706),
    Color(0xFFE11D48),
    Color(0xFF059669),
    Color(0xFF0284C7),
    Color(0xFF7C3AED),
    Color(0xFF1E293B),
  ];

  static const List<IconData> icons = [
    Icons.rocket_launch_rounded,
    Icons.auto_awesome_rounded,
    Icons.local_cafe_rounded,
    Icons.bolt_rounded,
    Icons.eco_rounded,
    Icons.cloud_done_rounded,
    Icons.palette_rounded,
    Icons.storefront_rounded,
  ];

  static const List<String> categories = [
    'All',
    'Campus App',
    'AI & SaaS',
    'Local Sponsor',
    'Event',
    'Sustainability',
    'Dev Tools',
    'Campus Club',
  ];

  static IconData iconFor(int index) => icons[index.abs() % icons.length];
}

/// Renders an individual purchased block on the canvas or in a mini preview.
class PixelBlockTile extends StatelessWidget {
  const PixelBlockTile({
    super.key,
    required this.block,
    this.highlighted = false,
    this.onTap,
  });

  final PixelBlock block;
  final bool highlighted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final baseColor = Color(block.colorValue);
    final hasImage = block.imageUrl.trim().isNotEmpty;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                baseColor,
                Color.lerp(baseColor, Colors.black, 0.22)!,
              ],
            ),
            border: Border.all(
              color: highlighted
                  ? Colors.amberAccent
                  : Colors.white.withValues(alpha: 0.7),
              width: highlighted ? 2.2 : 1.0,
            ),
            borderRadius: BorderRadius.circular(3),
            boxShadow: highlighted
                ? [
                    BoxShadow(
                      color: baseColor.withValues(alpha: 0.55),
                      blurRadius: 8,
                    ),
                  ]
                : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (hasImage)
                  Image.network(
                    block.imageUrl.trim(),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _fallbackBody(),
                  )
                else
                  _fallbackBody(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _fallbackBody() {
    final compact = block.width <= 2 || block.height <= 1;
    return Padding(
      padding: const EdgeInsets.all(3),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            PixelBrandTokens.iconFor(block.iconIndex),
            color: Colors.white,
            size: compact ? 13 : 17,
          ),
          if (!compact) ...[
            const SizedBox(height: 2),
            Text(
              block.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
