import 'package:cloud_firestore/cloud_firestore.dart';

/// Maturity stage of a student's idea pitch.
enum IdeaStage {
  spark('Spark', 'Early concept & validation'),
  prototype('Prototype', 'Wireframes or PoC underway'),
  mvp('MVP', 'Working build, seeking polish'),
  launched('Launched', 'Live with campus users');

  const IdeaStage(this.label, this.subtitle);
  final String label;
  final String subtitle;

  static IdeaStage fromName(String? value) {
    return IdeaStage.values.firstWhere(
      (stage) => stage.name == value,
      orElse: () => IdeaStage.spark,
    );
  }
}

/// Core idea pitch model stored in Cloud Firestore `ideas` collection.
class IdeaPost {
  const IdeaPost({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorHeadline,
    required this.authorAccentIndex,
    required this.title,
    required this.hook,
    required this.description,
    required this.domain,
    required this.stage,
    required this.neededRoles,
    required this.tags,
    required this.likedBy,
    required this.bookmarkedBy,
    required this.collaboratorIds,
    required this.commentCount,
    required this.createdAt,
  });

  final String id;
  final String authorId;
  final String authorName;
  final String authorHeadline;
  final int authorAccentIndex;
  final String title;
  final String hook;
  final String description;
  final String domain;
  final IdeaStage stage;
  final List<String> neededRoles;
  final List<String> tags;
  final List<String> likedBy;
  final List<String> bookmarkedBy;
  final List<String> collaboratorIds;
  final int commentCount;
  final DateTime createdAt;

  bool isLikedBy(String uid) => likedBy.contains(uid);
  bool isBookmarkedBy(String uid) => bookmarkedBy.contains(uid);
  bool isCollaborator(String uid) => collaboratorIds.contains(uid);

  IdeaPost copyWith({
    String? title,
    String? hook,
    String? description,
    String? domain,
    IdeaStage? stage,
    List<String>? neededRoles,
    List<String>? tags,
    List<String>? likedBy,
    List<String>? bookmarkedBy,
    List<String>? collaboratorIds,
    int? commentCount,
  }) {
    return IdeaPost(
      id: id,
      authorId: authorId,
      authorName: authorName,
      authorHeadline: authorHeadline,
      authorAccentIndex: authorAccentIndex,
      title: title ?? this.title,
      hook: hook ?? this.hook,
      description: description ?? this.description,
      domain: domain ?? this.domain,
      stage: stage ?? this.stage,
      neededRoles: neededRoles ?? this.neededRoles,
      tags: tags ?? this.tags,
      likedBy: likedBy ?? this.likedBy,
      bookmarkedBy: bookmarkedBy ?? this.bookmarkedBy,
      collaboratorIds: collaboratorIds ?? this.collaboratorIds,
      commentCount: commentCount ?? this.commentCount,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap({bool useServerTimestamp = false}) {
    return {
      'authorId': authorId,
      'authorName': authorName,
      'authorHeadline': authorHeadline,
      'authorAccentIndex': authorAccentIndex,
      'title': title,
      'hook': hook,
      'description': description,
      'domain': domain,
      'stage': stage.name,
      'neededRoles': neededRoles,
      'tags': tags,
      'likedBy': likedBy,
      'bookmarkedBy': bookmarkedBy,
      'collaboratorIds': collaboratorIds,
      'commentCount': commentCount,
      'createdAt': useServerTimestamp
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt),
    };
  }

  factory IdeaPost.fromMap(Map<String, dynamic> map, {required String id}) {
    final rawCreatedAt = map['createdAt'];
    DateTime parsedDate = DateTime.now();
    if (rawCreatedAt is Timestamp) {
      parsedDate = rawCreatedAt.toDate();
    } else if (rawCreatedAt is DateTime) {
      parsedDate = rawCreatedAt;
    }

    return IdeaPost(
      id: id,
      authorId: (map['authorId'] as String?) ?? '',
      authorName: (map['authorName'] as String?) ?? 'Student Builder',
      authorHeadline: (map['authorHeadline'] as String?) ?? 'Campus Innovator',
      authorAccentIndex: (map['authorAccentIndex'] as int?) ?? 0,
      title: (map['title'] as String?) ?? '',
      hook: (map['hook'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      domain: (map['domain'] as String?) ?? 'Campus Tech',
      stage: IdeaStage.fromName(map['stage'] as String?),
      neededRoles: List<String>.from(map['neededRoles'] as List? ?? const []),
      tags: List<String>.from(map['tags'] as List? ?? const []),
      likedBy: List<String>.from(map['likedBy'] as List? ?? const []),
      bookmarkedBy: List<String>.from(map['bookmarkedBy'] as List? ?? const []),
      collaboratorIds: List<String>.from(map['collaboratorIds'] as List? ?? const []),
      commentCount: (map['commentCount'] as int?) ?? 0,
      createdAt: parsedDate,
    );
  }

  factory IdeaPost.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    return IdeaPost.fromMap(doc.data() ?? const {}, id: doc.id);
  }
}
