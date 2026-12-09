import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/chat_message.dart';
import '../models/student_profile.dart';

/// Abstraction for real-time 1-on-1 direct messaging between CO-LAB users.
abstract class ChatRepository {
  Stream<List<ChatThread>> watchThreadsForUser(String uid);
  Stream<List<ChatMessage>> watchMessages(String threadId);
  Future<void> sendMessage({
    required StudentProfile sender,
    required StudentProfile peer,
    required String text,
  });
  Future<void> markThreadRead({
    required String threadId,
    required String uid,
  });
  void dispose();
}

/// Live Cloud Firestore implementation (`chat_threads` + `messages` subcollection).
class FirestoreChatRepository implements ChatRepository {
  FirestoreChatRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _threads =>
      _firestore.collection('chat_threads');

  @override
  Stream<List<ChatThread>> watchThreadsForUser(String uid) {
    return _threads
        .where('participantIds', arrayContains: uid)
        .snapshots()
        .map((snap) {
      final threads = snap.docs
          .map((doc) => ChatThread.fromMap(doc.data(), id: doc.id))
          .toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return threads;
    });
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String threadId) {
    return _threads
        .doc(threadId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map(
                (doc) => ChatMessage.fromMap(
                  doc.data(),
                  id: doc.id,
                  threadId: threadId,
                ),
              )
              .toList(),
        );
  }

  @override
  Future<void> sendMessage({
    required StudentProfile sender,
    required StudentProfile peer,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final threadId = ChatThread.threadIdFor(sender.uid, peer.uid);
    final threadRef = _threads.doc(threadId);
    final msgRef = threadRef.collection('messages').doc();

    final ids = [sender.uid, peer.uid]..sort();
    final thread = ChatThread(
      id: threadId,
      participantIds: ids,
      participantNames: {sender.uid: sender.name, peer.uid: peer.name},
      participantHeadlines: {
        sender.uid: sender.headline,
        peer.uid: peer.headline,
      },
      participantAccents: {
        sender.uid: sender.accentIndex,
        peer.uid: peer.accentIndex,
      },
      lastMessage: trimmed,
      lastSenderId: sender.uid,
      updatedAt: DateTime.now(),
    );

    final message = ChatMessage(
      id: msgRef.id,
      threadId: threadId,
      senderId: sender.uid,
      senderName: sender.name,
      text: trimmed,
      createdAt: DateTime.now(),
    );

    final existingSnap = await threadRef.get();
    final batch = _firestore.batch();
    if (existingSnap.exists) {
      batch.update(threadRef, {
        'participantIds': ids,
        'participantNames': {sender.uid: sender.name, peer.uid: peer.name},
        'participantHeadlines': {
          sender.uid: sender.headline,
          peer.uid: peer.headline,
        },
        'participantAccents': {
          sender.uid: sender.accentIndex,
          peer.uid: peer.accentIndex,
        },
        'lastMessage': trimmed,
        'lastSenderId': sender.uid,
        'updatedAt': FieldValue.serverTimestamp(),
        'unreadCounts.${peer.uid}': FieldValue.increment(1),
        'unreadCounts.${sender.uid}': 0,
      });
    } else {
      final threadData = thread.toMap(useServerTimestamp: true)
        ..['unreadCounts'] = {
          peer.uid: 1,
          sender.uid: 0,
        };
      batch.set(threadRef, threadData);
    }
    batch.set(msgRef, message.toMap(useServerTimestamp: true));
    await batch.commit();
  }

  @override
  Future<void> markThreadRead({
    required String threadId,
    required String uid,
  }) async {
    final docRef = _threads.doc(threadId);
    final snap = await docRef.get();
    if (!snap.exists) return;
    await docRef.update({'unreadCounts.$uid': 0});
  }

  @override
  void dispose() {}
}

/// Real-time in-memory chat repository used by unit and widget tests.
class DemoChatRepository implements ChatRepository {
  DemoChatRepository() {
    final now = DateTime.now();
    final t1 = ChatThread.threadIdFor('u_aarav', 'u_maya');
    final t2 = ChatThread.threadIdFor('u_aarav', 'u_devon');
    _threads = [
      ChatThread(
        id: t1,
        participantIds: const ['u_aarav', 'u_maya'],
        participantNames: const {
          'u_aarav': 'Aarav Mehta',
          'u_maya': 'Maya Lin',
        },
        participantHeadlines: const {
          'u_aarav': "Computer Science '27 • State Tech University",
          'u_maya': "HCI & Design '26 • State Tech University",
        },
        participantAccents: const {'u_aarav': 0, 'u_maya': 1},
        lastMessage: 'Would love to pair on the StudyPulse floor-plan UI!',
        lastSenderId: 'u_maya',
        updatedAt: now.subtract(const Duration(minutes: 14)),
        unreadCounts: const {'u_aarav': 1, 'u_maya': 0},
      ),
      ChatThread(
        id: t2,
        participantIds: const ['u_aarav', 'u_devon'],
        participantNames: const {
          'u_aarav': 'Aarav Mehta',
          'u_devon': 'Devon Brooks',
        },
        participantHeadlines: const {
          'u_aarav': "Computer Science '27 • State Tech University",
          'u_devon': "Data Science '27 • State Tech University",
        },
        participantAccents: const {'u_aarav': 0, 'u_devon': 2},
        lastMessage: 'Let\'s sync tonight on the Flutter rubric viewer.',
        lastSenderId: 'u_aarav',
        updatedAt: now.subtract(const Duration(hours: 2)),
      ),
    ];

    _messagesByThread = {
      t1: [
        ChatMessage(
          id: 'm_1',
          threadId: t1,
          senderId: 'u_aarav',
          senderName: 'Aarav Mehta',
          text: 'Hey Maya! Saw StudyPulse on the Feed — super clean idea.',
          createdAt: now.subtract(const Duration(minutes: 22)),
        ),
        ChatMessage(
          id: 'm_2',
          threadId: t1,
          senderId: 'u_maya',
          senderName: 'Maya Lin',
          text: 'Would love to pair on the StudyPulse floor-plan UI!',
          createdAt: now.subtract(const Duration(minutes: 14)),
        ),
      ],
      t2: [
        ChatMessage(
          id: 'm_3',
          threadId: t2,
          senderId: 'u_aarav',
          senderName: 'Aarav Mehta',
          text: 'Let\'s sync tonight on the Flutter rubric viewer.',
          createdAt: now.subtract(const Duration(hours: 2)),
        ),
      ],
    };
  }

  late final List<ChatThread> _threads;
  late final Map<String, List<ChatMessage>> _messagesByThread;

  final StreamController<List<ChatThread>> _threadsController =
      StreamController<List<ChatThread>>.broadcast();
  final Map<String, StreamController<List<ChatMessage>>> _msgControllers = {};

  @override
  Stream<List<ChatThread>> watchThreadsForUser(String uid) async* {
    List<ChatThread> filtered() => _threads
        .where((t) => t.participantIds.contains(uid))
        .toList(growable: false)
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    yield filtered();
    await for (final _ in _threadsController.stream) {
      yield filtered();
    }
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String threadId) async* {
    yield List<ChatMessage>.unmodifiable(_messagesByThread[threadId] ?? const []);
    final controller = _msgControllers.putIfAbsent(
      threadId,
      () => StreamController<List<ChatMessage>>.broadcast(),
    );
    yield* controller.stream;
  }

  @override
  Future<void> sendMessage({
    required StudentProfile sender,
    required StudentProfile peer,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final threadId = ChatThread.threadIdFor(sender.uid, peer.uid);
    final ids = [sender.uid, peer.uid]..sort();
    final updatedThread = ChatThread(
      id: threadId,
      participantIds: ids,
      participantNames: {sender.uid: sender.name, peer.uid: peer.name},
      participantHeadlines: {
        sender.uid: sender.headline,
        peer.uid: peer.headline,
      },
      participantAccents: {
        sender.uid: sender.accentIndex,
        peer.uid: peer.accentIndex,
      },
      lastMessage: trimmed,
      lastSenderId: sender.uid,
      updatedAt: DateTime.now(),
    );

    final idx = _threads.indexWhere((t) => t.id == threadId);
    final prevUnread = idx >= 0 ? _threads[idx].unreadCounts : const <String, int>{};
    final nextUnread = Map<String, int>.from(prevUnread)
      ..[sender.uid] = 0
      ..[peer.uid] = (prevUnread[peer.uid] ?? 0) + 1;
    final threadWithUnread = updatedThread.copyWith(unreadCounts: nextUnread);
    if (idx >= 0) {
      _threads[idx] = threadWithUnread;
    } else {
      _threads.insert(0, threadWithUnread);
    }
    _threadsController.add(List<ChatThread>.unmodifiable(_threads));

    final msgs = _messagesByThread.putIfAbsent(threadId, () => []);
    msgs.add(
      ChatMessage(
        id: 'm_${DateTime.now().microsecondsSinceEpoch}',
        threadId: threadId,
        senderId: sender.uid,
        senderName: sender.name,
        text: trimmed,
        createdAt: DateTime.now(),
      ),
    );
    _msgControllers[threadId]?.add(List<ChatMessage>.unmodifiable(msgs));
  }

  @override
  Future<void> markThreadRead({
    required String threadId,
    required String uid,
  }) async {
    final idx = _threads.indexWhere((t) => t.id == threadId);
    if (idx < 0) return;
    final nextUnread = Map<String, int>.from(_threads[idx].unreadCounts)
      ..[uid] = 0;
    _threads[idx] = _threads[idx].copyWith(unreadCounts: nextUnread);
    _threadsController.add(List<ChatThread>.unmodifiable(_threads));
  }

  @override
  void dispose() {
    _threadsController.close();
    for (final c in _msgControllers.values) {
      c.close();
    }
  }
}
