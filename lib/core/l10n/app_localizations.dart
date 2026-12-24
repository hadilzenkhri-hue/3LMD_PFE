import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:material_ui/material_ui.dart';

import 'strings_ar.dart';
import 'strings_en.dart';

/// Lightweight, code-only localization (no ARB / code generation).
///
/// Usage: `context.l10n.appTitle`, `context.l10n.t('nav.overview')` or
/// `context.l10n.format('auth.welcome', {'name': 'Amina'})`.
class AppLocalizations {
  const AppLocalizations(this.locale);

  final Locale locale;

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    final AppLocalizations? result = Localizations.of<AppLocalizations>(
      context,
      AppLocalizations,
    );
    assert(result != null, 'AppLocalizations not found in context.');
    return result!;
  }

  bool get isArabic => locale.languageCode == 'ar';

  /// All translation tables, by language code.
  static const Map<String, Map<String, String>> strings =
      <String, Map<String, String>>{'en': stringsEn, 'ar': stringsAr};

  /// Looks up [key]; falls back to English, then to the key itself.
  String t(String key) =>
      strings[locale.languageCode]?[key] ?? stringsEn[key] ?? key;

  /// Like [t], replacing `{name}` placeholders with [args]. Argument values
  /// starting with `@` are translation keys themselves.
  String format(
    String key, [
    Map<String, String> args = const <String, String>{},
  ]) {
    String s = t(key);
    args.forEach((String k, String v) {
      final bool numeric = RegExp(r'^\s*[-+]?\d+(?:[.,:/-]\d+)*%?\s*$')
          .hasMatch(v);
      final String value = v.startsWith('@')
          ? t(v.substring(1))
          : (isArabic && numeric ? '\u2066$v\u2069' : v);
      s = s.replaceAll('{$k}', value);
    });
    return s;
  }

  /// Arabic-aware count labels. Values are isolated left-to-right so digits
  /// remain in their natural order inside RTL paragraphs.
  String countLabel(String unit, int count) {
    final String category;
    if (count == 0) {
      category = 'zero';
    } else if (count == 1) {
      category = 'one';
    } else if (count == 2) {
      category = 'two';
    } else if (isArabic && count >= 3 && count <= 10) {
      category = 'few';
    } else if (isArabic && count >= 11 && count <= 99) {
      category = 'many';
    } else {
      category = 'other';
    }
    return format('count.$unit.$category', <String, String>{'count': '$count'});
  }

  String get appTitle => t('appTitle');
  String get appShortTitle => t('appShortTitle');
  String get university => t('university');
  String get tagline => t('tagline');
  String get loginTitle => t('loginTitle');
  String get loginSubtitle => t('loginSubtitle');
  String get email => t('email');
  String get emailHint => t('emailHint');
  String get password => t('password');
  String get role => t('role');
  String get student => t('student');
  String get supervisor => t('supervisor');
  String get admin => t('admin');
  String get signIn => t('signIn');
  String get forgotPassword => t('forgotPassword');
  String get requiredField => t('requiredField');
  String get invalidEmail => t('invalidEmail');
  String get switchLanguage => t('switchLanguage');
  String get switchLanguageTooltip => t('switchLanguageTooltip');
  String get lightMode => t('lightMode');
  String get darkMode => t('darkMode');
  String get statusPreview => t('statusPreview');
  String get statusAccepted => t('statusAccepted');
  String get statusPending => t('statusPending');
  String get statusRejected => t('statusRejected');
  String get statusDraft => t('statusDraft');
  String get today => t('today');
  String get academicYear => t('academicYear');
  String get showPassword => t('showPassword');
  String get hidePassword => t('hidePassword');
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      AppLocalizations.strings.containsKey(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture<AppLocalizations>(AppLocalizations(locale));

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
