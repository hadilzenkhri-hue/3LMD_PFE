import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/l10n/app_localizations.dart';
import '../../models/models.dart';
import '../../widgets/dashboard_widgets.dart';
import '../../widgets/domain_cards.dart';
import '../../widgets/status_badge.dart';
import '../shell/shell_scope.dart';

enum _Tab { topics, teachers }

enum _Availability { all, available, unavailable }

/// Searchable catalog of topics and supervisors.
class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final TextEditingController _search = TextEditingController();
  _Tab _tab = _Tab.topics;
  String? _specialty;
  String? _teacherId;
  _Availability _availability = _Availability.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(String text) =>
      text.toLowerCase().contains(_search.text.trim().toLowerCase());

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;

    final List<Topic> topics = s.topics
        .where(
          (Topic t) =>
              t.status == TopicStatus.approved ||
              t.status == TopicStatus.closed,
        )
        .where((Topic t) => _specialty == null || t.specialty == _specialty)
        .where((Topic t) => _teacherId == null || t.teacherId == _teacherId)
        .where(
          (Topic t) => switch (_availability) {
            _Availability.all => true,
            _Availability.available => t.isAvailable,
            _Availability.unavailable => !t.isAvailable,
          },
        )
        .where(
          (Topic t) =>
              _matches(t.title) ||
              _matches(t.description) ||
              _matches(s.teacherById(t.teacherId)?.name ?? ''),
        )
        .toList();

    final List<Teacher> teachers = s.teachers
        .where((Teacher t) => _specialty == null || t.specialty == _specialty)
        .where(
          (Teacher t) => switch (_availability) {
            _Availability.all => true,
            _Availability.available => !t.isFull,
            _Availability.unavailable => t.isFull,
          },
        )
        .where(
          (Teacher t) =>
              _matches(t.name) || t.keywords.any(_matches) || _matches(t.bio),
        )
        .toList();

    return SectionPage(
      title: l10n.t('nav.explore'),
      subtitle: l10n.t('page.explore.subtitle'),
      children: <Widget>[
        SegmentedButton<_Tab>(
          segments: <ButtonSegment<_Tab>>[
            ButtonSegment<_Tab>(
              value: _Tab.topics,
              icon: const Icon(Icons.topic_rounded),
              label: Text(
                l10n.format('explore.topicsTab', <String, String>{
                  'count': '${topics.length}',
                }),
              ),
            ),
            ButtonSegment<_Tab>(
              value: _Tab.teachers,
              icon: const Icon(Icons.co_present_rounded),
              label: Text(
                l10n.format('explore.teachersTab', <String, String>{
                  'count': '${teachers.length}',
                }),
              ),
            ),
          ],
          selected: <_Tab>{_tab},
          onSelectionChanged: (Set<_Tab> v) => setState(() => _tab = v.first),
        ),
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double available = constraints.maxWidth;
            final bool compact = available < 640;
            final double searchWidth = compact ? available : 320;
            final double filterWidth = compact
                ? available
                : (available < 1100 ? (available - 12) / 2 : 220);
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: <Widget>[
                SizedBox(
                  width: searchWidth,
                  child: TextField(
                    key: const Key('explore-search'),
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      labelText: l10n.t('explore.search'),
                      floatingLabelBehavior: FloatingLabelBehavior.auto,
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: l10n.t('action.clear'),
                              onPressed: () => setState(_search.clear),
                              icon: const Icon(Icons.close_rounded),
                            ),
                    ),
                  ),
                ),
                SizedBox(
                  width: filterWidth,
                  child: DropdownButtonFormField<String?>(
                    initialValue: _specialty,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.t('field.specialty'),
                    ),
                    items: <DropdownMenuItem<String?>>[
                      DropdownMenuItem<String?>(
                        child: Text(l10n.t('filter.all')),
                      ),
                      for (final String sp in s.specialties)
                        DropdownMenuItem<String?>(
                          value: sp,
                          child: Text(sp, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (String? v) => setState(() => _specialty = v),
                  ),
                ),
                if (_tab == _Tab.topics)
                  SizedBox(
                    width: filterWidth,
                    child: DropdownButtonFormField<String?>(
                      initialValue: _teacherId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: l10n.t('field.teacher'),
                      ),
                      items: <DropdownMenuItem<String?>>[
                        DropdownMenuItem<String?>(
                          child: Text(l10n.t('filter.all')),
                        ),
                        for (final Teacher t in s.teachers)
                          DropdownMenuItem<String?>(
                            value: t.id,
                            child: Text(
                              t.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (String? v) => setState(() => _teacherId = v),
                    ),
                  ),
                SizedBox(
                  width: filterWidth,
                  child: DropdownButtonFormField<_Availability>(
                    initialValue: _availability,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.t('filter.availability'),
                    ),
                    items: <DropdownMenuItem<_Availability>>[
                      for (final _Availability a in _Availability.values)
                        DropdownMenuItem<_Availability>(
                          value: a,
                          child: Text(l10n.t('filter.${a.name}')),
                        ),
                    ],
                    onChanged: (_Availability? v) =>
                        setState(() => _availability = v ?? _Availability.all),
                  ),
                ),
              ],
            );
          },
        ),
        if (_tab == _Tab.topics)
          topics.isEmpty
              ? EmptyHint(
                  text: l10n.t('empty.noResults'),
                  icon: Icons.search_off_rounded,
                )
              : CardGrid(
                  children: <Widget>[
                    for (final Topic t in topics)
                      TopicCard(
                        topic: t,
                        actions: <Widget>[
                          TextButton.icon(
                            key: Key('topic-details-${t.id}'),
                            onPressed: () => showTopicDetails(context, t),
                            icon: const Icon(Icons.visibility_rounded),
                            label: Text(l10n.t('action.viewDetails')),
                          ),
                        ],
                      ),
                  ],
                )
        else
          teachers.isEmpty
              ? EmptyHint(
                  text: l10n.t('empty.noResults'),
                  icon: Icons.search_off_rounded,
                )
              : CardGrid(
                  children: <Widget>[
                    for (final Teacher t in teachers)
                      TeacherCard(
                        teacher: t,
                        actions: <Widget>[
                          TextButton.icon(
                            key: Key('teacher-details-${t.id}'),
                            onPressed: () => showTeacherDetails(context, t),
                            icon: const Icon(Icons.visibility_rounded),
                            label: Text(l10n.t('action.viewDetails')),
                          ),
                        ],
                      ),
                  ],
                ),
      ],
    );
  }
}

/// Translation key explaining why the group cannot apply right now, or null.
String? _blockReason(StudentGroup g) {
  if (g.hasSupervisor) return 'req.alreadyAssigned';
  if (g.requestStatus.isActive) return 'req.alreadyActive';
  return null;
}

/// Topic details with "Apply to this topic" (opens the prefilled request form).
Future<void> showTopicDetails(BuildContext pageContext, Topic topic) {
  return showDialog<void>(
    context: pageContext,
    builder: (BuildContext ctx) {
      final AppState s = ctx.watch<AppState>();
      final AppLocalizations l10n = ctx.l10n;
      final StudentGroup g = s.currentGroup!;
      final String? reason =
          _blockReason(g) ??
          (!topic.isAvailable
              ? 'req.topicUnavailable'
              : (topic.specialty != g.specialty
                    ? 'req.specialtyMismatch'
                    : null));
      return AlertDialog(
        key: const Key('topic-dialog'),
        scrollable: true,
        title: Text(topic.title),
        content: SizedBox(
          width: 560,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: StatusBadge.topic(topic.status),
              ),
              const SizedBox(height: 12),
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
              const SizedBox(height: 12),
              Text(
                l10n.t('field.description'),
                style: Theme.of(ctx).textTheme.labelLarge,
              ),
              const SizedBox(height: 4),
              Text(topic.description),
              const SizedBox(height: 12),
              Text(
                l10n.t('field.requirements'),
                style: Theme.of(ctx).textTheme.labelLarge,
              ),
              const SizedBox(height: 4),
              Text(topic.requirements.isEmpty ? '—' : topic.requirements),
              if (reason != null) ...<Widget>[
                const SizedBox(height: 16),
                NoticeBox(
                  title: l10n.t('dialog.cannotApply'),
                  text: l10n.t(reason),
                  isError: false,
                ),
              ],
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.t('action.close')),
          ),
          FilledButton.icon(
            key: const Key('apply-topic'),
            onPressed: reason != null
                ? null
                : () {
                    Navigator.of(ctx).pop();
                    ShellScope.navigate(
                      pageContext,
                      'submit',
                      arguments: SubmitPrefill(
                        mode: RequestType.existingTopic,
                        topicId: topic.id,
                      ),
                    );
                  },
            icon: const Icon(Icons.send_rounded),
            label: Text(l10n.t('action.applyTopic')),
          ),
        ],
      );
    },
  );
}

/// Teacher details with "Request this supervisor".
Future<void> showTeacherDetails(BuildContext pageContext, Teacher teacher) {
  return showDialog<void>(
    context: pageContext,
    builder: (BuildContext ctx) {
      final AppState s = ctx.watch<AppState>();
      final AppLocalizations l10n = ctx.l10n;
      final String? reason =
          _blockReason(s.currentGroup!) ??
          (teacher.isFull ? 'review.teacherIsFull' : null);
      final List<Topic> topics = s
          .topicsOfTeacher(teacher.id)
          .where((Topic t) => t.isAvailable)
          .toList();
      return AlertDialog(
        key: const Key('teacher-dialog'),
        scrollable: true,
        title: Text(teacher.name),
        content: SizedBox(
          width: 560,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              InfoLine(label: l10n.t('field.rank'), value: teacher.rank),
              InfoLine(
                label: l10n.t('field.specialty'),
                value: teacher.specialty,
              ),
              InfoLine(label: l10n.t('field.email'), value: teacher.email),
              const SizedBox(height: 8),
              Text(teacher.bio),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  for (final String k in teacher.keywords) Chip(label: Text(k)),
                ],
              ),
              const SizedBox(height: 12),
              CapacityBar(teacher: teacher),
              const SizedBox(height: 12),
              Text(
                l10n.t('card.availableTopics'),
                style: Theme.of(ctx).textTheme.labelLarge,
              ),
              if (topics.isEmpty) EmptyHint(text: l10n.t('empty.none')),
              for (final Topic t in topics)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.topic_rounded),
                  title: Text(t.title),
                ),
              if (reason != null) ...<Widget>[
                const SizedBox(height: 16),
                NoticeBox(
                  title: l10n.t('dialog.cannotApply'),
                  text: l10n.t(reason),
                  isError: false,
                ),
              ],
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.t('action.close')),
          ),
          FilledButton.icon(
            key: const Key('request-teacher'),
            onPressed: reason != null
                ? null
                : () {
                    Navigator.of(ctx).pop();
                    ShellScope.navigate(
                      pageContext,
                      'submit',
                      arguments: SubmitPrefill(
                        mode: RequestType.directTeacher,
                        teacherId: teacher.id,
                      ),
                    );
                  },
            icon: const Icon(Icons.send_rounded),
            label: Text(l10n.t('action.requestTeacher')),
          ),
        ],
      );
    },
  );
}
