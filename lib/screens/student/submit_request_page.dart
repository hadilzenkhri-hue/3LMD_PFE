import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/localized_text.dart';
import '../../models/models.dart';
import '../../widgets/dashboard_widgets.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/ranked_picker.dart';
import '../../widgets/status_badge.dart';
import '../shell/shell_scope.dart';

/// Full request form: group details, members, mode, ranked preferences.
/// After a rejection it submits an alternative request.
class SubmitRequestPage extends StatefulWidget {
  const SubmitRequestPage({super.key});

  @override
  State<SubmitRequestPage> createState() => _SubmitRequestPageState();
}

class _SubmitRequestPageState extends State<SubmitRequestPage> {
  static const int maxRanked = 3;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _groupName;
  late final TextEditingController _leader;
  late final TextEditingController _studentId;
  late final TextEditingController _title;
  late final TextEditingController _desc;
  late final TextEditingController _requirements;
  final TextEditingController _newMember = TextEditingController();

  late RequestType _mode;
  late List<String> _topics;
  late List<String> _teachers;
  late bool _delegate;

  @override
  void initState() {
    super.initState();
    final AppState s = context.read<AppState>();
    final StudentGroup g = s.currentGroup!;
    final Object? args = ShellScope.read(context)?.arguments;
    final SubmitPrefill? prefill = args is SubmitPrefill ? args : null;
    final bool rejected = g.requestStatus == RequestStatus.rejected;

    _groupName = TextEditingController(text: g.groupName);
    _leader = TextEditingController(text: g.leaderName);
    _studentId = TextEditingController(text: g.studentId);
    _title = TextEditingController(text: g.proposedTopicTitle ?? '');
    _desc = TextEditingController(text: g.proposedTopicDesc ?? '');
    _requirements = TextEditingController(text: g.proposedTopicRequirements ?? '');
    _mode = prefill?.mode ?? g.requestType ?? RequestType.existingTopic;
    _delegate = g.delegateTeacherToAdmin;

    // Preselect previous preferences, minus what was rejected and what is no
    // longer selectable; a prefill goes first.
    final Set<String> topicOptions = _availableTopics(s, g).map((Topic t) => t.id).toSet();
    final Set<String> teacherOptions = s.teachers.where((Teacher t) => !t.isFull).map((Teacher t) => t.id).toSet();
    List<String> rank(String? first, List<String> previous, Set<String> allowed, String? excluded) => <String>{
          ?first,
          ...previous,
        }.where((String id) => allowed.contains(id) && (id != excluded || id == first)).take(maxRanked).toList();

    _topics = rank(prefill?.topicId, g.preferenceTopicIds, topicOptions, rejected ? g.requestedTopicId : null);
    _teachers = rank(prefill?.teacherId, g.preferenceTeacherIds, teacherOptions, rejected ? g.requestedTeacherId : null);
  }

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[
      _groupName,
      _leader,
      _studentId,
      _title,
      _desc,
      _requirements,
      _newMember,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  static Iterable<Topic> _availableTopics(AppState s, StudentGroup g) =>
      s.approvedTopics.where((Topic t) => t.isAvailable && t.specialty == g.specialty);

  List<RankedOption> _topicOptions(AppState s, StudentGroup g) => <RankedOption>[
        for (final Topic t in _availableTopics(s, g))
          RankedOption(
            id: t.id,
            title: t.title,
            subtitle: '${s.teacherById(t.teacherId)?.name ?? ''} · '
                '${context.l10n.format('field.maxStudents', <String, String>{'max': '${t.maxStudents}'})}',
          ),
      ];

  List<RankedOption> _teacherOptions(AppState s, StudentGroup g) => <RankedOption>[
        for (final Teacher t in s.teachers)
          RankedOption(
            id: t.id,
            title: t.name,
            subtitle: '${t.rank} · ${t.specialty} · '
                '${context.l10n.format('field.seatsLeft', <String, String>{'count': '${t.remainingCapacity}'})}',
            enabled: !t.isFull,
            trailing: t.isFull
                ? const StatusBadge(status: ProjectStatus.rejected, labelKey: 'teacher.full')
                : (t.specialty == g.specialty
                    ? const StatusBadge(status: ProjectStatus.accepted, labelKey: 'suggest.sameSpecialty')
                    : null),
          ),
      ];

  void _addMember(AppState s) {
    final ActionResult r = s.addGroupMember(_newMember.text);
    if (r.success) _newMember.clear();
    showResult(context, r);
  }

  void _submit(AppState s) {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final StudentGroup g = s.currentGroup!;
    final bool needsTeacher = _mode == RequestType.directTeacher || (_mode == RequestType.proposedTopic && !_delegate);
    if (_mode == RequestType.existingTopic && _topics.isEmpty) {
      showResult(context, ActionResult.fail('req.topicRequired'));
      return;
    }
    if (needsTeacher && _teachers.isEmpty) {
      showResult(
        context,
        ActionResult.fail(_mode == RequestType.proposedTopic ? 'req.teacherOrDelegate' : 'req.teacherRequired'),
      );
      return;
    }

    final ActionResult info = s.updateGroupInfo(
      groupName: _groupName.text,
      leaderName: _leader.text,
      studentId: _studentId.text,
    );
    if (!info.success) {
      showResult(context, info);
      return;
    }

    final List<String>? topicPrefs = _mode == RequestType.existingTopic ? _topics : null;
    final List<String>? teacherPrefs = needsTeacher ? _teachers : null;
    final ActionResult r = g.requestStatus == RequestStatus.rejected && _mode != RequestType.proposedTopic
        ? s.reapplyWithAlternative(
            topicId: _mode == RequestType.existingTopic ? _topics.first : null,
            teacherId: _mode == RequestType.directTeacher ? _teachers.first : null,
            preferenceTopicIds: topicPrefs,
            preferenceTeacherIds: teacherPrefs,
          )
        : s.submitNewRequest(
            type: _mode,
            topicId: _mode == RequestType.existingTopic ? _topics.first : null,
            teacherId: needsTeacher ? _teachers.first : null,
            proposedTitle: _title.text,
            proposedDesc: _desc.text,
            proposedRequirements: _requirements.text,
            delegateToAdmin: _mode == RequestType.proposedTopic && _delegate,
            preferenceTopicIds: topicPrefs,
            preferenceTeacherIds: teacherPrefs,
          );
    showResult(context, r);
    if (r.success) ShellScope.navigate(context, 'status');
  }

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final StudentGroup g = s.currentGroup!;
    final bool rejected = g.requestStatus == RequestStatus.rejected;

    if (g.hasSupervisor || g.requestStatus.isActive) {
      return SectionPage(
        title: l10n.t('nav.submit'),
        subtitle: l10n.t('page.submit.subtitle'),
        children: <Widget>[
          InfoCard(
            title: l10n.t('card.currentRequest'),
            icon: Icons.lock_rounded,
            trailing: StatusBadge.request(g.requestStatus),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(l10n.t(g.hasSupervisor ? 'req.alreadyAssigned' : 'req.alreadyActive')),
                const SizedBox(height: 12),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FilledButton.tonalIcon(
                    key: const Key('go-status'),
                    onPressed: () => ShellScope.navigate(context, g.hasSupervisor ? 'workspace' : 'status'),
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: Text(l10n.t(g.hasSupervisor ? 'nav.workspace' : 'nav.myRequest')),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Form(
      key: _formKey,
      child: SectionPage(
        title: l10n.t(rejected ? 'page.submit.alternativeTitle' : 'nav.submit'),
        subtitle: l10n.t('page.submit.subtitle'),
        children: <Widget>[
          if (!s.isPhaseOpen(AppPhase.studentRequests))
            NoticeBox(title: l10n.t('phase.studentRequests'), text: l10n.t('phase.closed'), isError: false),
          if (rejected && g.rejectionReason != null)
            NoticeBox(title: l10n.t('field.rejectionReason'), text: g.rejectionReason!),
          _groupCard(s, g, l10n),
          InfoCard(
            title: l10n.t('card.requestMode'),
            icon: Icons.alt_route_rounded,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final RequestType m in RequestType.values)
                  ChoiceChip(
                    key: Key('mode-${m.name}'),
                    selected: _mode == m,
                    onSelected: (_) => setState(() => _mode = m),
                    avatar: Icon(switch (m) {
                      RequestType.existingTopic => Icons.topic_rounded,
                      RequestType.directTeacher => Icons.co_present_rounded,
                      RequestType.proposedTopic => Icons.lightbulb_rounded,
                    }, size: 18),
                    label: Text(l10n.t('reqType.${m.name}')),
                  ),
              ],
            ),
          ),
          _modeCard(s, g, l10n),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton.icon(
              key: const Key('submit-request'),
              onPressed: () => _submit(s),
              icon: const Icon(Icons.send_rounded),
              label: Text(l10n.t(rejected ? 'action.submitAlternative' : 'action.submitRequest')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _groupCard(AppState s, StudentGroup g, AppLocalizations l10n) {
    String? minLength(String? v, int n, String key) => (v ?? '').trim().length < n ? l10n.t(key) : null;
    return InfoCard(
      title: l10n.t('card.myGroup'),
      icon: Icons.groups_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              SizedBox(
                width: 280,
                child: TextFormField(
                  key: const Key('field-groupName'),
                  controller: _groupName,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: l10n.t('field.groupName')),
                  validator: (String? v) => minLength(v, 3, 'group.groupNameRequired'),
                ),
              ),
              SizedBox(
                width: 280,
                child: TextFormField(
                  key: const Key('field-leader'),
                  controller: _leader,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: l10n.t('field.leaderName')),
                  validator: (String? v) => minLength(v, 3, 'group.nameRequired'),
                ),
              ),
              SizedBox(
                width: 220,
                child: TextFormField(
                  key: const Key('field-studentId'),
                  controller: _studentId,
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l10n.t('field.studentId'),
                    helperText: l10n.t('field.studentIdHint'),
                  ),
                  validator: (String? v) =>
                      AppState.studentIdPattern.hasMatch((v ?? '').trim()) ? null : l10n.t('group.badStudentId'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            l10n.format('field.membersCount', <String, String>{
              'count': '${g.members.length}',
              'max': '${StudentGroup.maxMembers}',
            }),
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final String m in g.members)
                InputChip(
                  key: Key('member-$m'),
                  avatar: Icon(m == g.leaderName ? Icons.star_rounded : Icons.person_rounded, size: 18),
                  label: Text(m),
                  onDeleted: m == g.leaderName ? null : () => showResult(context, s.removeGroupMember(m)),
                  deleteButtonTooltipMessage: l10n.t('action.removeMember'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  key: const Key('field-newMember'),
                  controller: _newMember,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _addMember(s),
                  decoration: InputDecoration(
                    labelText: l10n.t('field.newMember'),
                    prefixIcon: const Icon(Icons.person_add_alt_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                key: const Key('add-member'),
                onPressed: () => _addMember(s),
                icon: const Icon(Icons.add_rounded),
                label: Text(l10n.t('action.addMember')),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _modeCard(AppState s, StudentGroup g, AppLocalizations l10n) {
    switch (_mode) {
      case RequestType.existingTopic:
        return InfoCard(
          title: l10n.t('card.chooseTopics'),
          icon: Icons.topic_rounded,
          child: RankedPicker(
            options: _topicOptions(s, g),
            selected: _topics,
            max: maxRanked,
            onChanged: (List<String> v) => setState(() => _topics = v),
          ),
        );
      case RequestType.directTeacher:
        return InfoCard(
          title: l10n.t('card.chooseTeachers'),
          icon: Icons.co_present_rounded,
          child: RankedPicker(
            options: _teacherOptions(s, g),
            selected: _teachers,
            max: maxRanked,
            onChanged: (List<String> v) => setState(() => _teachers = v),
          ),
        );
      case RequestType.proposedTopic:
        return InfoCard(
          title: l10n.t('card.proposeTopic'),
          icon: Icons.lightbulb_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextFormField(
                key: const Key('field-title'),
                controller: _title,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: l10n.t('field.title')),
                validator: (String? v) => (v ?? '').trim().length < 5 ? l10n.t('req.titleTooShort') : null,
              ),
              const FieldGap(),
              TextFormField(
                key: const Key('field-desc'),
                controller: _desc,
                minLines: 3,
                maxLines: 6,
                decoration: InputDecoration(labelText: l10n.t('field.description'), alignLabelWithHint: true),
                validator: (String? v) => (v ?? '').trim().length < 10 ? l10n.t('req.descTooShort') : null,
              ),
              const FieldGap(),
              TextFormField(
                key: const Key('field-requirements'),
                controller: _requirements,
                minLines: 2,
                maxLines: 4,
                decoration: InputDecoration(labelText: l10n.t('field.requirements'), alignLabelWithHint: true),
              ),
              const FieldGap(),
              CheckboxListTile(
                key: const Key('delegate'),
                contentPadding: EdgeInsets.zero,
                value: _delegate,
                onChanged: (bool? v) => setState(() => _delegate = v ?? false),
                title: Text(l10n.t('field.delegateToAdmin')),
                subtitle: Text(l10n.t('field.delegateHint')),
              ),
              if (!_delegate) ...<Widget>[
                const FieldGap(),
                Text(l10n.t('card.chooseTeachers'), style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                RankedPicker(
                  options: _teacherOptions(s, g),
                  selected: _teachers,
                  max: maxRanked,
                  onChanged: (List<String> v) => setState(() => _teachers = v),
                ),
              ],
            ],
          ),
        );
    }
  }
}
