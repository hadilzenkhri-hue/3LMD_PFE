import 'enums.dart';

class PhaseConfig {
  PhaseConfig({required this.phase, required this.deadline, this.isOpen = false});

  final AppPhase phase;
  DateTime deadline;
  bool isOpen;
}

/// Demo login account.
class DemoAccount {
  const DemoAccount({
    required this.email,
    required this.password,
    required this.role,
    required this.linkedId,
  });

  final String email;
  final String password;
  final UserRole role;

  /// Group id for students, teacher id for teachers, 'admin' for the admin.
  final String linkedId;
}
