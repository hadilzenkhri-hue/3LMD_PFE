import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../models/models.dart';
import '../../widgets/dashboard_widgets.dart';
import '../../widgets/status_badge.dart';
import '../shell/shell_scope.dart';

class TeacherDashboardPage extends StatelessWidget {
  const TeacherDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final Teacher t = s.currentTeacher!;
    final StatusColors sc = Theme.of(context).extension<StatusColors>()!;
    final List<StudentGroup> incoming = s.incomingRequestsFor(t.id);
    final List<Topic> topics = s.topicsOfTeacher(t.id);
    final int approved = topics
        .where((Topic x) => x.status == TopicStatus.approved)
        .length;
    final int pendingTopics = topics
        .where((Topic x) => x.status == TopicStatus.pendingApproval)
        .length;

    return SectionPage(
      title: l10n.t('nav.overview'),
      subtitle: l10n.format('shell.welcome', <String, String>{'name': t.name}),
      children: <Widget>[
        InfoCard(
          key: const Key('capacity-card'),
          title: l10n.t('field.capacity'),
          icon: Icons.speed_rounded,
          trailing: t.isFull
              ? const StatusBadge(
                  status: ProjectStatus.rejected,
                  labelKey: 'teacher.full',
                )
              : (t.isNearFull
                    ? const StatusBadge(
                        status: ProjectStatus.pending,
                        labelKey: 'teacher.nearFull',
                      )
                    : const StatusBadge(
                        status: ProjectStatus.accepted,
                        labelKey: 'teacher.seatsOk',
                      )),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  '${t.currentLoad} / ${t.maxCapacity}',
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(height: 8),
              CapacityBar(teacher: t),
              const SizedBox(height: 8),
              Text(
                l10n.format('field.capacityRange', <String, String>{
                  'min': '${t.minCapacity}',
                  'max': '${t.maxCapacity}',
                }),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (t.isNearFull || t.isFull) ...<Widget>[
                const SizedBox(height: 12),
                NoticeBox(
                  title: l10n.t('card.capacityWarning'),
                  text: l10n.format('notif.capacity.body', <String, String>{
                    'load': '${t.currentLoad}',
                    'max': '${t.maxCapacity}',
                  }),
                  isError: t.isFull,
                ),
              ],
            ],
          ),
        ),
        StatGrid(
          children: <Widget>[
            StatCard(
              icon: Icons.inbox_rounded,
              label: l10n.t('stat.incoming'),
              value: '${incoming.length}',
              color: sc.pending,
            ),
            StatCard(
              icon: Icons.verified_rounded,
              label: l10n.t('stat.approvedTopics'),
              value: '$approved',
              color: sc.accepted,
            ),
            StatCard(
              icon: Icons.hourglass_top_rounded,
              label: l10n.t('stat.pendingTopics'),
              value: '$pendingTopics',
            ),
            StatCard(
              icon: Icons.groups_rounded,
              label: l10n.t('stat.supervised'),
              value: '${s.groupsSupervisedBy(t.id).length}',
              color: Theme.of(context).colorScheme.secondary,
            ),
          ],
        ),
        InfoCard(
          title: l10n.t('card.quickActions'),
          icon: Icons.bolt_rounded,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final (String id, IconData icon, String label)
                  in <(String, IconData, String)>[
                    ('requests', Icons.inbox_rounded, 'nav.incoming'),
                    ('topics', Icons.library_books_rounded, 'nav.myTopics'),
                    ('supervision', Icons.groups_rounded, 'nav.supervision'),
                    ('profile', Icons.person_rounded, 'nav.profile'),
                  ])
                OutlinedButton.icon(
                  key: Key('quick-$id'),
                  onPressed: () => ShellScope.navigate(context, id),
                  icon: Icon(icon, size: 18),
                  label: Text(l10n.t(label)),
                ),
            ],
          ),
        ),
        InfoCard(
          title: l10n.format('card.incomingCount', <String, String>{
            'count': '${incoming.length}',
          }),
          icon: Icons.inbox_rounded,
          trailing: TextButton(
            onPressed: () => ShellScope.navigate(context, 'requests'),
            child: Text(l10n.t('action.viewAll')),
          ),
          child: Column(
            children: <Widget>[
              if (incoming.isEmpty) EmptyHint(text: l10n.t('empty.noRequests')),
              for (final StudentGroup g in incoming.take(3))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    child: Icon(Icons.groups_rounded),
                  ),
                  title: Text(g.groupName),
                  subtitle: Text(
                    s.topicById(g.requestedTopicId)?.title ??
                        g.proposedTopicTitle ??
                        '—',
                  ),
                  trailing: StatusBadge.request(g.requestStatus),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
