import 'package:material_ui/material_ui.dart';

import '../theme/colab_theme.dart';

/// Styled tag/role pill used across idea cards and builder profiles.
class RoleChip extends StatelessWidget {
  const RoleChip({
    super.key,
    required this.label,
    this.highlighted = false,
    this.icon,
  });

  final String label;
  final bool highlighted;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isLight = theme.brightness == Brightness.light;

    final bg = highlighted
        ? scheme.secondary.withValues(alpha: isLight ? 0.14 : 0.18)
        : (isLight
            ? const Color(0xFFEFF3F8)
            : scheme.surfaceContainerHighest.withValues(alpha: 0.45));
    final fg = highlighted
        ? (isLight ? const Color(0xFF0F766E) : scheme.secondary)
        : (isLight ? ColabTheme.lightInk : scheme.onSurfaceVariant);
    final border = highlighted
        ? scheme.secondary.withValues(alpha: 0.35)
        : (isLight
            ? const Color(0xFFCBD5E1)
            : scheme.outlineVariant.withValues(alpha: 0.55));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
