import 'package:material_ui/material_ui.dart';

import '../../models/enums.dart';
import '../admin/admin_sections.dart';
import '../student/student_sections.dart';
import '../teacher/teacher_sections.dart';

/// One navigation entry of a role dashboard.
class ShellSection {
  const ShellSection({
    required this.id,
    required this.icon,
    required this.selectedIcon,
    required this.labelKey,
    required this.builder,
  });

  final String id;
  final IconData icon;
  final IconData selectedIcon;

  /// Translation key of the navigation label (also used as page title).
  final String labelKey;
  final WidgetBuilder builder;

  static List<ShellSection> forRole(UserRole role) => switch (role) {
        UserRole.student => studentSections,
        UserRole.teacher => teacherSections,
        UserRole.admin => adminSections,
      };
}
