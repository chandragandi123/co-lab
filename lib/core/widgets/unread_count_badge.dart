import 'package:material_ui/material_ui.dart';

/// Circular red notification badge with bold white count and pop animation,
/// placed on the top-left corner by default to match LinkedIn-style chat pop.
class UnreadCountBadge extends StatelessWidget {
  const UnreadCountBadge({
    super.key,
    required this.count,
    required this.child,
    this.top = -6,
    this.left,
    this.right,
  });

  final int count;
  final Widget child;
  final double top;
  final double? left;
  final double? right;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return child;
    final label = count > 99 ? '99+' : '$count';
    final resolvedLeft = (left == null && right == null) ? -7.0 : left;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: top,
          left: resolvedLeft,
          right: right,
          child: IgnorePointer(
            child: TweenAnimationBuilder<double>(
              key: ValueKey(count),
              tween: Tween<double>(begin: 0.35, end: 1.0),
              duration: const Duration(milliseconds: 420),
              curve: Curves.elasticOut,
              builder: (context, scale, badge) => Transform.scale(
                scale: scale,
                child: badge,
              ),
              child: Container(
                constraints: const BoxConstraints(minWidth: 19, minHeight: 19),
                padding: EdgeInsets.symmetric(
                  horizontal: count > 9 ? 5 : 4,
                  vertical: 1,
                ),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFEA384C),
                  shape: count > 9 ? BoxShape.rectangle : BoxShape.circle,
                  borderRadius: count > 9 ? BorderRadius.circular(10) : null,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFEA384C).withValues(alpha: 0.38),
                      blurRadius: 5,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    height: 1.1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
