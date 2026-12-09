import 'package:material_ui/material_ui.dart';

/// Deterministic gradient avatar with optional campus verification badge.
class ColabAvatar extends StatelessWidget {
  const ColabAvatar({
    super.key,
    required this.name,
    this.accentIndex = 0,
    this.radius = 22,
    this.verified = true,
  });

  final String name;
  final int accentIndex;
  final double radius;
  final bool verified;

  static const List<List<Color>> _palettes = [
    [Color(0xFF4F46E5), Color(0xFF06B6D4)],
    [Color(0xFF0D9488), Color(0xFF3B82F6)],
    [Color(0xFFD97706), Color(0xFFE11D48)],
    [Color(0xFF7C3AED), Color(0xFFEC4899)],
    [Color(0xFF0284C7), Color(0xFF10B981)],
  ];

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final palette = _palettes[accentIndex.abs() % _palettes.length];
    final size = radius * 2;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: palette,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              _initials,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: radius * 0.72,
                letterSpacing: -0.3,
              ),
            ),
          ),
          if (verified)
            Positioned(
              right: -1,
              bottom: -1,
              child: Container(
                padding: const EdgeInsets.all(1.5),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.verified_rounded,
                  size: radius * 0.56,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
