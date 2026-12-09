import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:colab/core/utils/time_ago.dart';
import 'package:colab/core/widgets/unread_count_badge.dart';
import 'package:colab/features/profile/profile_screen.dart';
import 'package:colab/main.dart';
import 'package:colab/models/collab_request.dart';
import 'package:colab/models/idea_comment.dart';
import 'package:colab/models/pixel_block.dart';
import 'package:colab/models/student_profile.dart';
import 'package:colab/repositories/auth_repository.dart';
import 'package:colab/repositories/colab_scope.dart';
import 'package:colab/repositories/idea_repository.dart';
import 'package:colab/repositories/pixel_repository.dart';

void main() {
  Future<void> advanceFrames(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump(const Duration(milliseconds: 250));
  }

  group('Domain models and helpers', () {
    test('formatTimeAgo formats relative intervals', () {
      final now = DateTime(2026, 11, 25, 12, 0);
      expect(
        formatTimeAgo(now.subtract(const Duration(seconds: 20)), now: now),
        'Just now',
      );
      expect(
        formatTimeAgo(now.subtract(const Duration(minutes: 12)), now: now),
        '12m ago',
      );
      expect(
        formatTimeAgo(now.subtract(const Duration(hours: 4)), now: now),
        '4h ago',
      );
      expect(
        formatTimeAgo(now.subtract(const Duration(days: 3)), now: now),
        '3d ago',
      );
    });

    test('StudentProfile computes initials, headline, and round-trips map', () {
      const profile = StudentProfile(
        uid: 'u1',
        name: 'Maya Lin',
        email: 'maya@campus.edu',
        college: 'State Tech',
        major: 'HCI',
        gradYear: '26',
        bio: 'Designer',
        skills: ['Figma', 'Flutter'],
        openToCollab: true,
        accentIndex: 1,
      );

      expect(profile.initials, 'ML');
      expect(profile.headline, "HCI '26 • State Tech");

      final restored = StudentProfile.fromMap(profile.toMap());
      expect(restored.uid, 'u1');
      expect(restored.skills, ['Figma', 'Flutter']);
    });

    test('DemoIdeaRepository supports real-time create, like, comment, and collab accept', () async {
      final repo = DemoIdeaRepository();
      addTearDown(repo.dispose);

      final initialIdeas = await repo.watchIdeas().first;
      expect(initialIdeas.length, 4);

      final targetIdea = initialIdeas.first;
      await repo.toggleLike(ideaId: targetIdea.id, uid: 'u_test');
      final afterLike = (await repo.watchIdeas().first).first;
      expect(afterLike.isLikedBy('u_test'), isTrue);

      await repo.addComment(
        ideaId: targetIdea.id,
        comment: IdeaComment(
          id: '',
          ideaId: targetIdea.id,
          authorId: 'u_test',
          authorName: 'Test Student',
          authorHeadline: "CS '27",
          authorAccentIndex: 0,
          text: 'Great concept!',
          createdAt: DateTime.now(),
        ),
      );
      final comments = await repo.watchComments(targetIdea.id).first;
      expect(comments.any((c) => c.text == 'Great concept!'), isTrue);

      final request = CollabRequest(
        id: '',
        ideaId: targetIdea.id,
        ideaTitle: targetIdea.title,
        senderId: 'u_test',
        senderName: 'Test Student',
        senderHeadline: "CS '27",
        receiverId: targetIdea.authorId,
        receiverName: targetIdea.authorName,
        role: 'Flutter Dev',
        pitchNote: 'Ready to ship!',
        status: CollabRequestStatus.pending,
        isInvite: false,
        createdAt: DateTime.now(),
      );
      await repo.sendCollabRequest(request);
      final sent = (await repo.watchRequestsForUser('u_test').first).first;
      await repo.respondToCollabRequest(
        request: sent,
        status: CollabRequestStatus.accepted,
      );

      final updatedIdea = (await repo.watchIdeas().first).firstWhere(
        (i) => i.id == targetIdea.id,
      );
      expect(updatedIdea.isCollaborator('u_test'), isTrue);
    });
  });

  group('CO-LAB widget flows', () {
    testWidgets('Demo sign-in opens Feed, filters ideas, and navigates tabs', (
      tester,
    ) async {
      final controller = ColabController(
        authRepository: DemoAuthRepository(),
        ideaRepository: DemoIdeaRepository(),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(ColabApp(controller: controller));
      await advanceFrames(tester);

      expect(find.text('CO-LAB'), findsOneWidget);
      expect(find.text('Live Firebase'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Campus Email'),
        'aarav.mehta@campus.edu',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.tap(find.text('Sign In to CO-LAB'));
      await advanceFrames(tester);

      // Feed should render seeded campus pitches and red Pitch button.
      final pitchButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Pitch'),
      );
      expect(pitchButton.style?.backgroundColor?.resolve({}), Colors.red);

      expect(
        find.text('StudyPulse — Live Quiet-Seat Radar for Campus Libraries'),
        findsOneWidget,
      );

      // Filter by Sustainability domain.
      await tester.tap(find.text('Sustainability'));
      await advanceFrames(tester);
      expect(
        find.text('GreenLoop — Dorm Surplus & Textbook Swap Marketplace'),
        findsOneWidget,
      );
      expect(
        find.text('StudyPulse — Live Quiet-Seat Radar for Campus Libraries'),
        findsNothing,
      );

      // Navigate to Launchpad, Builders, and Profile tabs.
      await tester.tap(find.text('Launchpad'));
      await advanceFrames(tester);
      expect(find.text('Requests'), findsOneWidget);

      await tester.tap(find.text('Builders'));
      await advanceFrames(tester);
      expect(find.text('Campus Builders'), findsOneWidget);
      expect(find.text('Maya Lin'), findsOneWidget);

      await tester.tap(find.text('Profile'));
      await advanceFrames(tester);
      expect(find.text('Aarav Mehta'), findsOneWidget);
      expect(find.text('My Pitches (1)'), findsOneWidget);

      final profileScrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('GreenLoop — Dorm Surplus & Textbook Swap Marketplace'),
        150,
        scrollable: profileScrollable,
      );
      expect(
        find.text('GreenLoop — Dorm Surplus & Textbook Swap Marketplace'),
        findsOneWidget,
      );

      // Tapping Sparks stat card shows sparks breakdown; tapping Pitches restores My Pitches.
      await tester.ensureVisible(find.text('Sparks'));
      await advanceFrames(tester);
      await tester.tap(find.text('Sparks'));
      await advanceFrames(tester);
      expect(find.text('Sparks Activity (2 earned)'), findsOneWidget);
      expect(
        find.text('1 pitch • 2 sparked • Tap a pitch to view comments'),
        findsOneWidget,
      );
      expect(find.text('2 sparks on your pitch'), findsOneWidget);
      expect(find.text('Sparked by you'), findsWidgets);

      await tester.tap(find.text('Teams'));
      await advanceFrames(tester);
      expect(find.text('Active Teams (1)'), findsOneWidget);

      await tester.tap(find.text('Pitches'));
      await advanceFrames(tester);
      expect(find.text('My Pitches (1)'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Connected to Cloud Firestore'),
        200,
        scrollable: profileScrollable,
      );
      expect(find.text('Connected to Cloud Firestore'), findsOneWidget);
    });

    testWidgets('Pitching a new idea adds it to the real-time feed', (
      tester,
    ) async {
      final controller = ColabController(
        authRepository: DemoAuthRepository(startSignedIn: true),
        ideaRepository: DemoIdeaRepository(),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(ColabApp(controller: controller));
      await advanceFrames(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Pitch'));
      await advanceFrames(tester);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Project Name & Headline'),
        'CampusCarpool — Safe Late-Night Ride Matching',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'One-Line Problem Hook'),
        'Students leaving labs after 10pm need verified rides home.',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Solution & Collaboration Plan'),
        'Verified .edu matching for students heading toward the same off-campus neighborhood with live ETA sharing.',
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Publish'));
      await advanceFrames(tester);

      expect(
        find.text('CampusCarpool — Safe Late-Night Ride Matching'),
        findsOneWidget,
      );
    });

    testWidgets('Password field toggles visibility when eye icon is tapped', (tester) async {
      final controller = ColabController(
        authRepository: DemoAuthRepository(),
        ideaRepository: DemoIdeaRepository(),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(ColabApp(controller: controller));
      await advanceFrames(tester);

      EditableText passwordEditable() => tester.widget<EditableText>(
            find.descendant(
              of: find.widgetWithText(TextFormField, 'Password'),
              matching: find.byType(EditableText),
            ),
          );

      expect(passwordEditable().obscureText, isTrue);
      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pump();

      expect(passwordEditable().obscureText, isFalse);
      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);

      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      await tester.pump();

      expect(passwordEditable().obscureText, isTrue);
    });

    testWidgets('AI agent renders bottom-right on all pages, drags anywhere, and chats', (tester) async {
      final controller = ColabController(
        authRepository: DemoAuthRepository(),
        ideaRepository: DemoIdeaRepository(),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(ColabApp(controller: controller));
      await advanceFrames(tester);

      final agentFinder = find.byKey(const Key('colab_ai_agent_fab'));
      expect(agentFinder, findsOneWidget);

      // Default position should be in the bottom-right quadrant.
      final initialCenter = tester.getCenter(agentFinder);
      expect(initialCenter.dx, greaterThan(600));
      expect(initialCenter.dy, greaterThan(450));

      // Drag up and left, then down — verify it moves freely anywhere on screen.
      await tester.drag(agentFinder, const Offset(-320, -280));
      await tester.pump();
      final movedUpLeft = tester.getCenter(agentFinder);
      expect(movedUpLeft.dx, lessThan(initialCenter.dx - 250));
      expect(movedUpLeft.dy, lessThan(initialCenter.dy - 200));

      await tester.drag(agentFinder, const Offset(100, 180));
      await tester.pump();
      final movedDown = tester.getCenter(agentFinder);
      expect(movedDown.dy, greaterThan(movedUpLeft.dy + 120));

      // Sign in and verify the AI agent remains visible across Feed, Launchpad, Builders, Profile.
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Campus Email'),
        'aarav.mehta@campus.edu',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.tap(find.text('Sign In to CO-LAB'));
      await advanceFrames(tester);
      expect(agentFinder, findsOneWidget);

      await tester.tap(find.text('Launchpad'));
      await advanceFrames(tester);
      expect(agentFinder, findsOneWidget);

      await tester.tap(find.text('Builders'));
      await advanceFrames(tester);
      expect(agentFinder, findsOneWidget);

      await tester.tap(find.text('Profile'));
      await advanceFrames(tester);
      expect(agentFinder, findsOneWidget);

      // Tap AI agent to open Nova chat panel and trigger a quick prompt.
      await tester.tap(agentFinder);
      await advanceFrames(tester);
      expect(find.text('Nova • CO-LAB AI'), findsOneWidget);

      await tester.tap(find.text('Match me to ideas'));
      await tester.pump(const Duration(milliseconds: 350));
      await advanceFrames(tester);

      expect(find.textContaining('Based on your stack'), findsOneWidget);
    });

    testWidgets('Freshers hub supports opportunities, blueprint-to-pitch, and resume bullets', (tester) async {
      final controller = ColabController(
        authRepository: DemoAuthRepository(startSignedIn: true),
        ideaRepository: DemoIdeaRepository(),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(ColabApp(controller: controller));
      await advanceFrames(tester);

      await tester.tap(find.text('Freshers'));
      await advanceFrames(tester);
      expect(find.text('Freshers & Students Hub'), findsOneWidget);
      expect(
        find.text('Freshers Build-A-Thon 2026 (First-Year Friendly)'),
        findsOneWidget,
      );

      // Switch to Resume Studio and verify live checklist & bullet preview.
      await tester.tap(find.text('Resume'));
      await advanceFrames(tester);
      expect(find.text('Fresher Launchpad Checklist'), findsOneWidget);
      expect(find.text('Copy Resume Bullet'), findsOneWidget);

      // Switch to Blueprints and pitch directly from a starter blueprint.
      await tester.tap(find.text('Blueprints'));
      await advanceFrames(tester);
      expect(
        find.text('CampusShuttle — Live Hostel & Lab Bus Tracker'),
        findsOneWidget,
      );

      final useBlueprintFinder = find.text('Use Blueprint to Pitch').first;
      await tester.ensureVisible(useBlueprintFinder);
      await advanceFrames(tester);
      await tester.tap(useBlueprintFinder);
      await advanceFrames(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Publish'));
      await advanceFrames(tester);

      expect(
        find.text('CampusShuttle — Live Hostel & Lab Bus Tracker'),
        findsOneWidget,
      );
    });

    testWidgets('Edit Profile updates student name, college name, and about section', (tester) async {
      final controller = ColabController(
        authRepository: DemoAuthRepository(startSignedIn: true),
        ideaRepository: DemoIdeaRepository(),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(ColabApp(controller: controller));
      await advanceFrames(tester);

      await tester.tap(find.text('Profile'));
      await advanceFrames(tester);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Edit Profile'));
      await advanceFrames(tester);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Student Name'),
        'Riya Sharma',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'College / University Name'),
        'National Institute of Tech',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'About You'),
        'First-year CS builder exploring Flutter and campus AI tools.',
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Save Profile'));
      await advanceFrames(tester);

      expect(find.text('Riya Sharma'), findsOneWidget);
      expect(find.textContaining('National Institute of Tech'), findsOneWidget);
      expect(
        find.text('First-year CS builder exploring Flutter and campus AI tools.'),
        findsOneWidget,
      );
    });

    test('PixelBlock scales size by earned Sparks and enforces collision safety', () async {
      expect(PixelBlock.maxCellsForSparks(0), 2);
      expect(PixelBlock.maxCellsForSparks(2), 8);
      expect(PixelBlock.maxCellsForSparks(5), 17);
      expect(PixelBlock.sparksRequiredForCells(10), 3);

      final repo = DemoPixelRepository();
      addTearDown(repo.dispose);

      final initial = await repo.watchBlocks().first;
      expect(initial.length, 7);

      // Overlapping region with StudyPulse at (2, 2, 5x3) should be rejected.
      await expectLater(
        repo.claimBlock(
          PixelBlock(
            id: '',
            ownerId: 'u_test',
            ownerName: 'Test',
            title: 'OverlapCo',
            tagline: '',
            url: 'https://overlap.test',
            category: 'Campus App',
            colorValue: 0xFF4F46E5,
            iconIndex: 0,
            x: 3,
            y: 3,
            width: 2,
            height: 2,
            createdAt: DateTime.now(),
          ),
        ),
        throwsStateError,
      );

      // Open region at (32, 18, 3x2) should succeed.
      await repo.claimBlock(
        PixelBlock(
          id: '',
          ownerId: 'u_test',
          ownerName: 'Test',
          title: 'CampusAds',
          tagline: 'Student gear',
          url: 'https://campusads.test',
          category: 'Campus App',
          colorValue: 0xFF0D9488,
          iconIndex: 1,
          x: 32,
          y: 18,
          width: 3,
          height: 2,
          createdAt: DateTime.now(),
        ),
      );

      final updated = await repo.watchBlocks().first;
      expect(updated.length, 8);
      expect(updated.first.title, 'CampusAds');
    });

    testWidgets('Pixel Wall uses earned Sparks for max pixel size instead of buying', (tester) async {
      final controller = ColabController(
        authRepository: DemoAuthRepository(),
        ideaRepository: DemoIdeaRepository(),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(ColabApp(controller: controller));
      await advanceFrames(tester);

      await tester.tap(find.text('Explore Million Pixel Ad Wall'));
      await advanceFrames(tester);

      expect(find.text('Million Pixel Ad Wall'), findsOneWidget);
      expect(find.text('More Sparks = Bigger Pixels'), findsOneWidget);
      expect(find.text('StudyPulse'), findsWidgets);

      // Guest user sees Sign In Required prompt when trying to claim pixel space.
      await tester.tap(find.text('Claim Pixel Space'));
      await advanceFrames(tester);
      expect(find.text('Sign In Required'), findsOneWidget);

      await tester.tap(find.text('Go to Sign In'));
      await advanceFrames(tester);

      // Sign in as Aarav (2 earned sparks -> max 8 cells / 8000 px).
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Campus Email'),
        'aarav.mehta@campus.edu',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.tap(find.text('Sign In to CO-LAB'));
      await advanceFrames(tester);

      await tester.tap(find.byIcon(Icons.grid_view_rounded));
      await advanceFrames(tester);

      expect(find.text('2 Sparks • Max 8000 px (8 cells)'), findsOneWidget);

      await tester.tap(find.text('Claim Pixel Space'));
      await advanceFrames(tester);

      expect(find.text('Claim Spark Pixel Space'), findsOneWidget);
      expect(find.text('Ready to Claim'), findsOneWidget);

      // Increase Width twice (3 -> 5, 5x2 = 10 cells > 8 allowed) to verify Spark limit.
      final widthPlus = find.byKey(const Key('stepper_Width_plus'));
      await tester.tap(widthPlus);
      await tester.pump();
      await tester.tap(widthPlus);
      await advanceFrames(tester);
      expect(find.text('Need 1 more spark for 5x2'), findsOneWidget);

      // Reduce Width back to 3 (3x2 = 6 cells <= 8 allowed) and claim.
      final widthMinus = find.byKey(const Key('stepper_Width_minus'));
      await tester.tap(widthMinus);
      await tester.pump();
      await tester.tap(widthMinus);
      await advanceFrames(tester);
      expect(find.text('Ready to Claim'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Project / Brand Title'),
        'NovaLabs',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Short Tagline'),
        'AI tools for student builders',
      );
      await advanceFrames(tester);

      await tester.tap(find.text('Claim 6000 px'));
      await advanceFrames(tester);

      expect(find.text('NovaLabs'), findsWidgets);
    });

    testWidgets('Followers section and Direct Chat work between campus users', (tester) async {
      final controller = ColabController(
        authRepository: DemoAuthRepository(startSignedIn: true),
        ideaRepository: DemoIdeaRepository(),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(ColabApp(controller: controller));
      await advanceFrames(tester);

      // Follow Devon Brooks from Builders tab and verify follower count updates.
      await tester.tap(find.text('Builders'));
      await advanceFrames(tester);
      expect(find.text('Maya Lin'), findsOneWidget);
      expect(find.text('Devon Brooks'), findsOneWidget);

      final followButton = find.widgetWithText(OutlinedButton, 'Follow').first;
      await tester.ensureVisible(followButton);
      await advanceFrames(tester);
      await tester.tap(followButton);
      await advanceFrames(tester);

      // Open Profile -> Followers stat card to see Followers & Following lists.
      await tester.tap(find.text('Profile'));
      await advanceFrames(tester);
      final followersStat = find.text('Followers');
      await tester.ensureVisible(followersStat);
      await advanceFrames(tester);
      await tester.tap(followersStat);
      await advanceFrames(tester);
      expect(find.text('Followers & Network'), findsOneWidget);
      final profileScrollable = find.descendant(
        of: find.byType(ListView).first,
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('Following (2)'),
        80,
        scrollable: profileScrollable,
      );
      await advanceFrames(tester);
      await tester.tap(find.text('Following (2)'));
      await advanceFrames(tester);

      await tester.scrollUntilVisible(
        find.text('Devon Brooks'),
        80,
        scrollable: profileScrollable,
      );
      await advanceFrames(tester);
      expect(find.text('Devon Brooks'), findsWidgets);

      // Open Messages / Direct Chat from AppBar, enter Maya's thread, and send a message.
      await tester.tap(find.byIcon(Icons.forum_outlined));
      await advanceFrames(tester);
      expect(find.text('Messages'), findsOneWidget);
      expect(find.text('Maya Lin'), findsWidgets);

      await tester.tap(find.text('Maya Lin').last);
      await advanceFrames(tester);
      expect(find.text('Message Maya Lin...'), findsOneWidget);

      await tester.enterText(
        find.byType(TextField),
        'Ready to collaborate on StudyPulse!',
      );
      await tester.tap(find.byIcon(Icons.send_rounded));
      await advanceFrames(tester);

      expect(
        find.text('Ready to collaborate on StudyPulse!'),
        findsOneWidget,
      );
      await tester.pump(const Duration(milliseconds: 1500));
    });

    testWidgets('Tapping a peer opens their full profile styled like Profile section', (tester) async {
      final controller = ColabController(
        authRepository: DemoAuthRepository(startSignedIn: true),
        ideaRepository: DemoIdeaRepository(),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(ColabApp(controller: controller));
      await advanceFrames(tester);

      // Open Builders tab and tap Maya Lin's profile header.
      await tester.tap(find.text('Builders'));
      await advanceFrames(tester);
      await tester.tap(find.text('Maya Lin').first);
      await advanceFrames(tester);

      // Verify peer profile shows Profile-style header, stats, Follow/Chat, and no Sign Out.
      expect(find.text('maya.lin@campus.edu'), findsOneWidget);
      expect(find.text('Pitches'), findsOneWidget);
      expect(find.text('Sparks'), findsOneWidget);
      expect(find.text('Teams'), findsOneWidget);
      expect(find.text('Followers'), findsOneWidget);
      expect(find.text('Sign Out'), findsNothing);
      expect(find.text('Edit Profile'), findsNothing);

      await tester.tap(find.text('Followers'));
      await advanceFrames(tester);
      expect(find.text('Followers & Network'), findsOneWidget);
    });

    testWidgets(
      'Tapping pitch author opens profile, Follow unlocks Chat, and peers can chat',
      (tester) async {
        final controller = ColabController(
          authRepository: DemoAuthRepository(startSignedIn: true),
          ideaRepository: DemoIdeaRepository(),
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(ColabApp(controller: controller));
        await advanceFrames(tester);

        // Scroll Feed down to Sana Kapoor's pitch and tap her user name.
        await tester.scrollUntilVisible(
          find.text('Sana Kapoor'),
          240,
          scrollable: find.byType(Scrollable).first,
        );
        await advanceFrames(tester);
        await tester.tap(find.text('Sana Kapoor').first);
        await advanceFrames(tester);

        // Profile opens with Follow button, while Chat is locked until followed.
        expect(find.text('sana.kapoor@campus.edu'), findsOneWidget);
        expect(find.text('Follow'), findsOneWidget);
        expect(find.text('Follow to Chat'), findsOneWidget);

        // Tapping Follow switches to Following and unlocks Chat.
        await tester.tap(find.text('Follow'));
        await advanceFrames(tester);

        expect(find.text('Following'), findsOneWidget);
        expect(find.text('Chat'), findsOneWidget);

        // Open Chat and send a message to Sana.
        await tester.tap(find.text('Chat'));
        await advanceFrames(tester);
        expect(find.text('Message Sana Kapoor...'), findsOneWidget);

        await tester.enterText(
          find.byType(TextField),
          'Hey Sana! Let us team up on HackMatch.',
        );
        await tester.tap(find.byIcon(Icons.send_rounded));
        await advanceFrames(tester);

        expect(
          find.text('Hey Sana! Let us team up on HackMatch.'),
          findsOneWidget,
        );
        expect(find.text('Sent'), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 1500));
      },
    );

    testWidgets(
      'Mobile AppBar fits cleanly without collision and red unseen chat badge updates',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final controller = ColabController(
          authRepository: DemoAuthRepository(startSignedIn: true),
          ideaRepository: DemoIdeaRepository(),
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(ColabApp(controller: controller));
        await advanceFrames(tester);

        // CO-LAB title and Messages icon have horizontal separation and unread badge '1'.
        final colabBox = tester.getRect(find.text('CO-LAB'));
        final msgBox = tester.getRect(find.byIcon(Icons.forum_outlined));
        expect(colabBox.right, lessThan(msgBox.left));

        final msgBadgeFinder = find.ancestor(
          of: find.byIcon(Icons.forum_outlined),
          matching: find.byType(UnreadCountBadge),
        );
        final badge = tester.widget<UnreadCountBadge>(msgBadgeFinder);
        expect(badge.count, 1);
        expect(
          find.descendant(of: msgBadgeFinder, matching: find.text('1')),
          findsOneWidget,
        );

        // Open Messages -> open Maya's thread -> unread badge clears.
        await tester.tap(find.byIcon(Icons.forum_outlined));
        await advanceFrames(tester);
        await tester.tap(find.text('Maya Lin').last);
        await advanceFrames(tester);
        await tester.tap(find.byTooltip('Back'));
        await advanceFrames(tester);
        await tester.tap(find.byTooltip('Back'));
        await advanceFrames(tester);

        final updatedBadge = tester.widget<UnreadCountBadge>(msgBadgeFinder);
        expect(updatedBadge.count, 0);
        expect(
          find.descendant(of: msgBadgeFinder, matching: find.text('1')),
          findsNothing,
        );

        // Simulate Maya sending a new message while Aarav is on the Feed.
        final maya = (await controller.authRepository.watchBuilders().first)
            .firstWhere((b) => b.uid == 'u_maya');
        final aarav = controller.authRepository.currentUser!;
        await controller.chatRepository.sendMessage(
          sender: maya,
          peer: aarav,
          text: 'Hey Aarav, got a second?',
        );
        await advanceFrames(tester);

        final incomingBadge = tester.widget<UnreadCountBadge>(msgBadgeFinder);
        expect(incomingBadge.count, 1);
        expect(
          find.descendant(of: msgBadgeFinder, matching: find.text('1')),
          findsOneWidget,
        );
        expect(find.text('Maya Lin: Hey Aarav, got a second?'), findsOneWidget);
      },
    );

    testWidgets('Deleting an authored pitch removes it from Profile and Feed', (tester) async {
      final controller = ColabController(
        authRepository: DemoAuthRepository(startSignedIn: true),
        ideaRepository: DemoIdeaRepository(),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(ColabApp(controller: controller));
      await advanceFrames(tester);

      // Go to Profile -> My Pitches shows Aarav's GreenLoop pitch.
      await tester.tap(find.text('Profile'));
      await advanceFrames(tester);

      final deleteBtn = find.byTooltip('Delete pitch');
      await tester.scrollUntilVisible(
        deleteBtn,
        120,
        scrollable: find.descendant(
          of: find.byType(ProfileScreen),
          matching: find.byType(Scrollable),
        ).first,
      );
      await advanceFrames(tester);
      await tester.tap(deleteBtn.first);
      await advanceFrames(tester);

      expect(find.text('Delete Pitch?'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await advanceFrames(tester);

      expect(
        find.text('GreenLoop — Dorm Surplus & Textbook Swap Marketplace'),
        findsNothing,
      );
      expect(find.text('My Pitches (0)'), findsOneWidget);
    });
  });
}
