import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/localized_text.dart';
import '../../models/models.dart';
import '../../widgets/dashboard_widgets.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/domain_cards.dart';
import '../shell/shell_scope.dart';

/// Project workspace: unlocked once the group has a supervisor.
class WorkspacePage extends StatelessWidget {
  const WorkspacePage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final StudentGroup g = s.currentGroup!;

    if (!g.hasSupervisor) {
      return SectionPage(
        title: l10n.t('nav.workspace'),
        subtitle: l10n.t('page.workspace.subtitle'),
        children: <Widget>[
          InfoCard(
            key: const Key('workspace-locked'),
            title: l10n.t('card.workspaceLocked'),
            icon: Icons.lock_rounded,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(l10n.t('empty.noSupervisor')),
                const SizedBox(height: 12),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FilledButton.tonalIcon(
                    onPressed: () => ShellScope.navigate(context, 'status'),
                    icon: const Icon(Icons.assignment_rounded),
                    label: Text(l10n.t('nav.myRequest')),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final Teacher? t = s.teacherById(g.assignedTeacherId);
    final Topic? topic = s.topicById(g.assignedTopicId);

    return SectionPage(
      title: l10n.t('nav.workspace'),
      subtitle: l10n.t('page.workspace.subtitle'),
      actions: <Widget>[
        FilledButton.icon(
          key: const Key('upload-file'),
          onPressed: () => showActionDialog(context, (_) => const UploadFileDialog()),
          icon: const Icon(Icons.upload_file_rounded),
          label: Text(l10n.t('action.uploadFile')),
        ),
      ],
      children: <Widget>[
        InfoCard(
          title: topic?.title ?? g.proposedTopicTitle ?? '—',
          icon: Icons.topic_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              InfoLine(label: l10n.t('field.teacher'), value: t == null ? '—' : '${t.name} (${t.rank})'),
              if (t != null) InfoLine(label: l10n.t('field.email'), value: t.email),
              InfoLine(label: l10n.t('field.specialty'), value: g.specialty),
              if (topic != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(topic.description),
              ],
              const SizedBox(height: 16),
              Text(l10n.t('card.progress'), style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 6),
              ProgressLine(percent: g.progressPercent),
            ],
          ),
        ),
        InfoCard(
          title: l10n.format('card.filesCount', <String, String>{'count': '${g.uploadedFiles.length}'}),
          icon: Icons.folder_rounded,
          child: FileList(
            files: g.uploadedFiles,
            onDownload: (UploadedFile f) => showResultDialog(context, s.downloadFile(g.id, f.name)),
          ),
        ),
        InfoCard(
          title: l10n.t('card.teacherNotes'),
          icon: Icons.comment_rounded,
          child: NotesList(notes: g.teacherNotes),
        ),
      ],
    );
  }
}

enum _SizeUnit { kb, mb }

/// Mock upload: file name + simulated size; the date is "now".
class UploadFileDialog extends StatefulWidget {
  const UploadFileDialog({super.key});

  @override
  State<UploadFileDialog> createState() => _UploadFileDialogState();
}

class _UploadFileDialogState extends State<UploadFileDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _size = TextEditingController(text: '1');
  _SizeUnit _unit = _SizeUnit.mb;
  LocalizedText? _error;

  @override
  void dispose() {
    _name.dispose();
    _size.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final double size = double.parse(_size.text.trim().replaceAll(',', '.'));
    final int bytes = (size * (_unit == _SizeUnit.mb ? 1024 * 1024 : 1024)).round();
    final ActionResult r = context.read<AppState>().uploadMockFile(_name.text, bytes);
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
    return Form(
      key: _formKey,
      child: DialogFrame(
        title: l10n.t('action.uploadFile'),
        error: _error,
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.t('action.cancel'))),
          FilledButton.icon(
            key: const Key('confirm-upload'),
            onPressed: _submit,
            icon: const Icon(Icons.upload_rounded),
            label: Text(l10n.t('action.upload')),
          ),
        ],
        children: <Widget>[
          TextFormField(
            key: const Key('upload-name'),
            controller: _name,
            autofocus: true,
            textDirection: TextDirection.ltr,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: l10n.t('field.fileName'),
              hintText: 'chapter_1.pdf',
              helperText: l10n.format('field.allowedTypes', <String, String>{
                'types': AppState.allowedFileExtensions.join(', '),
              }),
            ),
            validator: (String? v) => (v ?? '').trim().isEmpty ? l10n.t('requiredField') : null,
          ),
          const FieldGap(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: TextFormField(
                  key: const Key('upload-size'),
                  controller: _size,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(labelText: l10n.t('field.fileSize')),
                  validator: (String? v) {
                    final double? n = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
                    return n == null || n <= 0 ? l10n.t('field.positiveNumber') : null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 110,
                child: DropdownButtonFormField<_SizeUnit>(
                  initialValue: _unit,
                  decoration: InputDecoration(labelText: l10n.t('field.unit')),
                  items: const <DropdownMenuItem<_SizeUnit>>[
                    DropdownMenuItem<_SizeUnit>(value: _SizeUnit.kb, child: Text('KB')),
                    DropdownMenuItem<_SizeUnit>(value: _SizeUnit.mb, child: Text('MB')),
                  ],
                  onChanged: (_SizeUnit? u) => setState(() => _unit = u ?? _SizeUnit.mb),
                ),
              ),
            ],
          ),
          const FieldGap(),
          InfoLine(label: l10n.t('field.date'), value: formatDateTime(context, s.now)),
        ],
      ),
    );
  }
}
