import 'package:cloud_firestore/cloud_firestore.dart';

/// Comment on an idea post (`ideas/{ideaId}/comments`).
class IdeaComment {
  const IdeaComment({
    required this.id,
    required this.ideaId,
    required this.authorId,
    required this.authorName,
    required this.authorHeadline,
    required this.authorAccentIndex,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String ideaId;
  final String authorId;
  final String authorName;
  final String authorHeadline;
  final int authorAccentIndex;
  final String text;
  final DateTime createdAt;

  Map<String, dynamic> toMap({bool useServerTimestamp = false}) {
    return {
      'ideaId': ideaId,
      'authorId': authorId,
      'authorName': authorName,
      'authorHeadline': authorHeadline,
      'authorAccentIndex': authorAccentIndex,
      'text': text,
      'createdAt': useServerTimestamp
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt),
    };
  }

  factory IdeaComment.fromMap(
    Map<String, dynamic> map, {
    required String id,
    required String ideaId,
  }) {
    final rawCreatedAt = map['createdAt'];
    DateTime parsedDate = DateTime.now();
    if (rawCreatedAt is Timestamp) {
      parsedDate = rawCreatedAt.toDate();
    } else if (rawCreatedAt is DateTime) {
      parsedDate = rawCreatedAt;
    }

    return IdeaComment(
      id: id,
      ideaId: (map['ideaId'] as String?) ?? ideaId,
      authorId: (map['authorId'] as String?) ?? '',
      authorName: (map['authorName'] as String?) ?? 'Student',
      authorHeadline: (map['authorHeadline'] as String?) ?? '',
      authorAccentIndex: (map['authorAccentIndex'] as int?) ?? 0,
      text: (map['text'] as String?) ?? '',
      createdAt: parsedDate,
    );
  }
}
