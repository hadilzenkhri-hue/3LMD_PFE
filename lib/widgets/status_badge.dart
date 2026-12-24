import 'package:material_ui/material_ui.dart';

import '../core/l10n/app_localizations.dart';
import '../core/theme/app_colors.dart';
import '../models/enums.dart';

/// Color tone of a badge.
enum ProjectStatus { accepted, pending, rejected, draft }

/// Rounded pill showing a status in its semantic color.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status, this.labelKey});

  StatusBadge.request(RequestStatus s, {super.key})
      : status = switch (s) {
          RequestStatus.approved || RequestStatus.adminAssigned => ProjectStatus.accepted,
          RequestStatus.pending || RequestStatus.teacherReview => ProjectStatus.pending,
          RequestStatus.rejected => ProjectStatus.rejected,
          RequestStatus.draft => ProjectStatus.draft,
        },
        labelKey = 'status.${s.name}';

  StatusBadge.topic(TopicStatus s, {super.key})
      : status = switch (s) {
          TopicStatus.approved => ProjectStatus.accepted,
          TopicStatus.pendingApproval => ProjectStatus.pending,
          TopicStatus.rejected => ProjectStatus.rejected,
          TopicStatus.closed => ProjectStatus.draft,
        },
        labelKey = 'topicStatus.${s.name}';

  final ProjectStatus status;

  /// Overrides the default label for [status].
  final String? labelKey;

  @override
  Widget build(BuildContext context) {
    final StatusColors colors = Theme.of(context).extension<StatusColors>() ?? StatusColors.light;
    final AppLocalizations l10n = context.l10n;

    final (Color color, String label, IconData icon) = switch (status) {
      ProjectStatus.accepted => (colors.accepted, l10n.statusAccepted, Icons.check_circle_rounded),
      ProjectStatus.pending => (colors.pending, l10n.statusPending, Icons.schedule_rounded),
      ProjectStatus.rejected => (colors.rejected, l10n.statusRejected, Icons.cancel_rounded),
      ProjectStatus.draft => (colors.draft, l10n.statusDraft, Icons.edit_note_rounded),
    };

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 10, 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            labelKey == null ? label : l10n.t(labelKey!),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
