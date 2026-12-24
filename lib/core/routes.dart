import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/enums.dart';
import '../screens/login_screen.dart';
import '../screens/shell/role_shell.dart';
import 'app_state.dart';

abstract final class AppRoutes {
  static const String login = '/';
  static const String student = '/student';
  static const String teacher = '/teacher';
  static const String admin = '/admin';

  static String forRole(UserRole role) => switch (role) {
        UserRole.student => student,
        UserRole.teacher => teacher,
        UserRole.admin => admin,
      };

  static UserRole? roleOf(String? route) => switch (route) {
        student => UserRole.student,
        teacher => UserRole.teacher,
        admin => UserRole.admin,
        _ => null,
      };

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final UserRole? role = roleOf(settings.name);
    return MaterialPageRoute<void>(
      settings: RouteSettings(name: role == null ? login : settings.name),
      builder: (_) => role == null ? const LoginScreen() : _RoleGuard(role: role),
    );
  }

  /// Opens the shell of the logged-in user, clearing the history.
  static void goHome(BuildContext context, UserRole role) =>
      Navigator.of(context).pushNamedAndRemoveUntil(forRole(role), (_) => false);

  static void goLogin(BuildContext context) =>
      Navigator.of(context).pushNamedAndRemoveUntil(login, (_) => false);
}

/// Shows the shell only to the matching role; anyone else sees the login.
class _RoleGuard extends StatelessWidget {
  const _RoleGuard({required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final UserRole? current = context.select<AppState, UserRole?>((AppState s) => s.currentRole);
    return current == role ? RoleShell(role: role) : const LoginScreen();
  }
}
