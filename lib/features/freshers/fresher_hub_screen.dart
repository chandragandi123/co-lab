import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/colab_theme.dart';
import '../../core/widgets/role_chip.dart';
import '../../models/idea_post.dart';
import '../../models/student_profile.dart';
import '../../repositories/colab_scope.dart';

enum _HubSection { opportunities, blueprints, resume }

class _CampusOpportunity {
  const _CampusOpportunity({
    required this.id,
    required this.title,
    required this.host,
    required this.category,
    required this.deadline,
    required this.description,
    required this.fresherFriendly,
  });

  final String id;
  final String title;
  final String host;
  final String category;
  final String deadline;
  final String description;
  final bool fresherFriendly;
}

class StarterBlueprint {
  const StarterBlueprint({
    required this.title,
    required this.hook,
    required this.description,
    required this.domain,
    required this.difficulty,
    required this.duration,
    required this.roles,
    required this.tags,
    required this.milestones,
  });

  final String title;
  final String hook;
  final String description;
  final String domain;
  final String difficulty;
  final String duration;
  final List<String> roles;
  final List<String> tags;
  final List<String> milestones;
}

/// Dedicated student & fresher toolkit: opportunities, project blueprints, and resume studio.
class FresherHubScreen extends StatefulWidget {
  const FresherHubScreen({
    super.key,
    required this.currentUser,
    required this.onUseBlueprint,
  });

  final StudentProfile currentUser;
  final void Function(StarterBlueprint blueprint) onUseBlueprint;

  @override
  State<FresherHubScreen> createState() => _FresherHubScreenState();
}

class _FresherHubScreenState extends State<FresherHubScreen> {
  _HubSection _section = _HubSection.opportunities;
  String _opportunityFilter = 'All';
  final Set<String> _rsvpedIds = {};

  String? _selectedProjectTitle;
  String _selectedRole = 'Flutter Developer';
  String _selectedMetric = 'reducing manual coordination by 40%';

  static const List<String> _opportunityFilters = [
    'All',
    'Fresher Friendly',
    'Hackathons',
    'Internships',
    'Mentorship',
  ];

  static const List<_CampusOpportunity> _opportunities = [
    _CampusOpportunity(
      id: 'opp_1',
      title: 'Freshers Build-A-Thon 2026 (First-Year Friendly)',
      host: 'ACM & Google Developer Group Campus',
      category: 'Hackathons',
      deadline: 'Closes in 5 days',
      description:
          '48-hour beginner sprint with senior mentors on-site. Zero prior hackathon experience needed — pitch a campus spark and ship an MVP.',
      fresherFriendly: true,
    ),
    _CampusOpportunity(
      id: 'opp_2',
      title: 'STEP & Early-Career Mobile Engineering Fellowship',
      host: 'Campus Career Cell • Partner Startups',
      category: 'Internships',
      deadline: 'Apply by Dec 12',
      description:
          '8-week paid summer mentorship track for 1st and 2nd-year students building Flutter, Firebase, or backend tooling.',
      fresherFriendly: true,
    ),
    _CampusOpportunity(
      id: 'opp_3',
      title: 'Senior Buddy Resume & GitHub Roast Clinic',
      host: 'Final-Year Placement Guild',
      category: 'Mentorship',
      deadline: 'Every Saturday, 4 PM',
      description:
          'Bring your 1-page resume and GitHub README for 15-minute actionable critiques before internship season.',
      fresherFriendly: true,
    ),
    _CampusOpportunity(
      id: 'opp_4',
      title: 'Campus Open-Source Winter Cohort',
      host: 'OpenSource Lab',
      category: 'Hackathons',
      deadline: 'Rolling • 2 weeks left',
      description:
          'Tackle curated "good first issue" tickets across campus dining, bus tracking, and timetable tools.',
      fresherFriendly: false,
    ),
  ];

  static const List<StarterBlueprint> _blueprints = [
    StarterBlueprint(
      title: 'CampusShuttle — Live Hostel & Lab Bus Tracker',
      hook: 'Know exact campus shuttle ETAs so freshers never miss an 8 AM lab.',
      description:
          'Beginner-friendly Flutter + Firestore app where student riders share anonymous live shuttle check-ins and stop wait times. Built around 3 clean screens: Live Map/Stops, Check-In Button, and Schedule Alerts.',
      domain: 'Campus Life',
      difficulty: 'Beginner',
      duration: '1 Weekend',
      roles: ['Flutter Dev', 'UI/UX Designer'],
      tags: ['FresherProject', 'Flutter', 'Campus'],
      milestones: [
        'Day 1 AM: Build stop list & Firebase Auth login',
        'Day 1 PM: Stream live shuttle check-ins from Cloud Firestore',
        'Day 2: Polish Material 3 cards & publish to 10 hostel peers',
      ],
    ),
    StarterBlueprint(
      title: 'NoteVault — Past-Year Question Papers & Syllabus Hub',
      hook: 'Find verified semester PYQs, lab manuals, and prof tips in 2 taps.',
      description:
          'Structured course-code repository where seniors upload annotated question papers and exam checklists, ranked by peer upvotes so freshers know what actually matters before midterms.',
      domain: 'EdTech & AI',
      difficulty: 'Beginner',
      duration: '3 Days',
      roles: ['Flutter Dev', 'Backend / Firebase'],
      tags: ['EdTech', 'Exams', 'Firestore'],
      milestones: [
        'Step 1: Course code search & semester filter',
        'Step 2: Upvote-sorted notes stream in Firestore',
        'Step 3: Bookmark exam packs for quick revision',
      ],
    ),
    StarterBlueprint(
      title: 'MessSplit — Hostel Group Expense & Canteen Buddy',
      hook: 'Split late-night canteen runs and club printouts without awkward reminders.',
      description:
          'Lightweight campus expense splitter tailored for hostel wings and project teams with 1-tap UPI/settlement tracking and monthly food budget insights.',
      domain: 'FinTech',
      difficulty: 'Intermediate',
      duration: '1 Week',
      roles: ['Flutter Dev', 'UI/UX Designer', 'Product / Growth'],
      tags: ['FinTech', 'HostelLife', 'Material3'],
      milestones: [
        'Step 1: Wing group creation & quick expense entry',
        'Step 2: Minimal-transfer balance simplification',
        'Step 3: Export monthly summary for roommates',
      ],
    ),
  ];

  static const List<String> _rolePresets = [
    'Flutter Developer',
    'UI/UX Designer',
    'Firebase & Backend Engineer',
    'Product Lead',
  ];

  static const List<String> _metricPresets = [
    'reducing manual coordination by 40%',
    'delivering <1s real-time Firestore sync',
    'onboarding 50+ student beta testers',
    'improving task completion speed by 30%',
  ];

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 740),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Freshers & Students Hub',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Launch your first portfolio project, spot fresher-friendly opportunities, and turn builds into resume bullets.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<_HubSection>(
                      segments: const [
                        ButtonSegment(
                          value: _HubSection.opportunities,
                          label: Text('Opportunities'),
                          icon: Icon(Icons.event_available_outlined, size: 17),
                        ),
                        ButtonSegment(
                          value: _HubSection.blueprints,
                          label: Text('Blueprints'),
                          icon: Icon(Icons.architecture_rounded, size: 17),
                        ),
                        ButtonSegment(
                          value: _HubSection.resume,
                          label: Text('Resume'),
                          icon: Icon(Icons.description_outlined, size: 17),
                        ),
                      ],
                      selected: {_section},
                      onSelectionChanged: (selection) =>
                          setState(() => _section = selection.first),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: switch (_section) {
                _HubSection.opportunities => _buildOpportunities(context),
                _HubSection.blueprints => _buildBlueprints(context),
                _HubSection.resume => _buildResumeStudio(context),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOpportunities(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final items = _opportunities.where((opp) {
      if (_opportunityFilter == 'All') return true;
      if (_opportunityFilter == 'Fresher Friendly') return opp.fresherFriendly;
      return opp.category == _opportunityFilter;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      children: [
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _opportunityFilters.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final filter = _opportunityFilters[index];
              return ChoiceChip(
                label: Text(filter),
                selected: _opportunityFilter == filter,
                onSelected: (_) => setState(() => _opportunityFilter = filter),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        ...items.map((opp) {
          final isSaved = _rsvpedIds.contains(opp.id);
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        RoleChip(
                          label: opp.category,
                          highlighted: true,
                          icon: Icons.bolt_rounded,
                        ),
                        const SizedBox(width: 8),
                        if (opp.fresherFriendly)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: ColabTheme.teal.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Fresher Friendly',
                              style: TextStyle(
                                color: ColabTheme.teal,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        const Spacer(),
                        Text(
                          opp.deadline,
                          style: const TextStyle(
                            color: ColabTheme.amber,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      opp.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      opp.host,
                      style: TextStyle(
                        color: scheme.primary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      opp.description,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: isSaved
                          ? FilledButton.tonalIcon(
                              onPressed: () =>
                                  setState(() => _rsvpedIds.remove(opp.id)),
                              icon: const Icon(Icons.check_rounded, size: 17),
                              label: const Text('Saved to Tracker'),
                            )
                          : OutlinedButton.icon(
                              onPressed: () {
                                setState(() => _rsvpedIds.add(opp.id));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Saved "${opp.title}"'),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.bookmark_add_outlined,
                                  size: 17),
                              label: const Text('Save / RSVP'),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildBlueprints(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: _blueprints.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final bp = _blueprints[index];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    RoleChip(label: bp.difficulty, highlighted: true),
                    const SizedBox(width: 8),
                    RoleChip(
                      label: bp.duration,
                      icon: Icons.schedule_rounded,
                    ),
                    const Spacer(),
                    Text(
                      bp.domain,
                      style: TextStyle(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  bp.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  bp.hook,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text(
                  bp.description,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'WEEKEND ROADMAP',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        letterSpacing: 0.7,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 6),
                ...bp.milestones.map(
                  (m) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.check_circle_outline_rounded,
                          size: 16,
                          color: scheme.secondary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            m,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: () => widget.onUseBlueprint(bp),
                    icon: const Icon(Icons.rocket_launch_rounded, size: 17),
                    label: const Text('Use Blueprint to Pitch'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildResumeStudio(BuildContext context) {
    final ideaRepo = ColabScope.of(context).ideaRepository;
    final scheme = Theme.of(context).colorScheme;
    final user = widget.currentUser;

    return StreamBuilder<List<IdeaPost>>(
      stream: ideaRepo.watchIdeas(),
      builder: (context, snapshot) {
        final allIdeas = snapshot.data ?? const [];
        final myProjects = allIdeas
            .where(
              (i) =>
                  i.authorId == user.uid || i.collaboratorIds.contains(user.uid),
            )
            .toList();

        final projectTitles = myProjects.isNotEmpty
            ? myProjects.map((e) => e.title).toList()
            : ['CO-LAB Campus Idea Sharing App'];

        final activeProject = projectTitles.contains(_selectedProjectTitle)
            ? _selectedProjectTitle!
            : projectTitles.first;

        final bullet =
            '• Built "$activeProject" as $_selectedRole using Flutter, Dart, Firebase Auth & Cloud Firestore, $_selectedMetric.';

        final hasBio = user.bio.trim().length >= 15;
        final hasPitched = allIdeas.any((i) => i.authorId == user.uid);
        final hasTeam = allIdeas.any((i) => i.collaboratorIds.contains(user.uid));
        final hasEngaged = allIdeas.any((i) => i.isLikedBy(user.uid));
        final completedSteps =
            [hasBio, hasPitched, hasTeam, hasEngaged].where((v) => v).length;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Fresher Launchpad Checklist',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '$completedSteps / 4 done',
                          style: TextStyle(
                            color: scheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: completedSteps / 4,
                      borderRadius: BorderRadius.circular(8),
                      minHeight: 7,
                    ),
                    const SizedBox(height: 12),
                    _ChecklistRow(
                      done: hasBio,
                      label: 'Write a 1-sentence builder bio in Profile',
                    ),
                    _ChecklistRow(
                      done: hasEngaged,
                      label: 'Spark at least 1 peer idea in the Feed',
                    ),
                    _ChecklistRow(
                      done: hasPitched,
                      label: 'Pitch your first project (or clone a Blueprint)',
                    ),
                    _ChecklistRow(
                      done: hasTeam,
                      label: 'Join or lead an active co-lab team',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Resume Impact Bullet Generator',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Turn your CO-LAB builds into recruiter-ready resume bullets.',
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: activeProject,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Project'),
                      items: projectTitles
                          .map(
                            (t) => DropdownMenuItem(
                              value: t,
                              child: Text(t, overflow: TextOverflow.ellipsis),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedProjectTitle = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedRole,
                      decoration: const InputDecoration(labelText: 'Your Role'),
                      items: _rolePresets
                          .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedRole = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedMetric,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Measurable Outcome',
                      ),
                      items: _metricPresets
                          .map(
                            (m) => DropdownMenuItem(
                              value: m,
                              child: Text(m, overflow: TextOverflow.ellipsis),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedMetric = v);
                      },
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest
                            .withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: SelectableText(
                        bullet,
                        style: const TextStyle(
                          fontWeight: FontWeight.w500,
                          height: 1.45,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: bullet));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Resume bullet copied to clipboard!'),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy_rounded, size: 17),
                        label: const Text('Copy Resume Bullet'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({required this.done, required this.label});

  final bool done;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          Icon(
            done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            size: 18,
            color: done ? ColabTheme.teal : scheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                decoration: done ? TextDecoration.lineThrough : null,
                color: done ? scheme.onSurfaceVariant : scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
