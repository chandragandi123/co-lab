import 'package:cloud_firestore/cloud_firestore.dart';

enum CollabRequestStatus {
  pending('Pending'),
  accepted('Accepted'),
  declined('Declined');

  const CollabRequestStatus(this.label);
  final String label;

  static CollabRequestStatus fromName(String? value) {
    return CollabRequestStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => CollabRequestStatus.pending,
    );
  }
}

/// Collaboration request or builder invitation stored in `collaboration_requests`.
class CollabRequest {
  const CollabRequest({
    required this.id,
    required this.ideaId,
    required this.ideaTitle,
    required this.senderId,
    required this.senderName,
    required this.senderHeadline,
    required this.receiverId,
    required this.receiverName,
    required this.role,
    required this.pitchNote,
    required this.status,
    required this.isInvite,
    required this.createdAt,
  });

  final String id;
  final String ideaId;
  final String ideaTitle;
  final String senderId;
  final String senderName;
  final String senderHeadline;
  final String receiverId;
  final String receiverName;
  final String role;
  final String pitchNote;
  final CollabRequestStatus status;
  final bool isInvite;
  final DateTime createdAt;

  CollabRequest copyWith({CollabRequestStatus? status}) {
    return CollabRequest(
      id: id,
      ideaId: ideaId,
      ideaTitle: ideaTitle,
      senderId: senderId,
      senderName: senderName,
      senderHeadline: senderHeadline,
      receiverId: receiverId,
      receiverName: receiverName,
      role: role,
      pitchNote: pitchNote,
      status: status ?? this.status,
      isInvite: isInvite,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap({bool useServerTimestamp = false}) {
    return {
      'ideaId': ideaId,
      'ideaTitle': ideaTitle,
      'senderId': senderId,
      'senderName': senderName,
      'senderHeadline': senderHeadline,
      'receiverId': receiverId,
      'receiverName': receiverName,
      'role': role,
      'pitchNote': pitchNote,
      'status': status.name,
      'isInvite': isInvite,
      'createdAt': useServerTimestamp
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt),
    };
  }

  factory CollabRequest.fromMap(Map<String, dynamic> map, {required String id}) {
    final rawCreatedAt = map['createdAt'];
    DateTime parsedDate = DateTime.now();
    if (rawCreatedAt is Timestamp) {
      parsedDate = rawCreatedAt.toDate();
    } else if (rawCreatedAt is DateTime) {
      parsedDate = rawCreatedAt;
    }

    return CollabRequest(
      id: id,
      ideaId: (map['ideaId'] as String?) ?? '',
      ideaTitle: (map['ideaTitle'] as String?) ?? '',
      senderId: (map['senderId'] as String?) ?? '',
      senderName: (map['senderName'] as String?) ?? '',
      senderHeadline: (map['senderHeadline'] as String?) ?? '',
      receiverId: (map['receiverId'] as String?) ?? '',
      receiverName: (map['receiverName'] as String?) ?? '',
      role: (map['role'] as String?) ?? 'Builder',
      pitchNote: (map['pitchNote'] as String?) ?? '',
      status: CollabRequestStatus.fromName(map['status'] as String?),
      isInvite: (map['isInvite'] as bool?) ?? false,
      createdAt: parsedDate,
    );
  }
}
