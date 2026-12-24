// ignore_for_file: curly_braces_in_flow_control_structures

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/localized_text.dart';
import '../../models/models.dart';
import '../../widgets/dashboard_widgets.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/domain_cards.dart';

/// Editable scientific profile and supervision capacity.
class TeacherProfilePage extends StatefulWidget {
  const TeacherProfilePage({super.key});

  @override
  State<TeacherProfilePage> createState() => _TeacherProfilePageState();
}

class _TeacherProfilePageState extends State<TeacherProfilePage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _rank;
  late final TextEditingController _keywords;
  late final TextEditingController _bio;
  late final TextEditingController _min;
  late final TextEditingController _max;
  late String _specialty;

  @override
  void initState() {
    super.initState();
    final Teacher t = context.read<AppState>().currentTeacher!;
    _rank = TextEditingController(text: t.rank);
    _keywords = TextEditingController(text: t.keywords.join(', '));
    _bio = TextEditingController(text: t.bio);
    _min = TextEditingController(text: '${t.minCapacity}');
    _max = TextEditingController(text: '${t.maxCapacity}');
    _specialty = t.specialty;
  }

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[
      _rank,
      _keywords,
      _bio,
      _min,
      _max,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save(AppState s) {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ActionResult r = s.updateTeacherProfile(
      rank: _rank.text,
      specialty: _specialty,
      keywords: _keywords.text.split(','),
      bio: _bio.text,
      minCapacity: int.parse(_min.text.trim()),
      maxCapacity: int.parse(_max.text.trim()),
    );
    showResult(context, r);
    if (r.success) _keywords.text = s.currentTeacher!.keywords.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final AppState s = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final Teacher t = s.currentTeacher!;

    String? intField(String? v) {
      final int? n = int.tryParse((v ?? '').trim());
      return n == null || n < 0 ? l10n.t('field.positiveNumber') : null;
    }

    return Form(
      key: _formKey,
      child: SectionPage(
        title: l10n.t('nav.profile'),
        subtitle: l10n.t('page.profile.subtitle'),
        children: <Widget>[
          InfoCard(
            title: l10n.t('card.scientificProfile'),
            icon: Icons.science_rounded,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                InfoLine(label: l10n.t('field.fullName'), value: t.name),
                InfoLine(label: l10n.t('field.email'), value: t.email),
                const FieldGap(),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: <Widget>[
                    SizedBox(
                      width: 240,
                      child: TextFormField(
                        key: const Key('profile-rank'),
                        controller: _rank,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: l10n.t('field.rank'),
                          hintText: 'MCA, MCB, MAA, Professor',
                        ),
                        validator: (String? v) => (v ?? '').trim().isEmpty
                            ? l10n.t('requiredField')
                            : null,
                      ),
                    ),
                    SizedBox(
                      width: 300,
                      child: DropdownButtonFormField<String>(
                        key: const Key('profile-specialty'),
                        initialValue: _specialty,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: l10n.t('field.specialty'),
                        ),
                        items: <DropdownMenuItem<String>>[
                          for (final String sp in s.specialties)
                            DropdownMenuItem<String>(
                              value: sp,
                              child: Text(sp),
                            ),
                        ],
                        onChanged: (String? v) =>
                            setState(() => _specialty = v ?? _specialty),
                      ),
                    ),
                  ],
                ),
                const FieldGap(),
                TextFormField(
                  key: const Key('profile-keywords'),
                  controller: _keywords,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l10n.t('field.keywords'),
                    helperText: l10n.t('field.keywordsHint'),
                  ),
                ),
                const FieldGap(),
                TextFormField(
                  key: const Key('profile-bio'),
                  controller: _bio,
                  minLines: 3,
                  maxLines: 6,
                  decoration: InputDecoration(
                    labelText: l10n.t('field.bio'),
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
          ),
          InfoCard(
            title: l10n.t('field.capacity'),
            icon: Icons.speed_rounded,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  l10n.format('field.currentLoad', <String, String>{
                    'load': l10n.countLabel('groups', t.currentLoad),
                  }),
                ),
                const SizedBox(height: 8),
                CapacityBar(teacher: t),
                const FieldGap(),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: <Widget>[
                    SizedBox(
                      width: 180,
                      child: TextFormField(
                        key: const Key('profile-min'),
                        controller: _min,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: l10n.t('field.minCapacity'),
                        ),
                        validator: intField,
                      ),
                    ),
                    SizedBox(
                      width: 180,
                      child: TextFormField(
                        key: const Key('profile-max'),
                        controller: _max,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _save(s),
                        decoration: InputDecoration(
                          labelText: l10n.t('field.maxCapacity'),
                        ),
                        validator: (String? v) {
                          final String? base = intField(v);
                          if (base != null) return base;
                          final int max = int.parse(v!.trim());
                          final int? min = int.tryParse(_min.text.trim());
                          if (min != null && min > max)
                            return l10n.t('profile.minAboveMax');
                          if (max < t.currentLoad) {
                            return l10n.format(
                              'profile.maxBelowLoad',
                              <String, String>{'load': '${t.currentLoad}'},
                            );
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton.icon(
              key: const Key('save-profile'),
              onPressed: () => _save(s),
              icon: const Icon(Icons.save_rounded),
              label: Text(l10n.t('action.save')),
            ),
          ),
          Text(
            l10n.t('card.publicPreview'),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          TeacherCard(teacher: t),
        ],
      ),
    );
  }
}
