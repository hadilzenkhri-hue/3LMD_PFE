import '../core/l10n/localized_text.dart';
import 'enums.dart';

class NotificationItem {
  NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.timestamp,
    required this.roleTarget,
    this.targetId,
    this.isRead = false,
  });

  final String id;

  /// Stored as translation keys so notifications follow the UI language.
  final LocalizedText title;
  final LocalizedText message;
  final DateTime timestamp;
  final UserRole roleTarget;

  /// Group id (students) or teacher id (teachers); null = everyone with [roleTarget].
  final String? targetId;
  bool isRead;
}
