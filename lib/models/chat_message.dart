import 'package:cloud_firestore/cloud_firestore.dart';

/// 1-on-1 direct message conversation metadata stored in `chat_threads`.
class ChatThread {
  const ChatThread({
    required this.id,
    required this.participantIds,
    required this.participantNames,
    required this.participantHeadlines,
    required this.participantAccents,
    required this.lastMessage,
    required this.lastSenderId,
    required this.updatedAt,
    this.unreadCounts = const {},
  });

  final String id;
  final List<String> participantIds;
  final Map<String, String> participantNames;
  final Map<String, String> participantHeadlines;
  final Map<String, int> participantAccents;
  final String lastMessage;
  final String lastSenderId;
  final DateTime updatedAt;
  final Map<String, int> unreadCounts;

  /// Deterministic thread document ID for any two users.
  static String threadIdFor(String uidA, String uidB) {
    final ids = [uidA, uidB]..sort();
    return '${ids.first}_${ids.last}';
  }

  String peerIdFor(String myUid) =>
      participantIds.firstWhere((id) => id != myUid, orElse: () => myUid);

  String peerNameFor(String myUid) =>
      participantNames[peerIdFor(myUid)] ?? 'Campus Builder';

  String peerHeadlineFor(String myUid) =>
      participantHeadlines[peerIdFor(myUid)] ?? '';

  int peerAccentFor(String myUid) =>
      participantAccents[peerIdFor(myUid)] ?? 0;

  int unreadCountFor(String uid) {
    if (unreadCounts.containsKey(uid)) {
      return unreadCounts[uid] ?? 0;
    }
    return (lastMessage.isNotEmpty &&
            lastSenderId.isNotEmpty &&
            lastSenderId != uid)
        ? 1
        : 0;
  }

  ChatThread copyWith({
    String? lastMessage,
    String? lastSenderId,
    DateTime? updatedAt,
    Map<String, int>? unreadCounts,
  }) {
    return ChatThread(
      id: id,
      participantIds: participantIds,
      participantNames: participantNames,
      participantHeadlines: participantHeadlines,
      participantAccents: participantAccents,
      lastMessage: lastMessage ?? this.lastMessage,
      lastSenderId: lastSenderId ?? this.lastSenderId,
      updatedAt: updatedAt ?? this.updatedAt,
      unreadCounts: unreadCounts ?? this.unreadCounts,
    );
  }

  Map<String, dynamic> toMap({bool useServerTimestamp = false}) {
    return {
      'participantIds': participantIds,
      'participantNames': participantNames,
      'participantHeadlines': participantHeadlines,
      'participantAccents': participantAccents,
      'lastMessage': lastMessage,
      'lastSenderId': lastSenderId,
      'unreadCounts': unreadCounts,
      'updatedAt': useServerTimestamp
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(updatedAt),
    };
  }

  factory ChatThread.fromMap(Map<String, dynamic> map, {required String id}) {
    final rawUpdated = map['updatedAt'];
    DateTime parsedDate = DateTime.now();
    if (rawUpdated is Timestamp) {
      parsedDate = rawUpdated.toDate();
    } else if (rawUpdated is DateTime) {
      parsedDate = rawUpdated;
    }

    final rawNames = map['participantNames'] as Map? ?? const {};
    final parsedNames = <String, String>{};
    for (final entry in rawNames.entries) {
      parsedNames[entry.key.toString()] = entry.value?.toString() ?? 'Builder';
    }

    final rawHeadlines = map['participantHeadlines'] as Map? ?? const {};
    final parsedHeadlines = <String, String>{};
    for (final entry in rawHeadlines.entries) {
      parsedHeadlines[entry.key.toString()] = entry.value?.toString() ?? '';
    }

    final rawAccents = map['participantAccents'] as Map? ?? const {};
    final parsedAccents = <String, int>{};
    for (final entry in rawAccents.entries) {
      parsedAccents[entry.key.toString()] = (entry.value as num?)?.toInt() ?? 0;
    }

    final rawUnread = map['unreadCounts'] as Map? ?? const {};
    final parsedUnread = <String, int>{};
    for (final entry in rawUnread.entries) {
      parsedUnread[entry.key.toString()] = (entry.value as num?)?.toInt() ?? 0;
    }

    return ChatThread(
      id: id,
      participantIds: (map['participantIds'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      participantNames: parsedNames,
      participantHeadlines: parsedHeadlines,
      participantAccents: parsedAccents,
      lastMessage: (map['lastMessage'] as String?) ?? '',
      lastSenderId: (map['lastSenderId'] as String?) ?? '',
      updatedAt: parsedDate,
      unreadCounts: parsedUnread,
    );
  }
}

/// Individual message stored in `chat_threads/{threadId}/messages`.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.threadId,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String threadId;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime createdAt;

  Map<String, dynamic> toMap({bool useServerTimestamp = false}) {
    return {
      'threadId': threadId,
      'senderId': senderId,
      'senderName': senderName,
      'text': text,
      'createdAt': useServerTimestamp
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt),
    };
  }

  factory ChatMessage.fromMap(
    Map<String, dynamic> map, {
    required String id,
    required String threadId,
  }) {
    final rawCreated = map['createdAt'];
    DateTime parsedDate = DateTime.now();
    if (rawCreated is Timestamp) {
      parsedDate = rawCreated.toDate();
    } else if (rawCreated is DateTime) {
      parsedDate = rawCreated;
    }

    return ChatMessage(
      id: id,
      threadId: (map['threadId'] as String?) ?? threadId,
      senderId: (map['senderId'] as String?) ?? '',
      senderName: (map['senderName'] as String?) ?? 'Builder',
      text: (map['text'] as String?) ?? '',
      createdAt: parsedDate,
    );
  }
}
