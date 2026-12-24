import 'defense_slot.dart';
import 'enums.dart';

class UploadedFile {
  const UploadedFile({required this.name, required this.sizeBytes, required this.date});

  final String name;
  final int sizeBytes;
  final DateTime date;

  String get readableSize {
    if (sizeBytes >= 1024 * 1024) return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    if (sizeBytes >= 1024) return '${(sizeBytes / 1024).toStringAsFixed(0)} KB';
    return '$sizeBytes B';
  }
}

/// A student group (1–3 students) looking for a graduation project.
///
/// Mutable on purpose: only [AppState] changes it, then notifies listeners.
class StudentGroup {
  StudentGroup({
    required this.id,
    required this.groupName,
    required this.leaderName,
    required this.studentId,
    required List<String> members,
    required this.specialty,
    List<String> preferenceTopicIds = const <String>[],
    List<String> preferenceTeacherIds = const <String>[],
    this.requestType,
    this.requestedTopicId,
    this.requestedTeacherId,
    this.proposedTopicTitle,
    this.proposedTopicDesc,
    this.proposedTopicRequirements,
    this.delegateTeacherToAdmin = false,
    this.requestStatus = RequestStatus.draft,
    this.rejectionReason,
    this.assignedTopicId,
    this.assignedTeacherId,
    this.progressPercent = 0,
    List<UploadedFile> uploadedFiles = const <UploadedFile>[],
    List<String> teacherNotes = const <String>[],
    this.defenseInfo,
    this.submittedAt,
  })  : members = List<String>.of(members),
        preferenceTopicIds = List<String>.of(preferenceTopicIds),
        preferenceTeacherIds = List<String>.of(preferenceTeacherIds),
        uploadedFiles = List<UploadedFile>.of(uploadedFiles),
        teacherNotes = List<String>.of(teacherNotes);

  static const int maxMembers = 3;
  static const int maxPreferences = 5;

  final String id;
  String groupName;
  String leaderName;
  String studentId;

  /// All member names, leader included.
  final List<String> members;
  String specialty;

  /// Ordered: index 0 is the first choice.
  List<String> preferenceTopicIds;

  /// Ordered: index 0 is the first choice.
  List<String> preferenceTeacherIds;

  RequestType? requestType;

  /// Topic targeted by the current request (existing-topic requests).
  String? requestedTopicId;

  /// Teacher who must review the current request (null when delegated to admin).
  String? requestedTeacherId;

  String? proposedTopicTitle;
  String? proposedTopicDesc;
  String? proposedTopicRequirements;
  bool delegateTeacherToAdmin;

  RequestStatus requestStatus;
  String? rejectionReason;
  String? assignedTopicId;
  String? assignedTeacherId;
  int progressPercent;
  final List<UploadedFile> uploadedFiles;
  final List<String> teacherNotes;
  DefenseSlot? defenseInfo;
  DateTime? submittedAt;

  bool get hasSupervisor => assignedTeacherId != null;

  /// Delegated to the administration and still waiting for a supervisor.
  bool get isDelegatedPending =>
      delegateTeacherToAdmin && assignedTeacherId == null && requestStatus.isActive;
}
