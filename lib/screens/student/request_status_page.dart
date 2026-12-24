import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../models/models.dart';
import '../../widgets/dashboard_widgets.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/status_badge.dart';
import '../shell/shell_scope.dart';

class RequestStatusPage extends StatelessWidget {
  const RequestStatusPage({super.key});

  Future<void> _withdraw(BuildContext context, AppState s) async {
    final AppLocalizations l10n = context.l10n;
    final bool ok = await confirmAction(
      context,
      title: l10n.t('dialog.withdrawTitle'),
      message: l10n.t('dialog.withdrawMessage'),
      confirmLabel: l10n.t('action.withdraw'),
      destructive: true,
    );
    if (ok && context.mounted) showResult(context, s.withdrawRequest());
  }

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final StudentGroup g = s.currentGroup!;
    final String target = g.delegateTeacherToAdmin && !g.hasSupervisor
        ? l10n.t('field.delegated')
        : (s.teacherById(g.assignedTeacherId ?? g.requestedTeacherId)?.name ?? '—');

    return SectionPage(
      title: l10n.t('nav.myRequest'),
      subtitle: l10n.t('page.request.subtitle'),
      actions: <Widget>[
        OutlinedButton.icon(
          key: const Key('refresh-status'),
          onPressed: () => showResult(context, s.refreshStatus()),
          icon: const Icon(Icons.refresh_rounded),
          label: Text(l10n.t('action.refresh')),
        ),
        if (g.requestStatus.isActive)
          OutlinedButton.icon(
            key: const Key('withdraw'),
            onPressed: () => _withdraw(context, s),
            icon: const Icon(Icons.undo_rounded),
            label: Text(l10n.t('action.withdraw')),
          ),
        if (g.requestStatus == RequestStatus.rejected)
          FilledButton.icon(
            key: const Key('alternative'),
            onPressed: () => ShellScope.navigate(context, 'submit'),
            icon: const Icon(Icons.alt_route_rounded),
            label: Text(l10n.t('action.submitAlternative')),
          ),
        if (g.requestStatus == RequestStatus.draft)
          FilledButton.icon(
            key: const Key('new-request'),
            onPressed: () => ShellScope.navigate(context, 'submit'),
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.t('action.submitRequest')),
          ),
      ],
      children: <Widget>[
        InfoCard(
          title: l10n.t('card.timeline'),
          icon: Icons.timeline_rounded,
          trailing: StatusBadge.request(g.requestStatus),
          child: StatusTimeline(status: g.requestStatus, delegated: g.delegateTeacherToAdmin),
        ),
        if (g.requestStatus == RequestStatus.rejected && g.rejectionReason != null)
          NoticeBox(
            key: const Key('rejection-card'),
            title: l10n.format('card.rejectedBy', <String, String>{
              'teacher': s.teacherById(g.requestedTeacherId)?.name ?? '—',
            }),
            text: g.rejectionReason!,
          ),
        InfoCard(
          title: l10n.t('card.currentRequest'),
          icon: Icons.assignment_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              InfoLine(
                label: l10n.t('field.requestType'),
                value: g.requestType == null ? '—' : l10n.t('reqType.${g.requestType!.name}'),
              ),
              InfoLine(
                label: l10n.t('field.topic'),
                value: s.topicById(g.assignedTopicId ?? g.requestedTopicId)?.title ?? g.proposedTopicTitle ?? '—',
              ),
              InfoLine(label: l10n.t('field.teacher'), value: target),
              if (g.submittedAt != null)
                InfoLine(label: l10n.t('field.submittedAt'), value: formatDateTime(context, g.submittedAt!)),
            ],
          ),
        ),
        InfoCard(
          title: l10n.t('card.preferences'),
          icon: Icons.format_list_numbered_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(l10n.t('field.topicPrefs'), style: Theme.of(context).textTheme.labelLarge),
              if (g.preferenceTopicIds.isEmpty) EmptyHint(text: l10n.t('empty.none')),
              for (int i = 0; i < g.preferenceTopicIds.length; i++)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(radius: 12, child: Text('${i + 1}')),
                  title: Text(s.topicById(g.preferenceTopicIds[i])?.title ?? g.preferenceTopicIds[i]),
                ),
              const SizedBox(height: 8),
              Text(l10n.t('field.teacherPrefs'), style: Theme.of(context).textTheme.labelLarge),
              if (g.preferenceTeacherIds.isEmpty) EmptyHint(text: l10n.t('empty.none')),
              for (int i = 0; i < g.preferenceTeacherIds.length; i++)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(radius: 12, child: Text('${i + 1}')),
                  title: Text(s.teacherById(g.preferenceTeacherIds[i])?.name ?? g.preferenceTeacherIds[i]),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// draft → pending → review → decision, horizontal on wide screens.
class StatusTimeline extends StatelessWidget {
  const StatusTimeline({super.key, required this.status, required this.delegated});

  final RequestStatus status;
  final bool delegated;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final StatusColors sc = Theme.of(context).extension<StatusColors>()!;
    final ColorScheme cs = Theme.of(context).colorScheme;

    final int current = switch (status) {
      RequestStatus.draft => 0,
      RequestStatus.pending => 1,
      RequestStatus.teacherReview => 2,
      RequestStatus.approved || RequestStatus.rejected || RequestStatus.adminAssigned => 3,
    };
    final bool decided = current == 3;
    final List<String> labels = <String>[
      l10n.t('status.draft'),
      l10n.t('timeline.submitted'),
      l10n.t(delegated ? 'timeline.adminReview' : 'status.teacherReview'),
      decided ? l10n.t('status.${status.name}') : l10n.t('timeline.decision'),
    ];
    final Color finalColor = status == RequestStatus.rejected ? sc.rejected : sc.accepted;

    Widget step(int i) {
      final bool done = i < current || (decided && i == 3);
      final bool isCurrent = i == current && !decided;
      final Color color = i == 3 && decided ? finalColor : (done ? sc.accepted : (isCurrent ? sc.pending : cs.outline));
      final IconData icon = i == 3 && status == RequestStatus.rejected
          ? Icons.close_rounded
          : (done ? Icons.check_rounded : (isCurrent ? Icons.more_horiz_rounded : Icons.circle_outlined));
      return Column(
        key: Key('timeline-step-$i'),
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          CircleAvatar(
            radius: 18,
            backgroundColor: color.withValues(alpha: done || isCurrent ? 1 : 0.25),
            foregroundColor: Colors.white,
            child: Icon(icon, size: 20),
          ),
          const SizedBox(height: 6),
          Text(
            labels[i],
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: isCurrent || (i == 3 && decided) ? FontWeight.w800 : FontWeight.w500,
                ),
          ),
        ],
      );
    }

    Widget connector(int i, {required bool vertical}) {
      final Color c = i < current ? sc.accepted : cs.outline;
      return vertical
          ? Container(width: 2, height: 24, color: c, margin: const EdgeInsets.symmetric(vertical: 4))
          : Expanded(child: Container(height: 2, color: c, margin: const EdgeInsets.only(bottom: 26)));
    }

    return LayoutBuilder(builder: (BuildContext context, BoxConstraints c) {
      final bool vertical = c.maxWidth < 520;
      final List<Widget> items = <Widget>[
        for (int i = 0; i < labels.length; i++) ...<Widget>[
          if (i > 0) connector(i, vertical: vertical),
          if (vertical) step(i) else SizedBox(width: 96, child: step(i)),
        ],
      ];
      return vertical
          ? Column(children: items)
          : Row(crossAxisAlignment: CrossAxisAlignment.center, children: items);
    });
  }
}
