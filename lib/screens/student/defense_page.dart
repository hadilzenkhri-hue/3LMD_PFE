import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/l10n/app_localizations.dart';
import '../../models/models.dart';
import '../../widgets/dashboard_widgets.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/domain_cards.dart';

class StudentDefensePage extends StatelessWidget {
  const StudentDefensePage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final DefenseSlot? d = s.currentGroup!.defenseInfo;

    return SectionPage(
      title: l10n.t('nav.defense'),
      subtitle: l10n.t('page.defense.subtitle'),
      actions: <Widget>[
        FilledButton.icon(
          key: const Key('download-convocation'),
          onPressed: d == null
              ? null
              : () => showResultDialog(
                  context,
                  s.downloadConvocation(),
                  titleKey: 'dialog.convocation',
                ),
          icon: const Icon(Icons.picture_as_pdf_rounded),
          label: Text(l10n.t('action.downloadConvocation')),
        ),
      ],
      children: <Widget>[
        InfoCard(
          title: l10n.t('card.defense'),
          icon: Icons.event_rounded,
          child: d == null
              ? EmptyHint(
                  key: const Key('defense-not-scheduled'),
                  text: l10n.t('empty.noDefense'),
                  icon: Icons.event_busy_rounded,
                )
              : DefenseDetails(slot: d),
        ),
      ],
    );
  }
}
