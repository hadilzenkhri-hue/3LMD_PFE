// ignore_for_file: curly_braces_in_flow_control_structures

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/l10n/app_localizations.dart';
import '../models/models.dart';
import 'dashboard_widgets.dart';
import 'status_badge.dart';

/// Responsive grid for cards: 1, 2 or 3 columns.
class CardGrid extends StatelessWidget {
  const CardGrid({super.key, required this.children, this.minCardWidth = 340});

  final List<Widget> children;
  final double minCardWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        const double gap = 16;
        final int columns = (c.maxWidth / minCardWidth).floor().clamp(1, 3);
        final double width = (c.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: <Widget>[
            for (final Widget w in children) SizedBox(width: width, child: w),
          ],
        );
      },
    );
  }
}

/// Teacher summary card with optional action buttons.
class TeacherCard extends StatelessWidget {
  const TeacherCard({
    super.key,
    required this.teacher,
    this.actions = const <Widget>[],
  });

  final Teacher teacher;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TextTheme tt = Theme.of(context).textTheme;
    return InfoCard(
      title: teacher.name,
      icon: Icons.co_present_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              '${teacher.rank} · ${teacher.specialty}',
              style: tt.bodySmall,
            ),
          ),
          const SizedBox(height: 8),
          Directionality(
            textDirection: textDirectionFor(
              teacher.bio,
              Directionality.of(context),
            ),
            child: Text(
              teacher.bio,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (final String k in teacher.keywords)
                Chip(label: Text(k), visualDensity: VisualDensity.compact),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            l10n.format('field.capacityRange', <String, String>{
              'min': '${teacher.minCapacity}',
              'max': '${teacher.maxCapacity}',
            }),
            style: tt.labelLarge,
          ),
          const SizedBox(height: 6),
          CapacityBar(teacher: teacher),
          const SizedBox(height: 6),
          Text(
            l10n.countLabel('seats', teacher.remainingCapacity),
            style: tt.bodySmall,
          ),
          if (actions.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: actions,
            ),
          ],
        ],
      ),
    );
  }
}

/// Topic card for catalogs, with optional action buttons.
class TopicCard extends StatelessWidget {
  const TopicCard({
    super.key,
    required this.topic,
    this.actions = const <Widget>[],
  });

  final Topic topic;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final TextTheme tt = Theme.of(context).textTheme;
    final String? group = s.groupById(topic.assignedGroupId)?.groupName;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Directionality(
                    textDirection: textDirectionFor(
                      topic.title,
                      Directionality.of(context),
                    ),
                    child: Text(
                      topic.title,
                      style: tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge.topic(topic.status),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              s.teacherById(topic.teacherId)?.name ?? '—',
              style: tt.bodyMedium,
            ),
            const SizedBox(height: 4),
            Directionality(
              textDirection: textDirectionFor(
                topic.specialty,
                Directionality.of(context),
              ),
              child: Text(
                '${topic.specialty} · ${l10n.format('field.maxStudents', <String, String>{'max': '${topic.maxStudents}'})}',
                style: tt.bodySmall,
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: topic.isAvailable
                  ? const StatusBadge(
                      status: ProjectStatus.accepted,
                      labelKey: 'topic.available',
                    )
                  : StatusBadge(
                      status: ProjectStatus.draft,
                      labelKey: group == null
                          ? 'topic.unavailable'
                          : 'topic.taken',
                    ),
            ),
            if (group != null) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                l10n.format('field.assignedTo', <String, String>{
                  'group': group,
                }),
                style: tt.bodySmall,
              ),
            ],
            if (actions.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: actions,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Topic line with its status and any rejection reason / admin note.
class TopicTile extends StatelessWidget {
  const TopicTile({super.key, required this.topic, this.showTeacher = false});

  final Topic topic;
  final bool showTeacher;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final String? teacher = showTeacher
        ? context.watch<AppState>().teacherById(topic.teacherId)?.name
        : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Directionality(
                      textDirection: textDirectionFor(
                        topic.title,
                        Directionality.of(context),
                      ),
                      child: Text(
                        topic.title,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      <String>[
                        ?teacher,
                        topic.specialty,
                        l10n.format('field.maxStudents', <String, String>{
                          'max': '${topic.maxStudents}',
                        }),
                      ].join(' · '),
                      textDirection: textDirectionFor(
                        <String>[
                          ?teacher,
                          topic.specialty,
                        ].whereType<String>().join(' · '),
                        Directionality.of(context),
                      ),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge.topic(topic.status),
            ],
          ),
          if (topic.rejectionReason != null) ...<Widget>[
            const SizedBox(height: 8),
            NoticeBox(
              title: l10n.t('field.rejectionReason'),
              text: topic.rejectionReason!,
            ),
          ],
          if (topic.adminNote != null) ...<Widget>[
            const SizedBox(height: 8),
            NoticeBox(
              title: l10n.t('field.adminNote'),
              text: topic.adminNote!,
              isError: false,
            ),
          ],
        ],
      ),
    );
  }
}

/// Date, room and jury of a defense.
class DefenseDetails extends StatelessWidget {
  const DefenseDetails({super.key, required this.slot});

  final DefenseSlot slot;

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        InfoLine(
          label: l10n.t('field.date'),
          value: formatDate(context, slot.date),
        ),
        InfoLine(label: l10n.t('field.time'), value: slot.time),
        InfoLine(label: l10n.t('field.room'), value: slot.room),
        const SizedBox(height: 8),
        Text(
          l10n.t('field.committee'),
          style: Theme.of(context).textTheme.labelLarge,
        ),
        for (final String id in slot.committee)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.person_rounded),
            title: Text(s.teacherById(id)?.name ?? id),
            subtitle: Text(s.teacherById(id)?.rank ?? ''),
          ),
      ],
    );
  }
}

/// List of uploaded files with an optional per-file action.
class FileList extends StatelessWidget {
  const FileList({super.key, required this.files, this.onDownload});

  final List<UploadedFile> files;
  final ValueChanged<UploadedFile>? onDownload;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    if (files.isEmpty)
      return EmptyHint(
        text: l10n.t('empty.noFiles'),
        icon: Icons.folder_open_rounded,
      );
    return Column(
      children: <Widget>[
        for (final UploadedFile f in files)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.description_rounded),
            title: Text(f.name),
            subtitle: Text(
              '${f.readableSize} · ${formatDateTime(context, f.date)}',
            ),
            trailing: onDownload == null
                ? null
                : IconButton(
                    key: Key('download-${f.name}'),
                    tooltip: l10n.t('action.download'),
                    onPressed: () => onDownload!(f),
                    icon: const Icon(Icons.download_rounded),
                  ),
          ),
      ],
    );
  }
}

/// Supervisor notes, oldest first.
class NotesList extends StatelessWidget {
  const NotesList({super.key, required this.notes});

  final List<String> notes;

  @override
  Widget build(BuildContext context) {
    if (notes.isEmpty)
      return EmptyHint(
        text: context.l10n.t('empty.noNotes'),
        icon: Icons.comment_rounded,
      );
    return Column(
      children: <Widget>[
        for (int i = 0; i < notes.length; i++)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(radius: 14, child: Text('${i + 1}')),
            title: Text(notes[i]),
          ),
      ],
    );
  }
}
