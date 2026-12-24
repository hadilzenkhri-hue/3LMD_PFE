import 'dart:io';

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_pfe/core/l10n/app_localizations.dart';
import 'package:smart_pfe/core/l10n/strings_ar.dart';
import 'package:smart_pfe/core/l10n/strings_en.dart';
import 'package:smart_pfe/models/enums.dart';

Set<String> placeholders(String s) =>
    RegExp(r'\{(\w+)\}')
        .allMatches(s)
        .map((RegExpMatch m) => m.group(1)!)
        .toSet();

void main() {
  test('English and Arabic have the same keys and placeholders', () {
    expect(
      stringsAr.keys.toSet().difference(stringsEn.keys.toSet()),
      isEmpty,
      reason: 'only in Arabic',
    );
    expect(
      stringsEn.keys.toSet().difference(stringsAr.keys.toSet()),
      isEmpty,
      reason: 'only in English',
    );
    for (final String key in stringsEn.keys) {
      expect(
        placeholders(stringsAr[key]!),
        placeholders(stringsEn[key]!),
        reason: key,
      );
    }
  });

  test('Arabic number isolation and plural labels stay ordered', () {
    const AppLocalizations ar = AppLocalizations(Locale('ar'));
    const AppLocalizations en = AppLocalizations(Locale('en'));

    final String ratio = ar.format('field.capacityRange', <String, String>{
      'min': '2',
      'max': '4',
    });
    expect(ratio, contains('\u20662\u2069'));
    expect(ratio, contains('\u20664\u2069'));
    expect(ar.countLabel('groups', 1), contains('فوج واحد'));
    expect(ar.countLabel('groups', 2), contains('فوجان'));
    expect(ar.countLabel('seats', 1), contains('مقعد واحد'));
    expect(ar.countLabel('seats', 3), contains('3'));
    expect(en.countLabel('groups', 1), '1 group');
    expect(en.countLabel('seats', 3), '3 seats left');
  });

  test('every enum label exists', () {
    final List<String> keys = <String>[
      for (final RequestStatus v in RequestStatus.values) 'status.${v.name}',
      for (final TopicStatus v in TopicStatus.values) 'topicStatus.${v.name}',
      for (final RequestType v in RequestType.values) 'reqType.${v.name}',
      for (final AppPhase v in AppPhase.values) 'phase.${v.name}',
      for (final UserRole v in UserRole.values) ...<String>[
        'role.${v.name}',
        'login.demo.${v.name}',
      ],
      for (final AllocationMethod v in AllocationMethod.values)
        'alloc.method.${v.name}',
    ];
    expect(keys.where((String k) => !stringsEn.containsKey(k)), isEmpty);
  });

  test('every literal key used in lib/ exists', () {
    final RegExp literal = RegExp(
      r"""(?:\bt\(|format\(|LocalizedText\(|ActionResult\.(?:ok|fail)\(|_done\(|labelKey:\s*|'@)'?([a-zA-Z][\w.]*)'""",
    );
    final RegExp ternary = RegExp(
      r"""\?\s*'([a-z]+\.[\w.]+)'\s*:\s*'([a-z]+\.[\w.]+)'""",
    );
    final RegExp notify = RegExp(
      r"""_notify\(\s*UserRole\.\w+,[^;]*?'(\w+)'""",
    );
    final Set<String> missing = <String>{};

    for (final File f in Directory(
      'lib',
    ).listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      final String src = f.readAsStringSync();
      for (final RegExpMatch m in literal.allMatches(src)) {
        if (!stringsEn.containsKey(m.group(1))) {
          missing.add('${m.group(1)} (${f.path})');
        }
      }
      for (final RegExpMatch m in ternary.allMatches(src)) {
        for (final String k in <String>[m.group(1)!, m.group(2)!]) {
          if (!stringsEn.containsKey(k)) missing.add('$k (${f.path})');
        }
      }
      for (final RegExpMatch m in notify.allMatches(src)) {
        for (final String part in <String>['title', 'body']) {
          final String k = 'notif.${m.group(1)}.$part';
          if (!stringsEn.containsKey(k)) missing.add('$k (${f.path})');
        }
      }
    }
    expect(missing, isEmpty);
  });
}
