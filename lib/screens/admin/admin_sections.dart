import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/localized_text.dart';
import '../../core/theme/app_colors.dart';
import '../../models/models.dart';
import '../../widgets/dashboard_widgets.dart';
import '../../widgets/domain_cards.dart';
import '../../widgets/status_badge.dart';
import '../shell/shell_section.dart';

final List<ShellSection> adminSections = <ShellSection>[
  ShellSection(
    id: 'overview',
    icon: Icons.dashboard_outlined,
    selectedIcon: Icons.dashboard_rounded,
    labelKey: 'nav.overview',
    builder: (_) => const _AdminOverview(),
  ),
  ShellSection(
    id: 'phases',
    icon: Icons.timeline_outlined,
    selectedIcon: Icons.timeline_rounded,
    labelKey: 'nav.phases',
    builder: (_) => const _AdminPhases(),
  ),
  ShellSection(
    id: 'topics',
    icon: Icons.fact_check_outlined,
    selectedIcon: Icons.fact_check_rounded,
    labelKey: 'nav.topicApprovals',
    builder: (_) => const _AdminTopics(),
  ),
  ShellSection(
    id: 'delegated',
    icon: Icons.support_agent_outlined,
    selectedIcon: Icons.support_agent_rounded,
    labelKey: 'nav.delegated',
    builder: (_) => const _AdminDelegated(),
  ),
  ShellSection(
    id: 'allocation',
    icon: Icons.hub_outlined,
    selectedIcon: Icons.hub_rounded,
    labelKey: 'nav.allocation',
    builder: (_) => const _AdminAllocation(),
  ),
  ShellSection(
    id: 'defense',
    icon: Icons.event_available_outlined,
    selectedIcon: Icons.event_available_rounded,
    labelKey: 'nav.defenseSchedule',
    builder: (_) => const _AdminDefense(),
  ),
];

class _AdminOverview extends StatelessWidget {
  const _AdminOverview();

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final StatusColors sc = Theme.of(context).extension<StatusColors>()!;
    final int assigned = s.groups.where((StudentGroup g) => g.hasSupervisor).length;
    final double avgLoad = s.teachers.isEmpty
        ? 0
        : s.teachers.map((Teacher t) => t.loadRatio).reduce((double a, double b) => a + b) / s.teachers.length;

    return SectionPage(
      title: l10n.t('nav.overview'),
      subtitle: l10n.t('page.adminOverview.subtitle'),
      children: <Widget>[
        StatGrid(children: <Widget>[
          StatCard(icon: Icons.groups_rounded, label: l10n.t('stat.groups'), value: '${s.groups.length}'),
          StatCard(
            icon: Icons.how_to_reg_rounded,
            label: l10n.t('stat.assigned'),
            value: '$assigned / ${s.groups.length}',
            color: sc.accepted,
          ),
          StatCard(
            icon: Icons.fact_check_rounded,
            label: l10n.t('stat.pendingTopics'),
            value: '${s.pendingTopics.length}',
            color: sc.pending,
          ),
          StatCard(
            icon: Icons.support_agent_rounded,
            label: l10n.t('stat.delegated'),
            value: '${s.delegatedGroups.length}',
            color: Theme.of(context).colorScheme.secondary,
          ),
        ]),
        InfoCard(
          title: l10n.format('card.teacherLoad', <String, String>{'avg': '${(avgLoad * 100).round()}'}),
          icon: Icons.speed_rounded,
          child: Column(
            children: <Widget>[
              for (final Teacher t in s.teachers)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: <Widget>[
                      SizedBox(width: 180, child: Text(t.name, overflow: TextOverflow.ellipsis)),
                      Expanded(child: CapacityBar(teacher: t)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AdminPhases extends StatelessWidget {
  const _AdminPhases();

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;

    return SectionPage(
      title: l10n.t('nav.phases'),
      subtitle: l10n.t('page.phases.subtitle'),
      children: <Widget>[
        InfoCard(
          title: l10n.t('card.phases'),
          icon: Icons.timeline_rounded,
          child: Column(
            children: <Widget>[
              for (final PhaseConfig p in s.phases)
                SwitchListTile(
                  key: Key('phase-${p.phase.name}'),
                  contentPadding: EdgeInsets.zero,
                  value: p.isOpen,
                  onChanged: (_) => showResult(context, s.togglePhase(p.phase)),
                  title: Text(l10n.t('phase.${p.phase.name}')),
                  subtitle: Text(l10n.format('field.deadline', <String, String>{
                    'date': formatDate(context, p.deadline),
                  })),
                  secondary: StatusBadge(
                    status: p.isOpen ? ProjectStatus.accepted : ProjectStatus.draft,
                    labelKey: p.isOpen ? 'phase.open' : 'phase.closedLabel',
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AdminTopics extends StatelessWidget {
  const _AdminTopics();

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final List<Topic> pending = s.pendingTopics;

    return SectionPage(
      title: l10n.t('nav.topicApprovals'),
      subtitle: l10n.t('page.topicApprovals.subtitle'),
      children: <Widget>[
        StatGrid(children: <Widget>[
          for (final TopicStatus st in TopicStatus.values)
            StatCard(
              icon: Icons.library_books_rounded,
              label: l10n.t('topicStatus.${st.name}'),
              value: '${s.topics.where((Topic t) => t.status == st).length}',
            ),
        ]),
        InfoCard(
          title: l10n.format('card.pendingTopics', <String, String>{'count': '${pending.length}'}),
          icon: Icons.fact_check_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (pending.isEmpty) EmptyHint(text: l10n.t('empty.noPendingTopics')),
              for (final Topic t in pending) ...<Widget>[
                TopicTile(topic: t, showTeacher: true),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: FilledButton.tonalIcon(
                    onPressed: () => showResult(context, s.approveTopic(t.id)),
                    icon: const Icon(Icons.check_rounded),
                    label: Text(l10n.t('action.approve')),
                  ),
                ),
                const Divider(),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _AdminDelegated extends StatelessWidget {
  const _AdminDelegated();

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final List<StudentGroup> groups = s.delegatedGroups;

    return SectionPage(
      title: l10n.t('nav.delegated'),
      subtitle: l10n.t('page.delegated.subtitle'),
      children: <Widget>[
        if (groups.isEmpty)
          InfoCard(title: l10n.t('nav.delegated'), child: EmptyHint(text: l10n.t('empty.noDelegated'))),
        for (final StudentGroup g in groups)
          InfoCard(
            title: g.groupName,
            icon: Icons.support_agent_rounded,
            trailing: StatusBadge.request(g.requestStatus),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                InfoLine(label: l10n.t('field.specialty'), value: g.specialty),
                InfoLine(label: l10n.t('field.topic'), value: g.proposedTopicTitle ?? '—'),
                const SizedBox(height: 8),
                Text(l10n.t('card.suggestions'), style: Theme.of(context).textTheme.labelLarge),
                for (final TeacherSuggestion sg in s.suggestTeachersForDelegated(g.id))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(child: Text('${sg.score}')),
                    title: Text(sg.teacher.name),
                    subtitle: Text(sg.reasons.map((LocalizedText r) => r.resolve(l10n)).join(' · ')),
                    trailing: OutlinedButton(
                      onPressed: () => showResult(context, s.assignDelegatedGroup(g.id, sg.teacher.id)),
                      child: Text(l10n.t('action.assign')),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _AdminAllocation extends StatefulWidget {
  const _AdminAllocation();

  @override
  State<_AdminAllocation> createState() => _AdminAllocationState();
}

class _AdminAllocationState extends State<_AdminAllocation> {
  double _satisfactionWeight = 0.7;

  Future<void> _export(AppState s) async {
    final String? csv = s.exportAllocationCsvSummary();
    if (csv == null) {
      showResult(context, ActionResult.fail('alloc.none'));
      return;
    }
    await Clipboard.setData(ClipboardData(text: csv));
    if (!mounted) return;
    showResult(context, ActionResult.ok('alloc.exported'));
  }

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final AllocationResult? r = s.lastAllocation;
    final double wS = _satisfactionWeight;
    final double wB = double.parse((1 - wS).toStringAsFixed(2));

    return SectionPage(
      title: l10n.t('nav.allocation'),
      subtitle: l10n.format('page.allocation.subtitle', <String, String>{
        'count': '${s.allocationCandidates.length}',
      }),
      children: <Widget>[
        InfoCard(
          title: l10n.t('card.runAllocation'),
          icon: Icons.tune_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(l10n.format('field.weights', <String, String>{
                'sat': wS.toStringAsFixed(2),
                'bal': wB.toStringAsFixed(2),
              })),
              Slider(
                value: wS,
                divisions: 10,
                label: wS.toStringAsFixed(1),
                onChanged: (double v) => setState(() => _satisfactionWeight = v),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  FilledButton.icon(
                    key: const Key('run-sm'),
                    onPressed: () => showResult(context, s.runStableMarriageAllocation()),
                    icon: const Icon(Icons.favorite_rounded),
                    label: Text(l10n.t('alloc.method.stableMarriage')),
                  ),
                  FilledButton.icon(
                    key: const Key('run-lp'),
                    onPressed: () => showResult(
                      context,
                      s.runLpWeightedAllocation(satisfactionWeight: wS, balanceWeight: wB),
                    ),
                    icon: const Icon(Icons.functions_rounded),
                    label: Text(l10n.t('alloc.method.lp')),
                  ),
                  FilledButton.icon(
                    key: const Key('run-hybrid'),
                    onPressed: () => showResult(
                      context,
                      s.runHybridAllocation(satisfactionWeight: wS, balanceWeight: wB),
                    ),
                    icon: const Icon(Icons.merge_type_rounded),
                    label: Text(l10n.t('alloc.method.hybrid')),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (r != null) ...<Widget>[
          StatGrid(children: <Widget>[
            StatCard(
              icon: Icons.sentiment_satisfied_rounded,
              label: l10n.t('stat.satisfaction'),
              value: '${r.satisfactionRate.toStringAsFixed(1)}%',
            ),
            StatCard(
              icon: Icons.balance_rounded,
              label: l10n.t('stat.loadVariance'),
              value: r.loadVariance.toStringAsFixed(4),
            ),
            StatCard(icon: Icons.how_to_reg_rounded, label: l10n.t('stat.assigned'), value: '${r.assignedCount}'),
            StatCard(icon: Icons.person_off_rounded, label: l10n.t('stat.unassigned'), value: '${r.unassignedCount}'),
          ]),
          InfoCard(
            title: l10n.t('alloc.method.${r.method.name}'),
            icon: Icons.hub_rounded,
            trailing: r.isApproved
                ? const StatusBadge(status: ProjectStatus.accepted, labelKey: 'alloc.approvedLabel')
                : const StatusBadge(status: ProjectStatus.pending, labelKey: 'alloc.draftLabel'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final MapEntry<String, String> e in r.assignments.entries)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      r.manualOverrides.containsKey(e.key) ? Icons.edit_rounded : Icons.link_rounded,
                    ),
                    title: Text(s.groupById(e.key)?.groupName ?? e.key),
                    subtitle: Text(s.teacherById(e.value)?.name ?? e.value),
                  ),
                for (final String id in r.unassignedGroupIds)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.person_off_rounded),
                    title: Text(s.groupById(id)?.groupName ?? id),
                    subtitle: Text(l10n.t('stat.unassigned')),
                  ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    if (!r.isApproved)
                      FilledButton.icon(
                        key: const Key('approve-allocation'),
                        onPressed: () => showResult(context, s.approveFinalAllocation()),
                        icon: const Icon(Icons.verified_rounded),
                        label: Text(l10n.t('action.approveAllocation')),
                      ),
                    OutlinedButton.icon(
                      onPressed: () => _export(s),
                      icon: const Icon(Icons.download_rounded),
                      label: Text(l10n.t('action.exportCsv')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _AdminDefense extends StatelessWidget {
  const _AdminDefense();

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final int ready = s.groups.where((StudentGroup g) => g.hasSupervisor && g.defenseInfo == null).length;

    return SectionPage(
      title: l10n.t('nav.defenseSchedule'),
      subtitle: l10n.t('page.defenseSchedule.subtitle'),
      children: <Widget>[
        StatGrid(children: <Widget>[
          StatCard(icon: Icons.event_available_rounded, label: l10n.t('stat.scheduled'), value: '${s.defenseSlots.length}'),
          StatCard(icon: Icons.pending_actions_rounded, label: l10n.t('stat.toSchedule'), value: '$ready'),
        ]),
        if (s.defenseSlots.isEmpty)
          InfoCard(title: l10n.t('nav.defenseSchedule'), child: EmptyHint(text: l10n.t('empty.noDefense'))),
        for (final DefenseSlot d in s.defenseSlots)
          InfoCard(
            title: s.groupById(d.groupId)?.groupName ?? d.groupId,
            icon: Icons.event_rounded,
            child: DefenseDetails(slot: d),
          ),
      ],
    );
  }
}
