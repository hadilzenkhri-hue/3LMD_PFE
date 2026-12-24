import 'package:material_ui/material_ui.dart';

import '../core/l10n/app_localizations.dart';

/// One choice of a [RankedPicker].
class RankedOption {
  const RankedOption({
    required this.id,
    required this.title,
    this.subtitle,
    this.enabled = true,
    this.trailing,
  });

  final String id;
  final String title;
  final String? subtitle;
  final bool enabled;
  final Widget? trailing;
}

/// Tap options to rank them 1, 2, 3… (tap again to remove). The first
/// ranked option is the main choice.
class RankedPicker extends StatelessWidget {
  const RankedPicker({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.max = 3,
  });

  final List<RankedOption> options;
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;
  final int max;

  void _toggle(String id) {
    final List<String> next = List<String>.of(selected);
    if (!next.remove(id)) {
      if (next.length >= max) return;
      next.add(id);
    }
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    final AppLocalizations l10n = context.l10n;

    if (options.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(l10n.t('empty.noOptions'), style: theme.textTheme.bodyMedium),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          l10n.format('picker.hint', <String, String>{'max': '$max'}),
          style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        for (final RankedOption o in options)
          Builder(builder: (BuildContext context) {
            final int rank = selected.indexOf(o.id);
            final bool isSelected = rank >= 0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                key: Key('pick-${o.id}'),
                enabled: o.enabled,
                selected: isSelected,
                onTap: () => _toggle(o.id),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: isSelected ? cs.primary : cs.outline),
                ),
                selectedTileColor: cs.primary.withValues(alpha: 0.08),
                leading: CircleAvatar(
                  radius: 14,
                  backgroundColor: isSelected ? cs.primary : cs.outline.withValues(alpha: 0.4),
                  foregroundColor: isSelected ? cs.onPrimary : cs.onSurfaceVariant,
                  child: isSelected
                      ? Text('${rank + 1}', style: const TextStyle(fontWeight: FontWeight.w800))
                      : const Icon(Icons.add_rounded, size: 16),
                ),
                title: Text(o.title),
                subtitle: o.subtitle == null ? null : Text(o.subtitle!),
                trailing: o.trailing,
              ),
            );
          }),
      ],
    );
  }
}
