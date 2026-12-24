// ignore_for_file: curly_braces_in_flow_control_structures

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/localized_text.dart';
import '../../core/theme/app_colors.dart';
import '../../models/models.dart';
import '../../widgets/dashboard_widgets.dart';
import '../../widgets/dialogs.dart';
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
  ShellSection(
    id: 'accounts',
    icon: Icons.manage_accounts_outlined,
    selectedIcon: Icons.manage_accounts_rounded,
    labelKey: 'nav.accounts',
    builder: (_) => const _AdminAccounts(),
  ),
  ShellSection(
    id: 'reports',
    icon: Icons.analytics_outlined,
    selectedIcon: Icons.analytics_rounded,
    labelKey: 'nav.reports',
    builder: (_) => const _AdminReports(),
  ),
];

class _AdminOverview extends StatelessWidget {
  const _AdminOverview();

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final StatusColors sc = Theme.of(context).extension<StatusColors>()!;
    final int assigned = s.groups
        .where((StudentGroup g) => g.hasSupervisor)
        .length;
    final double avgLoad = s.teachers.isEmpty
        ? 0
        : s.teachers
                  .map((Teacher t) => t.loadRatio)
                  .reduce((double a, double b) => a + b) /
              s.teachers.length;

    return SectionPage(
      title: l10n.t('nav.overview'),
      subtitle: l10n.t('page.adminOverview.subtitle'),
      children: <Widget>[
        StatGrid(
          children: <Widget>[
            StatCard(
              icon: Icons.groups_rounded,
              label: l10n.t('stat.groups'),
              value: '${s.groups.length}',
            ),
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
            StatCard(
              icon: Icons.person_off_rounded,
              label: l10n.t('stat.unassigned'),
              value: '${s.unassignedGroups.length}',
            ),
            StatCard(
              icon: Icons.rule_folder_rounded,
              label: l10n.t('stat.eligible'),
              value: '${s.allocationCandidates.length}',
              color: sc.pending,
            ),
          ],
        ),
        InfoCard(
          title: l10n.format('card.teacherLoad', <String, String>{
            'avg': '${(avgLoad * 100).round()}',
          }),
          icon: Icons.speed_rounded,
          child: Column(
            children: <Widget>[
              for (final Teacher t in s.teachers)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: <Widget>[
                      SizedBox(
                        width: 180,
                        child: Text(t.name, overflow: TextOverflow.ellipsis),
                      ),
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

  Future<void> _changeDeadline(
    BuildContext context,
    AppState s,
    PhaseConfig phase,
  ) async {
    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: phase.deadline,
      firstDate: DateTime(2026),
      lastDate: DateTime(2035),
      helpText: context.l10n.t('field.deadline'),
    );
    if (date == null || !context.mounted) return;
    final Map<AppPhase, DateTime> deadlines = <AppPhase, DateTime>{
      for (final PhaseConfig p in s.phases) p.phase: p.deadline,
    }..[phase.phase] = date;
    showResult(context, s.updateDeadlines(deadlines));
  }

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
                ListTile(
                  key: Key('phase-row-${p.phase.name}'),
                  contentPadding: EdgeInsets.zero,
                  leading: StatusBadge(
                    status: p.isOpen
                        ? ProjectStatus.accepted
                        : ProjectStatus.draft,
                    labelKey: p.isOpen ? 'phase.open' : 'phase.closedLabel',
                  ),
                  title: Text(l10n.t('phase.${p.phase.name}')),
                  subtitle: Text(
                    l10n.format('field.deadline', <String, String>{
                      'date': formatDate(context, p.deadline),
                    }),
                  ),
                  trailing: Wrap(
                    spacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      IconButton(
                        key: Key('deadline-${p.phase.name}'),
                        tooltip: l10n.t('action.updateDeadline'),
                        onPressed: () => _changeDeadline(context, s, p),
                        icon: const Icon(Icons.calendar_month_rounded),
                      ),
                      Switch(
                        key: Key('phase-${p.phase.name}'),
                        value: p.isOpen,
                        onChanged: (_) =>
                            showResult(context, s.togglePhase(p.phase)),
                      ),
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

class _AdminTopics extends StatelessWidget {
  const _AdminTopics();

  Future<void> _details(BuildContext context, Topic topic) => showDialog<void>(
    context: context,
    builder: (BuildContext ctx) {
      final AppState s = ctx.watch<AppState>();
      final AppLocalizations l10n = ctx.l10n;
      return AlertDialog(
        key: const Key('admin-topic-details'),
        scrollable: true,
        title: Directionality(
          textDirection: textDirectionFor(topic.title, Directionality.of(ctx)),
          child: Text(topic.title),
        ),
        content: SizedBox(
          width: 560,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              InfoLine(
                label: l10n.t('field.teacher'),
                value: s.teacherById(topic.teacherId)?.name ?? '—',
              ),
              InfoLine(
                label: l10n.t('field.specialty'),
                value: topic.specialty,
              ),
              InfoLine(
                label: l10n.t('field.maxStudentsLabel'),
                value: '${topic.maxStudents}',
              ),
              const FieldGap(),
              Text(
                l10n.t('field.description'),
                style: Theme.of(ctx).textTheme.labelLarge,
              ),
              Text(topic.description),
              const FieldGap(),
              Text(
                l10n.t('field.requirements'),
                style: Theme.of(ctx).textTheme.labelLarge,
              ),
              Text(topic.requirements.isEmpty ? '—' : topic.requirements),
              if (topic.adminNote != null)
                NoticeBox(
                  title: l10n.t('field.adminNote'),
                  text: topic.adminNote!,
                  isError: false,
                ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.t('action.close')),
          ),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final List<Topic> pending = s.pendingTopics;

    return SectionPage(
      title: l10n.t('nav.topicApprovals'),
      subtitle: l10n.t('page.topicApprovals.subtitle'),
      children: <Widget>[
        StatGrid(
          children: <Widget>[
            for (final TopicStatus st in TopicStatus.values)
              StatCard(
                icon: Icons.library_books_rounded,
                label: l10n.t('topicStatus.${st.name}'),
                value: '${s.topics.where((Topic t) => t.status == st).length}',
              ),
          ],
        ),
        InfoCard(
          title: l10n.format('card.pendingTopics', <String, String>{
            'count': '${pending.length}',
          }),
          icon: Icons.fact_check_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (pending.isEmpty)
                EmptyHint(text: l10n.t('empty.noPendingTopics')),
              for (final Topic t in pending) ...<Widget>[
                TopicTile(topic: t, showTeacher: true),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  children: <Widget>[
                    OutlinedButton.icon(
                      key: Key('topic-details-${t.id}'),
                      onPressed: () => _details(context, t),
                      icon: const Icon(Icons.visibility_rounded),
                      label: Text(l10n.t('action.viewDetails')),
                    ),
                    FilledButton.tonalIcon(
                      key: Key('approve-topic-${t.id}'),
                      onPressed: () =>
                          showResult(context, s.approveTopic(t.id)),
                      icon: const Icon(Icons.check_rounded),
                      label: Text(l10n.t('action.approve')),
                    ),
                    OutlinedButton.icon(
                      key: Key('reject-topic-${t.id}'),
                      onPressed: () => showActionDialog(
                        context,
                        (_) =>
                            _TopicDecisionDialog(topic: t, modification: false),
                      ),
                      icon: const Icon(Icons.close_rounded),
                      label: Text(l10n.t('action.reject')),
                    ),
                    OutlinedButton.icon(
                      key: Key('request-topic-edit-${t.id}'),
                      onPressed: () => showActionDialog(
                        context,
                        (_) =>
                            _TopicDecisionDialog(topic: t, modification: true),
                      ),
                      icon: const Icon(Icons.edit_note_rounded),
                      label: Text(l10n.t('action.requestModification')),
                    ),
                  ],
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

class _TopicDecisionDialog extends StatefulWidget {
  const _TopicDecisionDialog({required this.topic, required this.modification});

  final Topic topic;
  final bool modification;

  @override
  State<_TopicDecisionDialog> createState() => _TopicDecisionDialogState();
}

class _TopicDecisionDialogState extends State<_TopicDecisionDialog> {
  final TextEditingController _note = TextEditingController();
  LocalizedText? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    final AppState s = context.read<AppState>();
    final ActionResult result = widget.modification
        ? s.requestTopicModification(widget.topic.id, _note.text)
        : s.rejectTopic(widget.topic.id, _note.text);
    if (result.success) {
      Navigator.of(context).pop(result);
    } else {
      setState(() => _error = result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return DialogFrame(
      key: const Key('topic-decision-dialog'),
      title: l10n.t(
        widget.modification ? 'action.requestModification' : 'action.reject',
      ),
      error: _error,
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.t('action.cancel')),
        ),
        FilledButton(
          key: const Key('confirm-topic-decision'),
          onPressed: _submit,
          child: Text(l10n.t('action.save')),
        ),
      ],
      children: <Widget>[
        Text(widget.topic.title, style: Theme.of(context).textTheme.titleSmall),
        const FieldGap(),
        TextField(
          key: const Key('topic-decision-note'),
          controller: _note,
          minLines: 3,
          maxLines: 6,
          decoration: InputDecoration(
            labelText: l10n.t(
              widget.modification ? 'field.adminNote' : 'field.rejectionReason',
            ),
            alignLabelWithHint: true,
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
          InfoCard(
            title: l10n.t('nav.delegated'),
            child: EmptyHint(text: l10n.t('empty.noDelegated')),
          ),
        for (final StudentGroup g in groups)
          InfoCard(
            title: g.groupName,
            icon: Icons.support_agent_rounded,
            trailing: StatusBadge.request(g.requestStatus),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                InfoLine(label: l10n.t('field.specialty'), value: g.specialty),
                InfoLine(
                  label: l10n.t('field.topic'),
                  value: g.proposedTopicTitle ?? '—',
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.t('card.suggestions'),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                for (final TeacherSuggestion sg
                    in s.suggestTeachersForDelegated(g.id))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(child: Text('${sg.score}')),
                    title: Text(sg.teacher.name),
                    subtitle: Text(
                      sg.reasons
                          .map((LocalizedText r) => r.resolve(l10n))
                          .join(' · '),
                    ),
                    trailing: OutlinedButton(
                      onPressed: () => showResult(
                        context,
                        s.assignDelegatedGroup(g.id, sg.teacher.id),
                      ),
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
              Text(
                l10n.format('field.weights', <String, String>{
                  'sat': wS.toStringAsFixed(2),
                  'bal': wB.toStringAsFixed(2),
                }),
              ),
              Slider(
                value: wS,
                divisions: 10,
                label: wS.toStringAsFixed(1),
                onChanged: (double v) =>
                    setState(() => _satisfactionWeight = v),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  FilledButton.icon(
                    key: const Key('run-sm'),
                    onPressed: () =>
                        showResult(context, s.runStableMarriageAllocation()),
                    icon: const Icon(Icons.favorite_rounded),
                    label: Text(l10n.t('alloc.method.stableMarriage')),
                  ),
                  FilledButton.icon(
                    key: const Key('run-lp'),
                    onPressed: () => showResult(
                      context,
                      s.runLpWeightedAllocation(
                        satisfactionWeight: wS,
                        balanceWeight: wB,
                      ),
                    ),
                    icon: const Icon(Icons.functions_rounded),
                    label: Text(l10n.t('alloc.method.lp')),
                  ),
                  FilledButton.icon(
                    key: const Key('run-hybrid'),
                    onPressed: () => showResult(
                      context,
                      s.runHybridAllocation(
                        satisfactionWeight: wS,
                        balanceWeight: wB,
                      ),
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
          StatGrid(
            children: <Widget>[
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
              StatCard(
                icon: Icons.how_to_reg_rounded,
                label: l10n.t('stat.assigned'),
                value: '${r.assignedCount}',
              ),
              StatCard(
                icon: Icons.person_off_rounded,
                label: l10n.t('stat.unassigned'),
                value: '${r.unassignedCount}',
              ),
            ],
          ),
          InfoCard(
            title: l10n.t('alloc.method.${r.method.name}'),
            icon: Icons.hub_rounded,
            trailing: r.isApproved
                ? const StatusBadge(
                    status: ProjectStatus.accepted,
                    labelKey: 'alloc.approvedLabel',
                  )
                : const StatusBadge(
                    status: ProjectStatus.pending,
                    labelKey: 'alloc.draftLabel',
                  ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final MapEntry<String, String> e
                    in r.assignments.entries) ...<Widget>[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      r.manualOverrides.containsKey(e.key)
                          ? Icons.edit_rounded
                          : Icons.link_rounded,
                    ),
                    title: Text(s.groupById(e.key)?.groupName ?? e.key),
                    subtitle: Text(s.teacherById(e.value)?.name ?? e.value),
                    trailing: r.manualOverrides.containsKey(e.key)
                        ? const StatusBadge(
                            status: ProjectStatus.pending,
                            labelKey: 'alloc.overrideLabel',
                          )
                        : null,
                  ),
                  if (!r.isApproved)
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: OutlinedButton.icon(
                        key: Key('override-${e.key}'),
                        onPressed: () => showActionDialog(
                          context,
                          (_) => _AllocationOverrideDialog(
                            groupId: e.key,
                            teacherId: e.value,
                          ),
                        ),
                        icon: const Icon(Icons.edit_rounded),
                        label: Text(l10n.t('action.override')),
                      ),
                    ),
                ],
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
                        onPressed: () =>
                            showResult(context, s.approveFinalAllocation()),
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

class _AllocationOverrideDialog extends StatefulWidget {
  const _AllocationOverrideDialog({
    required this.groupId,
    required this.teacherId,
  });

  final String groupId;
  final String teacherId;

  @override
  State<_AllocationOverrideDialog> createState() =>
      _AllocationOverrideDialogState();
}

class _AllocationOverrideDialogState extends State<_AllocationOverrideDialog> {
  late String _teacherId = widget.teacherId;
  LocalizedText? _error;

  void _save() {
    final ActionResult result = context.read<AppState>().overrideAllocation(
      widget.groupId,
      _teacherId,
    );
    if (result.success) {
      Navigator.of(context).pop(result);
    } else {
      setState(() => _error = result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final StudentGroup group = s.groupById(widget.groupId)!;
    final List<Teacher> eligible = s.teachers.where((Teacher t) {
      if (t.id == _teacherId) return true;
      final int planned =
          (s.lastAllocation?.assignments.entries
              .where(
                (MapEntry<String, String> e) =>
                    e.value == t.id && e.key != widget.groupId,
              )
              .length) ??
          0;
      return t.currentLoad + planned < t.maxCapacity;
    }).toList();
    return DialogFrame(
      title: l10n.t('action.override'),
      error: _error,
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.t('action.cancel')),
        ),
        FilledButton(
          key: const Key('save-override'),
          onPressed: eligible.any((Teacher t) => t.id == _teacherId)
              ? _save
              : null,
          child: Text(l10n.t('action.save')),
        ),
      ],
      children: <Widget>[
        InfoLine(label: l10n.t('field.group'), value: group.groupName),
        const FieldGap(),
        DropdownButtonFormField<String>(
          key: const Key('override-teacher'),
          initialValue: _teacherId,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.t('field.teacher')),
          items: <DropdownMenuItem<String>>[
            for (final Teacher t in eligible)
              DropdownMenuItem<String>(
                value: t.id,
                child: Text('${t.name} · ${t.remainingCapacity}'),
              ),
          ],
          onChanged: (String? value) =>
              setState(() => _teacherId = value ?? _teacherId),
        ),
      ],
    );
  }
}

class _AdminDefense extends StatelessWidget {
  const _AdminDefense();

  Future<void> _delete(
    BuildContext context,
    AppState s,
    DefenseSlot slot,
  ) async {
    final AppLocalizations l10n = context.l10n;
    final bool confirmed = await confirmAction(
      context,
      title: l10n.t('dialog.deleteDefense'),
      message: l10n.t('dialog.deleteDefenseMessage'),
      confirmLabel: l10n.t('action.deleteDefense'),
      destructive: true,
    );
    if (confirmed && context.mounted)
      showResult(context, s.deleteDefenseSlot(slot.id));
  }

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final int ready = s.groups
        .where((StudentGroup g) => g.hasSupervisor && g.defenseInfo == null)
        .length;

    return SectionPage(
      title: l10n.t('nav.defenseSchedule'),
      subtitle: l10n.t('page.defenseSchedule.subtitle'),
      actions: <Widget>[
        FilledButton.icon(
          key: const Key('add-defense'),
          onPressed: ready == 0
              ? null
              : () => showActionDialog(context, (_) => const _DefenseDialog()),
          icon: const Icon(Icons.add_rounded),
          label: Text(l10n.t('action.scheduleDefense')),
        ),
      ],
      children: <Widget>[
        StatGrid(
          children: <Widget>[
            StatCard(
              icon: Icons.event_available_rounded,
              label: l10n.t('stat.scheduled'),
              value: '${s.defenseSlots.length}',
            ),
            StatCard(
              icon: Icons.pending_actions_rounded,
              label: l10n.t('stat.toSchedule'),
              value: '$ready',
            ),
          ],
        ),
        if (s.defenseSlots.isEmpty)
          InfoCard(
            title: l10n.t('nav.defenseSchedule'),
            child: EmptyHint(text: l10n.t('empty.noDefense')),
          ),
        for (final DefenseSlot d in s.defenseSlots)
          InfoCard(
            title: s.groupById(d.groupId)?.groupName ?? d.groupId,
            icon: Icons.event_rounded,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                DefenseDetails(slot: d),
                const FieldGap(),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  children: <Widget>[
                    OutlinedButton.icon(
                      key: Key('edit-defense-${d.id}'),
                      onPressed: () => showActionDialog(
                        context,
                        (_) => _DefenseDialog(slot: d),
                      ),
                      icon: const Icon(Icons.edit_rounded),
                      label: Text(l10n.t('action.editDefense')),
                    ),
                    OutlinedButton.icon(
                      key: Key('delete-defense-${d.id}'),
                      onPressed: () => _delete(context, s, d),
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: Text(l10n.t('action.deleteDefense')),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DefenseDialog extends StatefulWidget {
  const _DefenseDialog({this.slot});

  final DefenseSlot? slot;

  @override
  State<_DefenseDialog> createState() => _DefenseDialogState();
}

class _DefenseDialogState extends State<_DefenseDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _time;
  late final TextEditingController _room;
  late DateTime _date;
  String? _groupId;
  late Set<String> _committee;
  LocalizedText? _error;

  @override
  void initState() {
    super.initState();
    final AppState s = context.read<AppState>();
    final DefenseSlot? slot = widget.slot;
    final List<StudentGroup> eligible = s.groups
        .where(
          (StudentGroup g) =>
              g.hasSupervisor &&
              (g.defenseInfo == null || g.id == slot?.groupId),
        )
        .toList();
    _groupId = slot?.groupId ?? eligible.firstOrNull?.id;
    _date = slot?.date ?? s.now;
    _time = TextEditingController(text: slot?.time ?? '09:00');
    _room = TextEditingController(text: slot?.room ?? '');
    _committee = <String>{
      ...(slot?.committee ?? s.teachers.take(2).map((Teacher t) => t.id)),
    };
  }

  @override
  void dispose() {
    _time.dispose();
    _room.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2026),
      lastDate: DateTime(2035),
    );
    if (date != null && mounted) setState(() => _date = date);
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_groupId == null) {
      setState(() => _error = const LocalizedText('defense.groupNotReady'));
      return;
    }
    final AppState s = context.read<AppState>();
    final DefenseSlot? slot = widget.slot;
    final ActionResult result = slot == null
        ? s.addDefenseSlot(
            groupId: _groupId!,
            date: _date,
            time: _time.text,
            room: _room.text,
            committee: _committee.toList(),
          )
        : s.updateDefenseSlot(
            defenseId: slot.id,
            date: _date,
            time: _time.text,
            room: _room.text,
            committee: _committee.toList(),
          );
    if (result.success) {
      Navigator.of(context).pop(result);
    } else {
      setState(() => _error = result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final List<StudentGroup> eligible = s.groups
        .where(
          (StudentGroup g) =>
              g.hasSupervisor &&
              (g.defenseInfo == null || g.id == widget.slot?.groupId),
        )
        .toList();
    return Form(
      key: _formKey,
      child: DialogFrame(
        title: l10n.t(
          widget.slot == null ? 'dialog.scheduleDefense' : 'dialog.editDefense',
        ),
        error: _error,
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.t('action.cancel')),
          ),
          FilledButton(
            key: const Key('save-defense'),
            onPressed: _save,
            child: Text(l10n.t('action.save')),
          ),
        ],
        children: <Widget>[
          DropdownButtonFormField<String>(
            key: const Key('defense-group'),
            initialValue: _groupId,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.t('field.group')),
            items: <DropdownMenuItem<String>>[
              for (final StudentGroup g in eligible)
                DropdownMenuItem<String>(value: g.id, child: Text(g.groupName)),
            ],
            onChanged: widget.slot != null
                ? null
                : (String? value) => setState(() => _groupId = value),
            validator: (String? value) =>
                value == null ? l10n.t('requiredField') : null,
          ),
          const FieldGap(),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${l10n.t('field.date')}: ${formatDate(context, _date)}',
                ),
              ),
              OutlinedButton.icon(
                key: const Key('pick-defense-date'),
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_month_rounded),
                label: Text(l10n.t('action.edit')),
              ),
            ],
          ),
          const FieldGap(),
          TextFormField(
            key: const Key('defense-time'),
            controller: _time,
            decoration: InputDecoration(
              labelText: l10n.t('field.time'),
              hintText: '09:00',
            ),
            validator: (String? value) =>
                DefenseSlot.timePattern.hasMatch((value ?? '').trim())
                ? null
                : l10n.t('defense.badTime'),
          ),
          const FieldGap(),
          TextFormField(
            key: const Key('defense-room'),
            controller: _room,
            decoration: InputDecoration(labelText: l10n.t('field.room')),
            validator: (String? value) => (value ?? '').trim().isEmpty
                ? l10n.t('defense.roomRequired')
                : null,
          ),
          const FieldGap(),
          Text(
            l10n.t('field.committee'),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          for (final Teacher teacher in s.teachers)
            CheckboxListTile(
              key: Key('jury-${teacher.id}'),
              contentPadding: EdgeInsets.zero,
              value: _committee.contains(teacher.id),
              title: Text(teacher.name),
              onChanged: (bool? value) => setState(() {
                if (value == true) {
                  _committee.add(teacher.id);
                } else {
                  _committee.remove(teacher.id);
                }
              }),
            ),
          Text(
            l10n.format('field.committeeCount', <String, String>{
              'count': '${_committee.length}',
            }),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _AdminAccounts extends StatelessWidget {
  const _AdminAccounts();

  Future<void> _delete(
    BuildContext context,
    AppState s,
    DemoAccount account,
  ) async {
    final AppLocalizations l10n = context.l10n;
    final bool confirmed = await confirmAction(
      context,
      title: l10n.t('action.deleteAccount'),
      message: '${account.email} — ${s.accountDisplayName(account)}',
      confirmLabel: l10n.t('action.deleteAccount'),
      destructive: true,
    );
    if (confirmed && context.mounted)
      showResult(context, s.deleteAccount(account.email));
  }

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    return SectionPage(
      title: l10n.t('nav.accounts'),
      subtitle: l10n.t('page.accounts.subtitle'),
      actions: <Widget>[
        FilledButton.icon(
          key: const Key('add-account'),
          onPressed: () =>
              showActionDialog(context, (_) => const _AccountDialog()),
          icon: const Icon(Icons.person_add_alt_1_rounded),
          label: Text(l10n.t('action.addAccount')),
        ),
      ],
      children: <Widget>[
        StatGrid(
          children: <Widget>[
            for (final UserRole role in UserRole.values)
              StatCard(
                icon: switch (role) {
                  UserRole.student => Icons.school_rounded,
                  UserRole.teacher => Icons.co_present_rounded,
                  UserRole.admin => Icons.admin_panel_settings_rounded,
                },
                label: l10n.t('role.${role.name}'),
                value:
                    '${s.accounts.where((DemoAccount a) => a.role == role).length}',
              ),
          ],
        ),
        InfoCard(
          title: l10n.t('field.accountCount'),
          icon: Icons.manage_accounts_rounded,
          child: Column(
            children: <Widget>[
              for (final DemoAccount account in s.accounts)
                ListTile(
                  key: Key('account-${account.email}'),
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(switch (account.role) {
                    UserRole.student => Icons.school_rounded,
                    UserRole.teacher => Icons.co_present_rounded,
                    UserRole.admin => Icons.admin_panel_settings_rounded,
                  }),
                  title: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      account.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  subtitle: Text(
                    '${l10n.t('role.${account.role.name}')} · ${s.accountDisplayName(account)}',
                  ),
                  trailing: Wrap(
                    spacing: 4,
                    children: <Widget>[
                      IconButton(
                        key: Key('edit-account-${account.email}'),
                        tooltip: l10n.t('action.editAccount'),
                        onPressed: () => showActionDialog(
                          context,
                          (_) => _AccountDialog(account: account),
                        ),
                        icon: const Icon(Icons.edit_rounded),
                      ),
                      IconButton(
                        key: Key('delete-account-${account.email}'),
                        tooltip: l10n.t('action.deleteAccount'),
                        onPressed: () => _delete(context, s, account),
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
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

class _AccountDialog extends StatefulWidget {
  const _AccountDialog({this.account});

  final DemoAccount? account;

  @override
  State<_AccountDialog> createState() => _AccountDialogState();
}

class _AccountDialogState extends State<_AccountDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _email;
  late final TextEditingController _password;
  late UserRole _role;
  String? _linkedId;
  LocalizedText? _error;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.account?.email ?? '');
    _password = TextEditingController();
    _role = widget.account?.role ?? UserRole.student;
    final AppState s = context.read<AppState>();
    // Avoid inherited-widget lookups in initState; the initial role is student.
    _linkedId = widget.account?.linkedId ?? s.groups.firstOrNull?.id;
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  List<(String, String)> _options(
    AppState s,
    UserRole role,
    AppLocalizations l10n,
  ) => switch (role) {
    UserRole.student => <(String, String)>[
      for (final StudentGroup g in s.groups) (g.id, g.groupName),
    ],
    UserRole.teacher => <(String, String)>[
      for (final Teacher t in s.teachers) (t.id, t.name),
    ],
    UserRole.admin => <(String, String)>[('admin', l10n.t('role.admin'))],
  };

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_linkedId == null) return;
    final AppState s = context.read<AppState>();
    final DemoAccount? account = widget.account;
    final ActionResult result = account == null
        ? s.addAccount(
            email: _email.text,
            password: _password.text,
            role: _role,
            linkedId: _linkedId!,
          )
        : s.updateAccount(
            currentEmail: account.email,
            email: _email.text,
            password: _password.text,
            role: _role,
            linkedId: _linkedId!,
          );
    if (result.success) {
      Navigator.of(context).pop(result);
    } else {
      setState(() => _error = result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final List<(String, String)> options = _options(s, _role, l10n);
    final String? selected =
        options.any(((String, String) option) => option.$1 == _linkedId)
        ? _linkedId
        : options.firstOrNull?.$1;
    if (selected != _linkedId) _linkedId = selected;

    return Form(
      key: _formKey,
      child: DialogFrame(
        title: l10n.t(
          widget.account == null ? 'action.addAccount' : 'action.editAccount',
        ),
        error: _error,
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.t('action.cancel')),
          ),
          FilledButton(
            key: const Key('save-account'),
            onPressed: _save,
            child: Text(l10n.t('action.save')),
          ),
        ],
        children: <Widget>[
          TextFormField(
            key: const Key('account-email'),
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(
              labelText: l10n.t('field.accountEmail'),
            ),
            validator: (String? value) {
              final String v = (value ?? '').trim();
              return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v)
                  ? null
                  : l10n.t('account.invalidEmail');
            },
          ),
          const FieldGap(),
          TextFormField(
            key: const Key('account-password'),
            controller: _password,
            obscureText: true,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(
              labelText: l10n.t('field.password'),
              helperText: widget.account == null
                  ? null
                  : l10n.t('account.passwordOptional'),
            ),
            validator: (String? value) {
              if (widget.account != null && (value ?? '').isEmpty) return null;
              return (value ?? '').trim().length >= 6
                  ? null
                  : l10n.t('account.passwordTooShort');
            },
          ),
          const FieldGap(),
          DropdownButtonFormField<UserRole>(
            key: const Key('account-role'),
            initialValue: _role,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.t('field.accountRole')),
            items: <DropdownMenuItem<UserRole>>[
              for (final UserRole role in UserRole.values)
                DropdownMenuItem<UserRole>(
                  value: role,
                  child: Text(l10n.t('role.${role.name}')),
                ),
            ],
            onChanged: (UserRole? value) {
              if (value == null) return;
              setState(() {
                _role = value;
                _linkedId = _options(s, value, l10n).firstOrNull?.$1;
              });
            },
          ),
          const FieldGap(),
          DropdownButtonFormField<String>(
            key: const Key('account-linked-entity'),
            initialValue: selected,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: l10n.t('field.linkedEntity'),
            ),
            items: <DropdownMenuItem<String>>[
              for (final (String id, String name) in options)
                DropdownMenuItem<String>(
                  value: id,
                  child: Text(name, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (String? value) => setState(() => _linkedId = value),
          ),
        ],
      ),
    );
  }
}

class _AdminReports extends StatefulWidget {
  const _AdminReports();

  @override
  State<_AdminReports> createState() => _AdminReportsState();
}

class _AdminReportsState extends State<_AdminReports> {
  double _satisfactionWeight = 0.7;

  Future<void> _export(AppState s) async {
    final String? csv = s.exportComparisonCsv();
    if (csv == null) {
      showResult(context, ActionResult.fail('reports.noComparison'));
      return;
    }
    await Clipboard.setData(ClipboardData(text: csv));
    if (mounted) showResult(context, ActionResult.ok('alloc.exported'));
  }

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final double balanceWeight = double.parse(
      (1 - _satisfactionWeight).toStringAsFixed(2),
    );
    final Map<AllocationMethod, AllocationResult> results =
        s.allocationBenchmarks;

    return SectionPage(
      title: l10n.t('nav.reports'),
      subtitle: l10n.t('page.reports.subtitle'),
      children: <Widget>[
        InfoCard(
          title: l10n.t('action.runComparison'),
          icon: Icons.compare_arrows_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                l10n.format('field.weights', <String, String>{
                  'sat': _satisfactionWeight.toStringAsFixed(2),
                  'bal': balanceWeight.toStringAsFixed(2),
                }),
              ),
              Slider(
                value: _satisfactionWeight,
                divisions: 10,
                label: _satisfactionWeight.toStringAsFixed(1),
                onChanged: (double value) =>
                    setState(() => _satisfactionWeight = value),
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FilledButton.icon(
                  key: const Key('run-comparison'),
                  onPressed: () {
                    final ActionResult result = s.runAllocationComparison(
                      satisfactionWeight: _satisfactionWeight,
                      balanceWeight: balanceWeight,
                    );
                    showResult(context, result);
                    if (result.success) setState(() {});
                  },
                  icon: const Icon(Icons.analytics_rounded),
                  label: Text(l10n.t('action.runComparison')),
                ),
              ),
            ],
          ),
        ),
        if (results.isEmpty)
          InfoCard(
            title: l10n.t('nav.reports'),
            child: EmptyHint(text: l10n.t('reports.noComparison')),
          ),
        if (results.isNotEmpty) ...<Widget>[
          for (final AllocationMethod method in AllocationMethod.values)
            if (results[method] != null)
              InfoCard(
                title: l10n.t('alloc.method.${method.name}'),
                icon: Icons.analytics_rounded,
                child: StatGrid(
                  children: <Widget>[
                    StatCard(
                      icon: Icons.sentiment_satisfied_rounded,
                      label: l10n.t('stat.satisfaction'),
                      value:
                          '${results[method]!.satisfactionRate.toStringAsFixed(1)}%',
                    ),
                    StatCard(
                      icon: Icons.balance_rounded,
                      label: l10n.t('stat.loadVariance'),
                      value: results[method]!.loadVariance.toStringAsFixed(4),
                    ),
                    StatCard(
                      icon: Icons.how_to_reg_rounded,
                      label: l10n.t('stat.assigned'),
                      value: '${results[method]!.assignedCount}',
                    ),
                    StatCard(
                      icon: Icons.person_off_rounded,
                      label: l10n.t('stat.unassigned'),
                      value: '${results[method]!.unassignedCount}',
                    ),
                  ],
                ),
              ),
        ],
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: OutlinedButton.icon(
            key: const Key('export-comparison'),
            onPressed: results.isEmpty ? null : () => _export(s),
            icon: const Icon(Icons.download_rounded),
            label: Text(l10n.t('action.exportReports')),
          ),
        ),
      ],
    );
  }
}
