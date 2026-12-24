/// Shared enums for the domain model.
library;

enum UserRole { student, teacher, admin }

enum RequestStatus { draft, pending, teacherReview, approved, rejected, adminAssigned }

/// How a student group expressed its request.
enum RequestType { existingTopic, directTeacher, proposedTopic }

enum TopicStatus { pendingApproval, approved, rejected, closed }

enum AllocationMethod { stableMarriage, lp, hybrid }

/// Academic-year phases, in chronological order.
enum AppPhase { topicSubmission, studentRequests, teacherReview, allocation, defense }

extension RequestStatusX on RequestStatus {
  /// Waiting for a decision (teacher or admin).
  bool get isActive => this == RequestStatus.pending || this == RequestStatus.teacherReview;

  /// A supervisor has been attached to the group.
  bool get isAssigned => this == RequestStatus.approved || this == RequestStatus.adminAssigned;
}
