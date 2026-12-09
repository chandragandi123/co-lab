import '../../models/idea_post.dart';
import '../../models/student_profile.dart';

/// Generates campus-aware AI co-pilot answers using live repository snapshots.
class ColabAiService {
  const ColabAiService._();

  static String generateReply({
    required String prompt,
    required StudentProfile? user,
    required List<IdeaPost> ideas,
    required List<StudentProfile> builders,
  }) {
    final q = prompt.trim().toLowerCase();

    if (q.contains('match') || q.contains('role') || q.contains('join')) {
      final skills = user?.skills ?? const ['Flutter', 'UI/UX'];
      final matches = ideas.where((idea) {
        return idea.authorId != user?.uid &&
            idea.neededRoles.any(
              (role) => skills.any(
                (s) =>
                    role.toLowerCase().contains(s.toLowerCase()) ||
                    s.toLowerCase().contains(role.toLowerCase().split(' ').first),
              ),
            );
      }).toList();

      if (matches.isEmpty) {
        return ideas.isEmpty
            ? 'There are no open pitches yet — try pitching the first spark using the Pitch button!'
            : 'Top active pitch right now: "${ideas.first.title}" (${ideas.first.stage.label}) looking for ${ideas.first.neededRoles.join(', ')}.';
      }

      final top = matches.take(2).map(
            (m) => '• ${m.title}\n  Needs: ${m.neededRoles.join(', ')}',
          );
      return 'Based on your stack (${skills.join(', ')}), here are strong matches:\n\n${top.join('\n\n')}';
    }

    if (q.contains('team') || q.contains('builder') || q.contains('find')) {
      final available = builders
          .where((b) => b.uid != user?.uid && b.openToCollab)
          .take(3)
          .toList();
      if (available.isEmpty) {
        return 'Open the Builders tab and toggle "Open to Collab" to discover teammates across majors.';
      }
      final lines = available.map(
        (b) => '• ${b.name} (${b.major} \'${b.gradYear}) — ${b.skills.take(3).join(', ')}',
      );
      return 'Available campus builders right now:\n\n${lines.join('\n')}\n\nTip: Open Builders → Invite to Idea to send a direct collaboration invite.';
    }

    if (q.contains('fresher') ||
        q.contains('beginner') ||
        q.contains('starter') ||
        q.contains('resume')) {
      return 'Fresher Starter Path on CO-LAB:\n'
          '1. Open the Freshers tab → Blueprints and tap "Use Blueprint to Pitch" to launch your first weekend build.\n'
          '2. Save fresher-friendly hackathons & fellowships in Opportunities.\n'
          '3. Use Resume Studio to generate an ATS-ready bullet from your project!';
    }

    if (q.contains('pitch') || q.contains('hook') || q.contains('idea')) {
      return 'Winning CO-LAB Pitch Formula:\n'
          '1. Hook (12 words max): Name the campus pain point.\n'
          '2. MVP Scope: What ships in 2 weekends?\n'
          '3. Clear Ask: List 2 concrete roles (e.g., Flutter Dev + UI/UX) so peers know how to jump in.';
    }

    if (q.contains('trend') || q.contains('top') || q.contains('popular')) {
      if (ideas.isEmpty) {
        return 'No ideas in the feed yet—yours could set the first trend!';
      }
      final sorted = [...ideas]
        ..sort((a, b) => (b.likedBy.length + b.commentCount)
            .compareTo(a.likedBy.length + a.commentCount));
      final best = sorted.first;
      return 'Trending on campus: "${best.title}" by ${best.authorName} '
          '(${best.likedBy.length} sparks, ${best.commentCount} comments).';
    }

    final name = user?.name.split(' ').first ?? 'Builder';
    return 'Hey $name! I\'m Nova, your CO-LAB AI co-pilot. '
        'I currently see ${ideas.length} active campus ideas and ${builders.length} builders. '
        'Ask me to match you to open roles, find teammates, spot trending ideas, or sharpen your pitch!';
  }
}
