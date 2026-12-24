import 'package:material_ui/material_ui.dart';

import '../shell/shell_section.dart';
import 'incoming_requests_page.dart';
import 'supervision_page.dart';
import 'teacher_dashboard_page.dart';
import 'teacher_profile_page.dart';
import 'teacher_topics_page.dart';

final List<ShellSection> teacherSections = <ShellSection>[
  ShellSection(
    id: 'overview',
    icon: Icons.dashboard_outlined,
    selectedIcon: Icons.dashboard_rounded,
    labelKey: 'nav.overview',
    builder: (_) => const TeacherDashboardPage(),
  ),
  ShellSection(
    id: 'requests',
    icon: Icons.inbox_outlined,
    selectedIcon: Icons.inbox_rounded,
    labelKey: 'nav.incoming',
    builder: (_) => const IncomingRequestsPage(),
  ),
  ShellSection(
    id: 'topics',
    icon: Icons.library_books_outlined,
    selectedIcon: Icons.library_books_rounded,
    labelKey: 'nav.myTopics',
    builder: (_) => const TeacherTopicsPage(),
  ),
  ShellSection(
    id: 'supervision',
    icon: Icons.groups_outlined,
    selectedIcon: Icons.groups_rounded,
    labelKey: 'nav.supervision',
    builder: (_) => const SupervisionPage(),
  ),
  ShellSection(
    id: 'profile',
    icon: Icons.person_outline_rounded,
    selectedIcon: Icons.person_rounded,
    labelKey: 'nav.profile',
    builder: (_) => const TeacherProfilePage(),
  ),
];
