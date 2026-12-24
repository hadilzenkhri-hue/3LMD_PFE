import 'package:material_ui/material_ui.dart';

import '../shell/shell_section.dart';
import 'defense_page.dart';
import 'explore_page.dart';
import 'request_status_page.dart';
import 'student_dashboard_page.dart';
import 'submit_request_page.dart';
import 'workspace_page.dart';

final List<ShellSection> studentSections = <ShellSection>[
  ShellSection(
    id: 'overview',
    icon: Icons.dashboard_outlined,
    selectedIcon: Icons.dashboard_rounded,
    labelKey: 'nav.overview',
    builder: (_) => const StudentDashboardPage(),
  ),
  ShellSection(
    id: 'explore',
    icon: Icons.travel_explore_outlined,
    selectedIcon: Icons.travel_explore_rounded,
    labelKey: 'nav.explore',
    builder: (_) => const ExplorePage(),
  ),
  ShellSection(
    id: 'submit',
    icon: Icons.edit_document,
    selectedIcon: Icons.edit_document,
    labelKey: 'nav.submit',
    builder: (_) => const SubmitRequestPage(),
  ),
  ShellSection(
    id: 'status',
    icon: Icons.assignment_outlined,
    selectedIcon: Icons.assignment_rounded,
    labelKey: 'nav.myRequest',
    builder: (_) => const RequestStatusPage(),
  ),
  ShellSection(
    id: 'workspace',
    icon: Icons.work_outline_rounded,
    selectedIcon: Icons.work_rounded,
    labelKey: 'nav.workspace',
    builder: (_) => const WorkspacePage(),
  ),
  ShellSection(
    id: 'defense',
    icon: Icons.event_outlined,
    selectedIcon: Icons.event_rounded,
    labelKey: 'nav.defense',
    builder: (_) => const StudentDefensePage(),
  ),
];
