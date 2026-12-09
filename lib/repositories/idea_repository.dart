import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/collab_request.dart';
import '../models/idea_comment.dart';
import '../models/idea_post.dart';

/// Abstraction over idea feeds, real-time comments, and collaboration workflows.
abstract class IdeaRepository {
  Stream<List<IdeaPost>> watchIdeas();
  Future<void> createIdea(IdeaPost idea);
  Future<void> deleteIdea(String ideaId);
  Future<void> toggleLike({required String ideaId, required String uid});
  Future<void> toggleBookmark({required String ideaId, required String uid});

  Stream<List<IdeaComment>> watchComments(String ideaId);
  Future<void> addComment({required String ideaId, required IdeaComment comment});

  Stream<List<CollabRequest>> watchRequestsForUser(String uid);
  Future<void> sendCollabRequest(CollabRequest request);
  Future<void> respondToCollabRequest({
    required CollabRequest request,
    required CollabRequestStatus status,
  });

  void dispose();
}

/// Real-time Cloud Firestore repository.
class FirestoreIdeaRepository implements IdeaRepository {
  FirestoreIdeaRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _ideas =>
      _firestore.collection('ideas');

  CollectionReference<Map<String, dynamic>> get _requests =>
      _firestore.collection('collaboration_requests');

  @override
  Stream<List<IdeaPost>> watchIdeas() {
    return _ideas
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(IdeaPost.fromFirestore).toList());
  }

  @override
  Future<void> createIdea(IdeaPost idea) async {
    await _ideas.add(idea.toMap(useServerTimestamp: true));
  }

  @override
  Future<void> deleteIdea(String ideaId) async {
    await _ideas.doc(ideaId).delete();
  }

  @override
  Future<void> toggleLike({required String ideaId, required String uid}) async {
    final ref = _ideas.doc(ideaId);
    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final likedBy = List<String>.from(snap.data()?['likedBy'] as List? ?? []);
      if (likedBy.contains(uid)) {
        tx.update(ref, {'likedBy': FieldValue.arrayRemove([uid])});
      } else {
        tx.update(ref, {'likedBy': FieldValue.arrayUnion([uid])});
      }
    });
  }

  @override
  Future<void> toggleBookmark({
    required String ideaId,
    required String uid,
  }) async {
    final ref = _ideas.doc(ideaId);
    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final saved = List<String>.from(snap.data()?['bookmarkedBy'] as List? ?? []);
      if (saved.contains(uid)) {
        tx.update(ref, {'bookmarkedBy': FieldValue.arrayRemove([uid])});
      } else {
        tx.update(ref, {'bookmarkedBy': FieldValue.arrayUnion([uid])});
      }
    });
  }

  @override
  Stream<List<IdeaComment>> watchComments(String ideaId) {
    return _ideas
        .doc(ideaId)
        .collection('comments')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => IdeaComment.fromMap(doc.data(), id: doc.id, ideaId: ideaId))
              .toList(),
        );
  }

  @override
  Future<void> addComment({
    required String ideaId,
    required IdeaComment comment,
  }) async {
    final ideaRef = _ideas.doc(ideaId);
    final commentRef = ideaRef.collection('comments').doc();
    final batch = _firestore.batch();
    batch.set(commentRef, comment.toMap(useServerTimestamp: true));
    batch.update(ideaRef, {'commentCount': FieldValue.increment(1)});
    await batch.commit();
  }

  @override
  Stream<List<CollabRequest>> watchRequestsForUser(String uid) {
    return _requests
        .where(
          Filter.or(
            Filter('senderId', isEqualTo: uid),
            Filter('receiverId', isEqualTo: uid),
          ),
        )
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => CollabRequest.fromMap(doc.data(), id: doc.id))
              .toList(),
        );
  }

  @override
  Future<void> sendCollabRequest(CollabRequest request) async {
    await _requests.add(request.toMap(useServerTimestamp: true));
  }

  @override
  Future<void> respondToCollabRequest({
    required CollabRequest request,
    required CollabRequestStatus status,
  }) async {
    final batch = _firestore.batch();
    batch.update(_requests.doc(request.id), {'status': status.name});
    if (status == CollabRequestStatus.accepted) {
      final newTeammateId = request.isInvite ? request.receiverId : request.senderId;
      batch.update(_ideas.doc(request.ideaId), {
        'collaboratorIds': FieldValue.arrayUnion([newTeammateId]),
      });
    }
    await batch.commit();
  }

  @override
  void dispose() {}
}

/// Real-time in-memory repository with realistic campus ideas & collaboration seed data.
class DemoIdeaRepository implements IdeaRepository {
  DemoIdeaRepository() {
    final now = DateTime.now();
    _ideas = [
      IdeaPost(
        id: 'idea_1',
        authorId: 'u_maya',
        authorName: 'Maya Lin',
        authorHeadline: "HCI & Design '26 • State Tech University",
        authorAccentIndex: 1,
        title: 'StudyPulse — Live Quiet-Seat Radar for Campus Libraries',
        hook: 'Stop walking 15 minutes to the library only to find every outlet taken.',
        description:
            'Crowd-sourced + privacy-safe Wi-Fi density map showing real-time seat availability, noise levels, and open group-study pods across 6 campus buildings. Students check in with one tap to earn priority room-booking tokens.',
        domain: 'Campus Life',
        stage: IdeaStage.prototype,
        neededRoles: const ['Flutter Dev', 'Backend / Firebase', 'Hardware'],
        tags: const ['CampusLife', 'RealTime', 'Flutter'],
        likedBy: const ['u_devon', 'u_lucas', 'u_sana'],
        bookmarkedBy: const ['u_aarav'],
        collaboratorIds: const ['u_maya'],
        commentCount: 2,
        createdAt: now.subtract(const Duration(minutes: 28)),
      ),
      IdeaPost(
        id: 'idea_2',
        authorId: 'u_devon',
        authorName: 'Devon Brooks',
        authorHeadline: "Data Science '27 • State Tech University",
        authorAccentIndex: 2,
        title: 'PeerReview AI — Syllabus-Aware Lab & Project Critique',
        hook: 'Upload your rubric and get instant structured feedback before TA office hours.',
        description:
            'Students often miss 20% of rubric requirements on capstone reports. PeerReview AI parses course syllabi, flags missing methodology sections, and pairs students with upperclassmen mentors for 10-minute async reviews.',
        domain: 'EdTech & AI',
        stage: IdeaStage.mvp,
        neededRoles: const ['UI/UX Designer', 'Flutter Dev'],
        tags: const ['EdTech', 'AI', 'Mentorship'],
        likedBy: const ['u_aarav', 'u_maya', 'u_lucas'],
        bookmarkedBy: const [],
        collaboratorIds: const ['u_devon', 'u_lucas'],
        commentCount: 1,
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      IdeaPost(
        id: 'idea_3',
        authorId: 'u_aarav',
        authorName: 'Aarav Mehta',
        authorHeadline: "Computer Science '27 • State Tech University",
        authorAccentIndex: 0,
        title: 'GreenLoop — Dorm Surplus & Textbook Swap Marketplace',
        hook: 'Zero-fee verified .edu swap board for end-of-semester furniture, monitors, and lab kits.',
        description:
            'Every May, tons of working desk lamps, mini-fridges, and textbooks end up in dumpsters. GreenLoop lets verified students list items in 20 seconds, schedule safe dorm-lobby handoffs, and track CO2 saved per residence hall.',
        domain: 'Sustainability',
        stage: IdeaStage.launched,
        neededRoles: const ['Growth Lead', 'Flutter Dev'],
        tags: const ['Sustainability', 'CircularCampus', 'Mobile'],
        likedBy: const ['u_maya', 'u_sana'],
        bookmarkedBy: const ['u_maya'],
        collaboratorIds: const ['u_aarav', 'u_sana'],
        commentCount: 1,
        createdAt: now.subtract(const Duration(hours: 9)),
      ),
      IdeaPost(
        id: 'idea_4',
        authorId: 'u_sana',
        authorName: 'Sana Kapoor',
        authorHeadline: "Electrical & CS '28 • State Tech University",
        authorAccentIndex: 3,
        title: 'HackMatch — Swipe-Free Co-Founder & Hackathon Squad Builder',
        hook: 'Match by complementary tech stacks, schedule availability, and past shipped repos.',
        description:
            'Built specifically for 48-hour college hackathons. Instead of frantic Discord messages an hour before kickoff, HackMatch scores team balance (Design + Frontend + Backend + Pitch) and spins up a shared checklist immediately.',
        domain: 'Developer Tools',
        stage: IdeaStage.spark,
        neededRoles: const ['Flutter Dev', 'Cloud Firestore', 'UI/UX'],
        tags: const ['Hackathon', 'TeamBuilding', 'DevTools'],
        likedBy: const ['u_aarav', 'u_devon'],
        bookmarkedBy: const [],
        collaboratorIds: const ['u_sana'],
        commentCount: 0,
        createdAt: now.subtract(const Duration(days: 1, hours: 2)),
      ),
    ];

    _commentsByIdea = {
      'idea_1': [
        IdeaComment(
          id: 'c_1',
          ideaId: 'idea_1',
          authorId: 'u_devon',
          authorName: 'Devon Brooks',
          authorHeadline: "Data Science '27 • State Tech University",
          authorAccentIndex: 2,
          text: 'Love the check-in token mechanic. We could smooth noisy check-ins with a 15-minute decay window in Firestore.',
          createdAt: now.subtract(const Duration(minutes: 18)),
        ),
        IdeaComment(
          id: 'c_2',
          ideaId: 'idea_1',
          authorId: 'u_aarav',
          authorName: 'Aarav Mehta',
          authorHeadline: "Computer Science '27 • State Tech University",
          authorAccentIndex: 0,
          text: 'I already have a custom Flutter floor-plan heat map widget from last semester—happy to help wire it up!',
          createdAt: now.subtract(const Duration(minutes: 9)),
        ),
      ],
      'idea_2': [
        IdeaComment(
          id: 'c_3',
          ideaId: 'idea_2',
          authorId: 'u_maya',
          authorName: 'Maya Lin',
          authorHeadline: "HCI & Design '26 • State Tech University",
          authorAccentIndex: 1,
          text: 'Tested something similar in HCI 302. Side-by-side rubric diff highlighting makes review 2x faster.',
          createdAt: now.subtract(const Duration(hours: 2)),
        ),
      ],
      'idea_3': [
        IdeaComment(
          id: 'c_4',
          ideaId: 'idea_3',
          authorId: 'u_lucas',
          authorName: 'Lucas Vance',
          authorHeadline: "Business & CS '26 • State Tech University",
          authorAccentIndex: 4,
          text: 'The sustainability leaderboard per dorm hall is genius for orientation week adoption.',
          createdAt: now.subtract(const Duration(hours: 6)),
        ),
      ],
    };

    _requests = [
      CollabRequest(
        id: 'req_1',
        ideaId: 'idea_3',
        ideaTitle: 'GreenLoop — Dorm Surplus & Textbook Swap Marketplace',
        senderId: 'u_lucas',
        senderName: 'Lucas Vance',
        senderHeadline: "Business & CS '26 • State Tech University",
        receiverId: 'u_aarav',
        receiverName: 'Aarav Mehta',
        role: 'Growth Lead',
        pitchNote: 'I run the campus Entrepreneurship Club newsletter (1.4k subs) and can help launch GreenLoop before finals.',
        status: CollabRequestStatus.pending,
        isInvite: false,
        createdAt: now.subtract(const Duration(hours: 1)),
      ),
      CollabRequest(
        id: 'req_2',
        ideaId: 'idea_2',
        ideaTitle: 'PeerReview AI — Syllabus-Aware Lab & Project Critique',
        senderId: 'u_aarav',
        senderName: 'Aarav Mehta',
        senderHeadline: "Computer Science '27 • State Tech University",
        receiverId: 'u_devon',
        receiverName: 'Devon Brooks',
        role: 'Flutter Dev',
        pitchNote: 'Would love to build the mobile PDF rubric viewer and real-time mentor comment thread.',
        status: CollabRequestStatus.pending,
        isInvite: false,
        createdAt: now.subtract(const Duration(hours: 4)),
      ),
    ];
  }

  late final List<IdeaPost> _ideas;
  late final Map<String, List<IdeaComment>> _commentsByIdea;
  late final List<CollabRequest> _requests;

  final StreamController<List<IdeaPost>> _ideasController =
      StreamController<List<IdeaPost>>.broadcast();
  final Map<String, StreamController<List<IdeaComment>>> _commentControllers = {};
  final StreamController<List<CollabRequest>> _requestsController =
      StreamController<List<CollabRequest>>.broadcast();

  void _notifyIdeas() {
    _ideasController.add(List<IdeaPost>.unmodifiable(_ideas));
  }

  @override
  Stream<List<IdeaPost>> watchIdeas() async* {
    yield List<IdeaPost>.unmodifiable(_ideas);
    yield* _ideasController.stream;
  }

  @override
  Future<void> createIdea(IdeaPost idea) async {
    final created = IdeaPost(
      id: idea.id.isEmpty
          ? 'idea_${DateTime.now().microsecondsSinceEpoch}'
          : idea.id,
      authorId: idea.authorId,
      authorName: idea.authorName,
      authorHeadline: idea.authorHeadline,
      authorAccentIndex: idea.authorAccentIndex,
      title: idea.title,
      hook: idea.hook,
      description: idea.description,
      domain: idea.domain,
      stage: idea.stage,
      neededRoles: idea.neededRoles,
      tags: idea.tags,
      likedBy: idea.likedBy,
      bookmarkedBy: idea.bookmarkedBy,
      collaboratorIds: idea.collaboratorIds,
      commentCount: 0,
      createdAt: DateTime.now(),
    );
    _ideas.insert(0, created);
    _notifyIdeas();
  }

  @override
  Future<void> deleteIdea(String ideaId) async {
    _ideas.removeWhere((i) => i.id == ideaId);
    _commentControllers.remove(ideaId)?.close();
    _commentsByIdea.remove(ideaId);
    _notifyIdeas();
  }

  @override
  Future<void> toggleLike({required String ideaId, required String uid}) async {
    final index = _ideas.indexWhere((i) => i.id == ideaId);
    if (index < 0) return;
    final idea = _ideas[index];
    final nextLikes = List<String>.from(idea.likedBy);
    if (nextLikes.contains(uid)) {
      nextLikes.remove(uid);
    } else {
      nextLikes.add(uid);
    }
    _ideas[index] = idea.copyWith(likedBy: nextLikes);
    _notifyIdeas();
  }

  @override
  Future<void> toggleBookmark({
    required String ideaId,
    required String uid,
  }) async {
    final index = _ideas.indexWhere((i) => i.id == ideaId);
    if (index < 0) return;
    final idea = _ideas[index];
    final nextSaved = List<String>.from(idea.bookmarkedBy);
    if (nextSaved.contains(uid)) {
      nextSaved.remove(uid);
    } else {
      nextSaved.add(uid);
    }
    _ideas[index] = idea.copyWith(bookmarkedBy: nextSaved);
    _notifyIdeas();
  }

  @override
  Stream<List<IdeaComment>> watchComments(String ideaId) async* {
    yield List<IdeaComment>.unmodifiable(_commentsByIdea[ideaId] ?? const []);
    final controller = _commentControllers.putIfAbsent(
      ideaId,
      () => StreamController<List<IdeaComment>>.broadcast(),
    );
    yield* controller.stream;
  }

  @override
  Future<void> addComment({
    required String ideaId,
    required IdeaComment comment,
  }) async {
    final list = _commentsByIdea.putIfAbsent(ideaId, () => []);
    final created = IdeaComment(
      id: 'c_${DateTime.now().microsecondsSinceEpoch}',
      ideaId: ideaId,
      authorId: comment.authorId,
      authorName: comment.authorName,
      authorHeadline: comment.authorHeadline,
      authorAccentIndex: comment.authorAccentIndex,
      text: comment.text,
      createdAt: DateTime.now(),
    );
    list.add(created);
    _commentControllers[ideaId]?.add(List<IdeaComment>.unmodifiable(list));

    final idx = _ideas.indexWhere((i) => i.id == ideaId);
    if (idx >= 0) {
      _ideas[idx] = _ideas[idx].copyWith(commentCount: list.length);
      _notifyIdeas();
    }
  }

  @override
  Stream<List<CollabRequest>> watchRequestsForUser(String uid) async* {
    List<CollabRequest> filter() => _requests
        .where((r) => r.senderId == uid || r.receiverId == uid)
        .toList(growable: false);

    yield filter();
    await for (final _ in _requestsController.stream) {
      yield filter();
    }
  }

  @override
  Future<void> sendCollabRequest(CollabRequest request) async {
    final created = CollabRequest(
      id: 'req_${DateTime.now().microsecondsSinceEpoch}',
      ideaId: request.ideaId,
      ideaTitle: request.ideaTitle,
      senderId: request.senderId,
      senderName: request.senderName,
      senderHeadline: request.senderHeadline,
      receiverId: request.receiverId,
      receiverName: request.receiverName,
      role: request.role,
      pitchNote: request.pitchNote,
      status: CollabRequestStatus.pending,
      isInvite: request.isInvite,
      createdAt: DateTime.now(),
    );
    _requests.insert(0, created);
    _requestsController.add(List<CollabRequest>.unmodifiable(_requests));
  }

  @override
  Future<void> respondToCollabRequest({
    required CollabRequest request,
    required CollabRequestStatus status,
  }) async {
    final idx = _requests.indexWhere((r) => r.id == request.id);
    if (idx < 0) return;
    _requests[idx] = _requests[idx].copyWith(status: status);
    _requestsController.add(List<CollabRequest>.unmodifiable(_requests));

    if (status == CollabRequestStatus.accepted) {
      final ideaIdx = _ideas.indexWhere((i) => i.id == request.ideaId);
      if (ideaIdx >= 0) {
        final teammateId = request.isInvite ? request.receiverId : request.senderId;
        final current = _ideas[ideaIdx];
        if (!current.collaboratorIds.contains(teammateId)) {
          _ideas[ideaIdx] = current.copyWith(
            collaboratorIds: [...current.collaboratorIds, teammateId],
          );
          _notifyIdeas();
        }
      }
    }
  }

  @override
  void dispose() {
    _ideasController.close();
    for (final controller in _commentControllers.values) {
      controller.close();
    }
    _requestsController.close();
  }
}
