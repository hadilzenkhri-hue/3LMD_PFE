import 'enums.dart';

/// A project topic proposed by a teacher.
class Topic {
  Topic({
    required this.id,
    required this.title,
    required this.description,
    required this.requirements,
    required this.specialty,
    required this.teacherId,
    this.maxStudents = 3,
    this.status = TopicStatus.pendingApproval,
    this.assignedGroupId,
    this.rejectionReason,
    this.adminNote,
  });

  final String id;
  String title;
  String description;
  String requirements;
  String specialty;
  final String teacherId;
  int maxStudents;
  TopicStatus status;
  String? assignedGroupId;
  String? rejectionReason;

  /// Modification requested by the administration, if any.
  String? adminNote;

  bool get isAvailable => status == TopicStatus.approved && assignedGroupId == null;
}
