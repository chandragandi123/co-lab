import 'package:material_ui/material_ui.dart';

import '../../models/idea_post.dart';
import '../theme/colab_theme.dart';

/// Compact pill showing the maturity stage of an idea.
class StageBadge extends StatelessWidget {
  const StageBadge({super.key, required this.stage});

  final IdeaStage stage;

  @override
  Widget build(BuildContext context) {
    final (Color color, IconData icon) = switch (stage) {
      IdeaStage.spark => (ColabTheme.amber, Icons.auto_awesome_rounded),
      IdeaStage.prototype => (ColabTheme.sky, Icons.architecture_rounded),
      IdeaStage.mvp => (ColabTheme.indigo, Icons.rocket_launch_rounded),
      IdeaStage.launched => (ColabTheme.teal, Icons.verified_outlined),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            stage.label,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}
