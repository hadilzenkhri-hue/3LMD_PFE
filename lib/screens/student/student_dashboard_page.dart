import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../models/models.dart';
import '../../widgets/dashboard_widgets.dart';
import '../../widgets/status_badge.dart';
import '../shell/shell_scope.dart';

class StudentDashboardPage extends StatelessWidget {
  const StudentDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final StudentGroup g = s.currentGroup!;
    final StatusColors sc = Theme.of(context).extension<StatusColors>()!;
    final List<NotificationItem> notes = s.visibleNotifications;

    return SectionPage(
      title: l10n.t('nav.overview'),
      subtitle: l10n.format('shell.welcome', <String, String>{'name': g.leaderName}),
      children: <Widget>[
        const PhaseBanner(),
        StatGrid(children: <Widget>[
          StatCard(
            icon: Icons.assignment_rounded,
            label: l10n.t('stat.requestStatus'),
            valueWidget: Align(
              alignment: AlignmentDirectional.centerStart,
              child: StatusBadge.request(g.requestStatus),
            ),
          ),
          StatCard(
            icon: Icons.co_present_rounded,
            label: l10n.t('stat.supervisor'),
            value: s.teacherById(g.assignedTeacherId)?.name ?? '—',
            color: sc.accepted,
          ),
          StatCard(
            icon: Icons.trending_up_rounded,
            label: l10n.t('stat.progress'),
            value: '${g.progressPercent}%',
            color: Theme.of(context).colorScheme.secondary,
          ),
          StatCard(
            icon: Icons.notifications_rounded,
            label: l10n.t('stat.unread'),
            value: '${s.unreadCount}',
            color: sc.pending,
          ),
        ]),
        InfoCard(
          title: l10n.t('card.quickActions'),
          icon: Icons.bolt_rounded,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              _QuickAction(icon: Icons.travel_explore_rounded, labelKey: 'nav.explore', section: 'explore'),
              _QuickAction(icon: Icons.edit_document, labelKey: 'nav.submit', section: 'submit'),
              _QuickAction(icon: Icons.assignment_rounded, labelKey: 'nav.myRequest', section: 'status'),
              _QuickAction(icon: Icons.work_rounded, labelKey: 'nav.workspace', section: 'workspace'),
              _QuickAction(icon: Icons.event_rounded, labelKey: 'nav.defense', section: 'defense'),
            ],
          ),
        ),
        InfoCard(
          title: l10n.t('card.myGroup'),
          icon: Icons.groups_rounded,
          trailing: StatusBadge.request(g.requestStatus),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              InfoLine(label: l10n.t('field.groupName'), value: g.groupName),
              InfoLine(label: l10n.t('field.specialty'), value: g.specialty),
              InfoLine(label: l10n.t('field.members'), value: g.members.join(l10n.isArabic ? '، ' : ', ')),
              InfoLine(
                label: l10n.t('field.topic'),
                value: s.topicById(g.assignedTopicId ?? g.requestedTopicId)?.title ?? g.proposedTopicTitle ?? '—',
              ),
            ],
          ),
        ),
        InfoCard(
          title: l10n.t('card.latestNotifications'),
          icon: Icons.notifications_rounded,
          trailing: TextButton(
            key: const Key('dashboard-mark-read'),
            onPressed: s.unreadCount == 0 ? null : () => showResult(context, s.markAllNotificationsRead()),
            child: Text(l10n.t('shell.markAllRead')),
          ),
          child: Column(
            children: <Widget>[
              if (notes.isEmpty) EmptyHint(text: l10n.t('shell.noNotifications')),
              for (final NotificationItem n in notes.take(3))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  onTap: () => s.markNotificationRead(n.id),
                  leading: Icon(
                    n.isRead ? Icons.notifications_none_rounded : Icons.notifications_active_rounded,
                    color: n.isRead ? null : sc.pending,
                  ),
                  title: Text(n.title.resolve(l10n)),
                  subtitle: Text(n.message.resolve(l10n)),
                  trailing: Text(formatDate(context, n.timestamp), style: Theme.of(context).textTheme.bodySmall),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.labelKey, required this.section});

  final IconData icon;
  final String labelKey;
  final String section;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      key: Key('quick-$section'),
      onPressed: () => ShellScope.navigate(context, section),
      icon: Icon(icon, size: 18),
      label: Text(context.l10n.t(labelKey)),
    );
  }
}

/// Active phase with its deadline countdown.
class PhaseBanner extends StatelessWidget {
  const PhaseBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    final PhaseConfig? p = s.activePhase;
    final int days = p == null ? 0 : s.daysLeft(p);

    return Container(
      key: const Key('phase-banner'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          colors: <Color>[cs.primary, Color.lerp(cs.primary, cs.secondary, 0.45)!],
        ),
      ),
      child: Row(
        children: <Widget>[
          Icon(p == null ? Icons.pause_circle_rounded : Icons.timer_rounded, color: cs.onPrimary, size: 36),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  p == null
                      ? l10n.t('banner.noPhase')
                      : l10n.format('banner.phase', <String, String>{'phase': '@phase.${p.phase.name}'}),
                  style: theme.textTheme.titleMedium?.copyWith(color: cs.onPrimary, fontWeight: FontWeight.w800),
                ),
                if (p != null) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    l10n.format('field.deadline', <String, String>{'date': formatDate(context, p.deadline)}),
                    style: theme.textTheme.bodyMedium?.copyWith(color: cs.onPrimary.withValues(alpha: 0.9)),
                  ),
                ],
              ],
            ),
          ),
          if (p != null)
            Column(
              children: <Widget>[
                Text(
                  '$days',
                  style: theme.textTheme.headlineMedium?.copyWith(color: cs.onPrimary, fontWeight: FontWeight.w900),
                ),
                Text(l10n.t('banner.daysLeft'), style: theme.textTheme.labelMedium?.copyWith(color: cs.onPrimary)),
              ],
            ),
        ],
      ),
    );
  }
}
