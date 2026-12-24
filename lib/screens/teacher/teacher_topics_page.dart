import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/localized_text.dart';
import '../../models/models.dart';
import '../../widgets/dashboard_widgets.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/domain_cards.dart';

class TeacherTopicsPage extends StatelessWidget {
  const TeacherTopicsPage({super.key});

  Future<void> _close(BuildContext context, AppState s, Topic t) async {
    final AppLocalizations l10n = context.l10n;
    final bool ok = await confirmAction(
      context,
      title: l10n.t('dialog.closeTopicTitle'),
      message: l10n.format('dialog.closeTopicMessage', <String, String>{'topic': t.title}),
      confirmLabel: l10n.t('action.closeTopic'),
      destructive: true,
    );
    if (ok && context.mounted) showResult(context, s.closeTopic(t.id));
  }

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final List<Topic> topics = s.topicsOfTeacher(s.currentTeacher!.id);
    int count(TopicStatus st) => topics.where((Topic t) => t.status == st).length;

    return SectionPage(
      title: l10n.t('nav.myTopics'),
      subtitle: l10n.t('page.myTopics.subtitle'),
      actions: <Widget>[
        FilledButton.icon(
          key: const Key('add-topic'),
          onPressed: () => showActionDialog(context, (_) => const TopicFormDialog()),
          icon: const Icon(Icons.add_rounded),
          label: Text(l10n.t('action.addTopic')),
        ),
      ],
      children: <Widget>[
        StatGrid(children: <Widget>[
          for (final TopicStatus st in TopicStatus.values)
            StatCard(icon: Icons.library_books_rounded, label: l10n.t('topicStatus.${st.name}'), value: '${count(st)}'),
        ]),
        if (topics.isEmpty) EmptyHint(text: l10n.t('empty.none')),
        for (final Topic t in topics)
          Card(
            key: Key('topic-${t.id}'),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  TopicTile(topic: t),
                  InfoLine(
                    label: l10n.t('field.assignedGroup'),
                    value: s.groupById(t.assignedGroupId)?.groupName ?? l10n.t('field.none'),
                  ),
                  if (t.status != TopicStatus.closed) ...<Widget>[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.end,
                      children: <Widget>[
                        if (t.assignedGroupId == null)
                          OutlinedButton.icon(
                            key: Key('edit-topic-${t.id}'),
                            onPressed: () => showActionDialog(context, (_) => TopicFormDialog(topic: t)),
                            icon: const Icon(Icons.edit_rounded),
                            label: Text(l10n.t('action.edit')),
                          ),
                        OutlinedButton.icon(
                          key: Key('close-topic-${t.id}'),
                          onPressed: () => _close(context, s, t),
                          icon: const Icon(Icons.lock_rounded),
                          label: Text(l10n.t('action.closeTopic')),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Add (topic == null) or edit a topic.
class TopicFormDialog extends StatefulWidget {
  const TopicFormDialog({super.key, this.topic});

  final Topic? topic;

  @override
  State<TopicFormDialog> createState() => _TopicFormDialogState();
}

class _TopicFormDialogState extends State<TopicFormDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _desc;
  late final TextEditingController _req;
  late String _specialty;
  late int _maxStudents;
  LocalizedText? _error;

  @override
  void initState() {
    super.initState();
    final Topic? t = widget.topic;
    _title = TextEditingController(text: t?.title ?? '');
    _desc = TextEditingController(text: t?.description ?? '');
    _req = TextEditingController(text: t?.requirements ?? '');
    _specialty = t?.specialty ?? context.read<AppState>().currentTeacher!.specialty;
    _maxStudents = t?.maxStudents ?? 2;
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _req.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final AppState s = context.read<AppState>();
    final Topic? t = widget.topic;
    final ActionResult r = t == null
        ? s.addTopic(
            title: _title.text,
            description: _desc.text,
            requirements: _req.text,
            specialty: _specialty,
            maxStudents: _maxStudents,
          )
        : s.updateTopic(
            t.id,
            title: _title.text,
            description: _desc.text,
            requirements: _req.text,
            specialty: _specialty,
            maxStudents: _maxStudents,
          );
    if (r.success) {
      Navigator.of(context).pop(r);
    } else {
      setState(() => _error = r.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AppState s = context.watch<AppState>();
    final bool editing = widget.topic != null;

    return Form(
      key: _formKey,
      child: DialogFrame(
        title: l10n.t(editing ? 'dialog.editTopic' : 'action.addTopic'),
        error: _error,
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.t('action.cancel'))),
          FilledButton.icon(
            key: const Key('save-topic'),
            onPressed: _save,
            icon: const Icon(Icons.save_rounded),
            label: Text(l10n.t(editing ? 'action.save' : 'action.submitForApproval')),
          ),
        ],
        children: <Widget>[
          if (editing && widget.topic!.status == TopicStatus.approved)
            NoticeBox(title: l10n.t('dialog.note'), text: l10n.t('dialog.editResubmits'), isError: false),
          if (editing && widget.topic!.adminNote != null)
            NoticeBox(title: l10n.t('field.adminNote'), text: widget.topic!.adminNote!, isError: false),
          if (editing) const FieldGap(),
          TextFormField(
            key: const Key('topic-title'),
            controller: _title,
            autofocus: true,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: l10n.t('field.title')),
            validator: (String? v) => (v ?? '').trim().length < 5 ? l10n.t('req.titleTooShort') : null,
          ),
          const FieldGap(),
          TextFormField(
            key: const Key('topic-desc'),
            controller: _desc,
            minLines: 3,
            maxLines: 6,
            decoration: InputDecoration(labelText: l10n.t('field.description'), alignLabelWithHint: true),
            validator: (String? v) => (v ?? '').trim().length < 10 ? l10n.t('req.descTooShort') : null,
          ),
          const FieldGap(),
          TextFormField(
            key: const Key('topic-req'),
            controller: _req,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(labelText: l10n.t('field.requirements'), alignLabelWithHint: true),
          ),
          const FieldGap(),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              SizedBox(
                width: 280,
                child: DropdownButtonFormField<String>(
                  initialValue: _specialty,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.t('field.specialty')),
                  items: <DropdownMenuItem<String>>[
                    for (final String sp in s.specialties) DropdownMenuItem<String>(value: sp, child: Text(sp)),
                  ],
                  onChanged: (String? v) => setState(() => _specialty = v ?? _specialty),
                ),
              ),
              SizedBox(
                width: 180,
                child: DropdownButtonFormField<int>(
                  initialValue: _maxStudents,
                  decoration: InputDecoration(labelText: l10n.t('field.maxStudentsLabel')),
                  items: <DropdownMenuItem<int>>[
                    for (int i = 1; i <= StudentGroup.maxMembers; i++)
                      DropdownMenuItem<int>(value: i, child: Text('$i')),
                  ],
                  onChanged: (int? v) => setState(() => _maxStudents = v ?? _maxStudents),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
