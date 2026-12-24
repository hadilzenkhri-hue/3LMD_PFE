import 'package:material_ui/material_ui.dart';

import '../core/l10n/app_localizations.dart';
import '../core/l10n/localized_text.dart';
import '../core/theme/app_colors.dart';
import 'dashboard_widgets.dart';

/// Shows a dialog that returns an [ActionResult] (null when cancelled) and
/// displays the result as a snackbar.
Future<ActionResult?> showActionDialog(BuildContext context, WidgetBuilder builder) async {
  final ActionResult? r = await showDialog<ActionResult>(context: context, builder: builder);
  if (r != null && context.mounted) showResult(context, r);
  return r;
}

/// Yes / no confirmation. Returns true when confirmed.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final AppLocalizations l10n = context.l10n;
  final StatusColors sc = Theme.of(context).extension<StatusColors>() ?? StatusColors.light;
  final bool? ok = await showDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => AlertDialog(
      title: Text(title),
      content: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: Text(message)),
      actions: <Widget>[
        TextButton(
          key: const Key('cancel'),
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(l10n.t('action.cancel')),
        ),
        FilledButton(
          key: const Key('confirm'),
          style: destructive ? FilledButton.styleFrom(backgroundColor: sc.rejected) : null,
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Shows an [ActionResult] in a small dialog (used for simulated downloads).
Future<void> showResultDialog(BuildContext context, ActionResult result, {String? titleKey}) {
  final AppLocalizations l10n = context.l10n;
  final StatusColors sc = Theme.of(context).extension<StatusColors>() ?? StatusColors.light;
  return showDialog<void>(
    context: context,
    builder: (BuildContext ctx) => AlertDialog(
      key: const Key('result-dialog'),
      icon: Icon(
        result.success ? Icons.download_done_rounded : Icons.error_outline_rounded,
        color: result.success ? sc.accepted : sc.rejected,
        size: 36,
      ),
      title: Text(l10n.t(titleKey ?? (result.success ? 'dialog.done' : 'dialog.error'))),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Text(result.message.resolve(l10n), textAlign: TextAlign.center),
      ),
      actions: <Widget>[
        FilledButton(
          key: const Key('close-dialog'),
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(l10n.t('action.close')),
        ),
      ],
    ),
  );
}

/// Scrollable, width-limited dialog body with an optional inline error.
class DialogFrame extends StatelessWidget {
  const DialogFrame({
    super.key,
    required this.title,
    required this.children,
    required this.actions,
    this.error,
    this.maxWidth = 560,
  });

  final String title;
  final List<Widget> children;
  final List<Widget> actions;
  final LocalizedText? error;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AlertDialog(
      title: Text(title),
      scrollable: true,
      content: SizedBox(
        width: maxWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (error != null) ...<Widget>[
              NoticeBox(
                key: const Key('dialog-error'),
                title: l10n.t('dialog.error'),
                text: error!.resolve(l10n),
              ),
              const SizedBox(height: 16),
            ],
            ...children,
          ],
        ),
      ),
      actions: actions,
    );
  }
}

/// Spacing helper for form fields in dialogs and pages.
class FieldGap extends StatelessWidget {
  const FieldGap({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox(height: 14);
}
