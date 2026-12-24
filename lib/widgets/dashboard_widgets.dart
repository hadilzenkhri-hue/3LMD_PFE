import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../core/l10n/app_localizations.dart';
import '../core/l10n/localized_text.dart';
import '../core/theme/app_colors.dart';
import '../models/teacher.dart';

/// Shows an [ActionResult] as a snackbar (red for failures).
void showResult(BuildContext context, ActionResult result) {
  final StatusColors colors =
      Theme.of(context).extension<StatusColors>() ?? StatusColors.light;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 16),
        backgroundColor: result.success ? null : colors.rejected,
        content: Text(
          result.message.resolve(context.l10n),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
}

/// Pick a stable direction for mixed Arabic / Latin content and numeric values.
TextDirection textDirectionFor(String value, TextDirection fallback) {
  final Match? arabic = RegExp(r'[\u0600-\u06FF]').firstMatch(value);
  final Match? latin = RegExp(r'[A-Za-z]').firstMatch(value);
  if (arabic == null && latin == null) return TextDirection.ltr;
  if (arabic == null) return TextDirection.ltr;
  if (latin == null) return TextDirection.rtl;
  return arabic.start < latin.start ? TextDirection.rtl : TextDirection.ltr;
}

String formatDate(BuildContext context, DateTime d) =>
    DateFormat.yMMMd(context.l10n.locale.toLanguageTag()).format(d);

String formatDateTime(BuildContext context, DateTime d) =>
    DateFormat.yMMMd(context.l10n.locale.toLanguageTag()).add_Hm().format(d);

/// Scrollable page with a header, optional actions and content blocks.
class SectionPage extends StatelessWidget {
  const SectionPage({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const <Widget>[],
    required this.children,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: <Widget>[
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (subtitle != null) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
            if (actions.isNotEmpty)
              Wrap(spacing: 8, runSpacing: 8, children: actions),
          ],
        ),
        const SizedBox(height: 20),
        for (int i = 0; i < children.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 16),
          children[i],
        ],
      ],
    );
  }
}

/// Responsive grid of [StatCard]s (1–4 columns).
class StatGrid extends StatelessWidget {
  const StatGrid({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        const double gap = 16;
        final int columns = c.maxWidth >= 1000
            ? 4
            : (c.maxWidth >= 640 ? 2 : 1);
        final double width = (c.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: <Widget>[
            for (final Widget child in children)
              SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.icon,
    required this.label,
    this.value,
    this.valueWidget,
    this.color,
  }) : assert(value != null || valueWidget != null);

  final IconData icon;
  final String label;
  final String? value;
  final Widget? valueWidget;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color c = color ?? theme.colorScheme.primary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: c.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: c),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  valueWidget ??
                      Directionality(
                        textDirection: textDirectionFor(
                          value!,
                          Directionality.of(context),
                        ),
                        child: Text(
                          value!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Card with a title row and arbitrary content.
class InfoCard extends StatelessWidget {
  const InfoCard({
    super.key,
    required this.title,
    this.icon,
    this.trailing,
    required this.child,
  });

  final String title;
  final IconData? icon;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Icon(icon, size: 20, color: theme.colorScheme.secondary),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Directionality(
                    textDirection: textDirectionFor(
                      title,
                      Directionality.of(context),
                    ),
                    child: Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

/// Label / value line used inside cards.
class InfoLine extends StatelessWidget {
  const InfoLine({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 150,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Directionality(
              textDirection: textDirectionFor(
                value,
                Directionality.of(context),
              ),
              child: Text(
                value,
                textAlign: TextAlign.start,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyHint extends StatelessWidget {
  const EmptyHint({
    super.key,
    required this.text,
    this.icon = Icons.inbox_rounded,
  });

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: <Widget>[
          Icon(icon, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Highlighted box for a rejection reason or an admin note.
class NoticeBox extends StatelessWidget {
  const NoticeBox({
    super.key,
    required this.title,
    required this.text,
    this.isError = true,
  });

  final String title;
  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final StatusColors colors =
        Theme.of(context).extension<StatusColors>() ?? StatusColors.light;
    final Color c = isError ? colors.rejected : colors.pending;
    final TextTheme tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: BorderDirectional(start: BorderSide(color: c, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: tt.labelLarge?.copyWith(
              color: c,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(text, style: tt.bodyMedium),
        ],
      ),
    );
  }
}

/// Load / capacity bar for a teacher.
class CapacityBar extends StatelessWidget {
  const CapacityBar({super.key, required this.teacher});

  final Teacher teacher;

  @override
  Widget build(BuildContext context) {
    final StatusColors colors =
        Theme.of(context).extension<StatusColors>() ?? StatusColors.light;
    final Color c = teacher.isFull
        ? colors.rejected
        : teacher.isNearFull
        ? colors.pending
        : colors.accepted;
    return Row(
      children: <Widget>[
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: teacher.loadRatio.clamp(0, 1).toDouble(),
              minHeight: 8,
              color: c,
              backgroundColor: c.withValues(alpha: 0.15),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            '${teacher.currentLoad}/${teacher.maxCapacity}',
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// Simple progress bar with a percentage.
class ProgressLine extends StatelessWidget {
  const ProgressLine({super.key, required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(value: percent / 100, minHeight: 8),
          ),
        ),
        const SizedBox(width: 10),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            '$percent%',
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
