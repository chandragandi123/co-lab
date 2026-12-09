import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a student builder profile on CO-LAB.
class StudentProfile {
  const StudentProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.college,
    required this.major,
    required this.gradYear,
    required this.bio,
    required this.skills,
    required this.openToCollab,
    required this.accentIndex,
    this.verified = true,
    this.followerIds = const [],
    this.followingIds = const [],
  });

  final String uid;
  final String name;
  final String email;
  final String college;
  final String major;
  final String gradYear;
  final String bio;
  final List<String> skills;
  final bool openToCollab;
  final int accentIndex;
  final bool verified;
  final List<String> followerIds;
  final List<String> followingIds;

  String get headline => "$major '$gradYear • $college";

  bool isFollowedBy(String uid) => followerIds.contains(uid);

  /// True when either builder follows the other, unlocking direct 1-on-1 chat.
  bool canChatWith(StudentProfile other) =>
      uid != other.uid &&
      (followingIds.contains(other.uid) ||
          followerIds.contains(other.uid) ||
          other.followerIds.contains(uid) ||
          other.followingIds.contains(uid));

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  StudentProfile copyWith({
    String? name,
    String? email,
    String? college,
    String? major,
    String? gradYear,
    String? bio,
    List<String>? skills,
    bool? openToCollab,
    int? accentIndex,
    bool? verified,
    List<String>? followerIds,
    List<String>? followingIds,
  }) {
    return StudentProfile(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      college: college ?? this.college,
      major: major ?? this.major,
      gradYear: gradYear ?? this.gradYear,
      bio: bio ?? this.bio,
      skills: skills ?? this.skills,
      openToCollab: openToCollab ?? this.openToCollab,
      accentIndex: accentIndex ?? this.accentIndex,
      verified: verified ?? this.verified,
      followerIds: followerIds ?? this.followerIds,
      followingIds: followingIds ?? this.followingIds,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'college': college,
      'major': major,
      'gradYear': gradYear,
      'bio': bio,
      'skills': skills,
      'openToCollab': openToCollab,
      'accentIndex': accentIndex,
      'verified': verified,
      'followerIds': followerIds,
      'followingIds': followingIds,
    };
  }

  factory StudentProfile.fromMap(Map<String, dynamic> map, {String? docId}) {
    return StudentProfile(
      uid: (map['uid'] as String?) ?? docId ?? '',
      name: (map['name'] as String?) ?? 'Campus Builder',
      email: (map['email'] as String?) ?? '',
      college: (map['college'] as String?) ?? 'University',
      major: (map['major'] as String?) ?? 'Computer Science',
      gradYear: (map['gradYear'] as String?) ?? '27',
      bio: (map['bio'] as String?) ?? '',
      skills: List<String>.from(map['skills'] as List? ?? const []),
      openToCollab: (map['openToCollab'] as bool?) ?? true,
      accentIndex: (map['accentIndex'] as int?) ?? 0,
      verified: (map['verified'] as bool?) ?? true,
      followerIds: List<String>.from(map['followerIds'] as List? ?? const []),
      followingIds: List<String>.from(map['followingIds'] as List? ?? const []),
    );
  }

  factory StudentProfile.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    return StudentProfile.fromMap(doc.data() ?? const {}, docId: doc.id);
  }
}
