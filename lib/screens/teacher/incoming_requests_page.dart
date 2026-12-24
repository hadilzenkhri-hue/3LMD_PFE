import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/localized_text.dart';
import '../../models/models.dart';
import '../../widgets/dashboard_widgets.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/status_badge.dart';

class IncomingRequestsPage extends StatelessWidget {
  const IncomingRequestsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final Teacher t = s.currentTeacher!;
    final List<StudentGroup> requests = s.incomingRequestsFor(t.id);

    return SectionPage(
      title: l10n.t('nav.incoming'),
      subtitle: l10n.t('page.incoming.subtitle'),
      children: <Widget>[
        if (t.isFull)
          NoticeBox(
            title: l10n.t('teacher.full'),
            text: l10n.format('review.full', <String, String>{'max': '${t.maxCapacity}'}),
          ),
        if (!s.isPhaseOpen(AppPhase.teacherReview))
          NoticeBox(title: l10n.t('phase.teacherReview'), text: l10n.t('phase.closed'), isError: false),
        if (requests.isEmpty)
          InfoCard(title: l10n.t('nav.incoming'), icon: Icons.inbox_rounded, child: EmptyHint(text: l10n.t('empty.noRequests'))),
        for (final StudentGroup g in requests) _RequestCard(group: g),
      ],
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.group});

  final StudentGroup group;

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final StudentGroup g = group;
    final int? rank = s.preferenceRankOf(g, s.currentTeacher!.id);

    return InfoCard(
      key: Key('request-${g.id}'),
      title: g.groupName,
      icon: Icons.groups_rounded,
      trailing: StatusBadge.request(g.requestStatus),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _RequestSummary(group: g, rank: rank),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            children: <Widget>[
              TextButton.icon(
                key: Key('details-${g.id}'),
                onPressed: () => showActionDialog(context, (_) => _RequestDetailsDialog(groupId: g.id)),
                icon: const Icon(Icons.visibility_rounded),
                label: Text(l10n.t('action.viewDetails')),
              ),
              OutlinedButton.icon(
                key: Key('reject-${g.id}'),
                onPressed: () => showActionDialog(context, (_) => RejectRequestDialog(group: g)),
                icon: const Icon(Icons.close_rounded),
                label: Text(l10n.t('action.reject')),
              ),
              FilledButton.icon(
                key: Key('accept-${g.id}'),
                onPressed: () => showResult(context, s.acceptIncomingRequest(g.id)),
                icon: const Icon(Icons.check_rounded),
                label: Text(l10n.t('action.accept')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RequestSummary extends StatelessWidget {
  const _RequestSummary({required this.group, required this.rank});

  final StudentGroup group;
  final int? rank;

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final StudentGroup g = group;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        InfoLine(label: l10n.t('field.leaderName'), value: '${g.leaderName} (${g.studentId})'),
        InfoLine(label: l10n.t('field.members'), value: g.members.join(l10n.isArabic ? '، ' : ', ')),
        InfoLine(label: l10n.t('field.specialty'), value: g.specialty),
        InfoLine(
          label: l10n.t('field.requestType'),
          value: g.requestType == null ? '—' : l10n.t('reqType.${g.requestType!.name}'),
        ),
        InfoLine(
          label: l10n.t('field.topic'),
          value: s.topicById(g.requestedTopicId)?.title ?? g.proposedTopicTitle ?? '—',
        ),
        InfoLine(
          label: l10n.t('field.preferenceRank'),
          value: rank == null ? l10n.t('field.notRanked') : l10n.format('field.rankN', <String, String>{'n': '$rank'}),
        ),
        if (g.submittedAt != null)
          InfoLine(label: l10n.t('field.submittedAt'), value: formatDateTime(context, g.submittedAt!)),
      ],
    );
  }
}

class _RequestDetailsDialog extends StatelessWidget {
  const _RequestDetailsDialog({required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final StudentGroup g = s.groupById(groupId)!;
    final Topic? topic = s.topicById(g.requestedTopicId);

    return AlertDialog(
      key: const Key('request-dialog'),
      scrollable: true,
      title: Text(g.groupName),
      content: SizedBox(
        width: 580,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Align(alignment: AlignmentDirectional.centerStart, child: StatusBadge.request(g.requestStatus)),
            const SizedBox(height: 12),
            _RequestSummary(group: g, rank: s.preferenceRankOf(g, s.currentTeacher!.id)),
            const SizedBox(height: 12),
            Text(l10n.t('field.description'), style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 4),
            Text(topic?.description ?? g.proposedTopicDesc ?? '—'),
            if (topic == null && (g.proposedTopicRequirements ?? '').isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              Text(l10n.t('field.requirements'), style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 4),
              Text(g.proposedTopicRequirements!),
            ],
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.t('action.close'))),
        if (g.requestStatus == RequestStatus.pending)
          FilledButton.tonalIcon(
            key: const Key('start-review'),
            onPressed: () => Navigator.of(context).pop(s.startReview(g.id)),
            icon: const Icon(Icons.rate_review_rounded),
            label: Text(l10n.t('action.startReview')),
          ),
      ],
    );
  }
}

/// Rejection with a mandatory reason (min. 10 characters).
class RejectRequestDialog extends StatefulWidget {
  const RejectRequestDialog({super.key, required this.group});

  final StudentGroup group;

  @override
  State<RejectRequestDialog> createState() => _RejectRequestDialogState();
}

class _RejectRequestDialogState extends State<RejectRequestDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _reason = TextEditingController();
  LocalizedText? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ActionResult r = context.read<AppState>().rejectIncomingRequest(widget.group.id, _reason.text);
    if (r.success) {
      Navigator.of(context).pop(r);
    } else {
      setState(() => _error = r.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Form(
      key: _formKey,
      child: DialogFrame(
        title: l10n.format('dialog.rejectTitle', <String, String>{'group': widget.group.groupName}),
        error: _error,
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.t('action.cancel'))),
          FilledButton.icon(
            key: const Key('confirm-reject'),
            onPressed: _submit,
            icon: const Icon(Icons.close_rounded),
            label: Text(l10n.t('action.reject')),
          ),
        ],
        children: <Widget>[
          Text(l10n.t('dialog.rejectHint')),
          const FieldGap(),
          TextFormField(
            key: const Key('reject-reason'),
            controller: _reason,
            autofocus: true,
            minLines: 3,
            maxLines: 6,
            decoration: InputDecoration(labelText: l10n.t('field.rejectionReason'), alignLabelWithHint: true),
            validator: (String? v) => (v ?? '').trim().length < 10 ? l10n.t('review.reasonRequired') : null,
          ),
        ],
      ),
    );
  }
}
