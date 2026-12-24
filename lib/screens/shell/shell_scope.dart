import 'package:material_ui/material_ui.dart';

import '../../models/enums.dart';

/// Lets section pages switch the active section of the surrounding
/// [RoleShell], optionally passing arguments (e.g. a prefilled form).
class ShellScope extends InheritedWidget {
  const ShellScope({
    super.key,
    required this.goTo,
    required this.arguments,
    required this.serial,
    required super.child,
  });

  final void Function(String sectionId, {Object? arguments}) goTo;

  /// Arguments passed with the last navigation, if any.
  final Object? arguments;

  /// Incremented on every navigation.
  final int serial;

  /// Does not register a dependency: safe in `initState` and callbacks.
  static ShellScope? read(BuildContext context) => context.getInheritedWidgetOfExactType<ShellScope>();

  /// Navigates when inside a shell; does nothing otherwise.
  static void navigate(BuildContext context, String sectionId, {Object? arguments}) =>
      read(context)?.goTo(sectionId, arguments: arguments);

  @override
  bool updateShouldNotify(ShellScope oldWidget) => serial != oldWidget.serial;
}

/// Prefill for the student "Submit request" form.
class SubmitPrefill {
  const SubmitPrefill({required this.mode, this.topicId, this.teacherId});

  final RequestType mode;
  final String? topicId;
  final String? teacherId;
}
