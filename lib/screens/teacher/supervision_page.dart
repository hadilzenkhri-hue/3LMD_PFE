import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/localized_text.dart';
import '../../models/models.dart';
import '../../widgets/dashboard_widgets.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/domain_cards.dart';
import '../../widgets/status_badge.dart';

/// Supervised groups (list) and follow-up of the selected one (details).
class SupervisionPage extends StatefulWidget {
  const SupervisionPage({super.key});

  @override
  State<SupervisionPage> createState() => _SupervisionPageState();
}

class _SupervisionPageState extends State<SupervisionPage> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final List<StudentGroup> groups = s.groupsSupervisedBy(s.currentTeacher!.id);
    final StudentGroup? selected =
        groups.where((StudentGroup g) => g.id == _selectedId).firstOrNull ?? groups.firstOrNull;

    final Widget list = InfoCard(
      title: l10n.format('card.supervisedCount', <String, String>{'count': '${groups.length}'}),
      icon: Icons.groups_rounded,
      child: Column(
        children: <Widget>[
          if (groups.isEmpty) EmptyHint(text: l10n.t('empty.noGroups')),
          for (final StudentGroup g in groups)
            ListTile(
              key: Key('supervise-${g.id}'),
              selected: g.id == selected?.id,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              onTap: () => setState(() => _selectedId = g.id),
              leading: CircleAvatar(child: Text('${g.progressPercent}')),
              title: Text(g.groupName),
              subtitle: Text(s.topicById(g.assignedTopicId)?.title ?? g.proposedTopicTitle ?? '—', maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
        ],
      ),
    );

    return SectionPage(
      title: l10n.t('nav.supervision'),
      subtitle: l10n.t('page.supervised.subtitle'),
      children: <Widget>[
        LayoutBuilder(builder: (BuildContext context, BoxConstraints c) {
          final Widget? detail = selected == null
              ? null
              : _GroupFollowUp(key: ValueKey<String>('follow-${selected.id}'), group: selected);
          if (c.maxWidth >= 900) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(width: 320, child: list),
                const SizedBox(width: 16),
                Expanded(child: detail ?? const SizedBox.shrink()),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              list,
              if (detail != null) ...<Widget>[const SizedBox(height: 16), detail],
            ],
          );
        }),
      ],
    );
  }
}

class _GroupFollowUp extends StatefulWidget {
  const _GroupFollowUp({super.key, required this.group});

  final StudentGroup group;

  @override
  State<_GroupFollowUp> createState() => _GroupFollowUpState();
}

class _GroupFollowUpState extends State<_GroupFollowUp> {
  final TextEditingController _note = TextEditingController();
  late double _progress = widget.group.progressPercent.toDouble();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _addNote(AppState s) {
    final ActionResult r = s.addTeacherNote(widget.group.id, _note.text);
    if (r.success) _note.clear();
    showResult(context, r);
  }

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final StudentGroup g = widget.group;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        InfoCard(
          title: g.groupName,
          icon: Icons.groups_rounded,
          trailing: StatusBadge.request(g.requestStatus),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              InfoLine(label: l10n.t('field.members'), value: g.members.join(l10n.isArabic ? '، ' : ', ')),
              InfoLine(label: l10n.t('field.topic'), value: s.topicById(g.assignedTopicId)?.title ?? g.proposedTopicTitle ?? '—'),
              if (g.defenseInfo != null)
                InfoLine(
                  label: l10n.t('nav.defense'),
                  value: '${formatDate(context, g.defenseInfo!.date)} · ${g.defenseInfo!.time} · ${g.defenseInfo!.room}',
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        InfoCard(
          title: l10n.t('card.progress'),
          icon: Icons.trending_up_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ProgressLine(percent: g.progressPercent),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Slider(
                      key: const Key('progress-slider'),
                      value: _progress,
                      max: 100,
                      divisions: 20,
                      label: '${_progress.round()}%',
                      onChanged: (double v) => setState(() => _progress = v),
                    ),
                  ),
                  SizedBox(width: 48, child: Text('${_progress.round()}%', textAlign: TextAlign.end)),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    key: const Key('update-progress'),
                    onPressed: () => showResult(context, s.updateGroupProgress(g.id, _progress.round())),
                    child: Text(l10n.t('action.updateProgress')),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        InfoCard(
          title: l10n.format('card.filesCount', <String, String>{'count': '${g.uploadedFiles.length}'}),
          icon: Icons.folder_rounded,
          child: FileList(
            files: g.uploadedFiles,
            onDownload: (UploadedFile f) => showResultDialog(context, s.downloadFile(g.id, f.name)),
          ),
        ),
        const SizedBox(height: 16),
        InfoCard(
          title: l10n.t('card.notesHistory'),
          icon: Icons.comment_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              NotesList(notes: g.teacherNotes),
              const SizedBox(height: 12),
              TextField(
                key: const Key('note-field'),
                controller: _note,
                minLines: 2,
                maxLines: 4,
                decoration: InputDecoration(labelText: l10n.t('field.newNote'), alignLabelWithHint: true),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FilledButton.icon(
                  key: const Key('add-note'),
                  onPressed: () => _addNote(s),
                  icon: const Icon(Icons.add_comment_rounded),
                  label: Text(l10n.t('action.addNote')),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
