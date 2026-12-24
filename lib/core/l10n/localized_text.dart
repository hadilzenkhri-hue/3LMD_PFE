import 'app_localizations.dart';

/// A translation key plus arguments, resolved lazily so stored messages
/// (notifications, action feedback) follow the current UI language.
///
/// Argument values starting with `@` are themselves translation keys,
/// e.g. `{'status': '@status.pending'}`.
class LocalizedText {
  const LocalizedText(this.key, [this.args = const <String, String>{}]);

  final String key;
  final Map<String, String> args;

  String resolve(AppLocalizations l10n) => l10n.format(key, args);
}

/// Feedback returned by every [AppState] action.
class ActionResult {
  const ActionResult._(this.success, this.message);

  factory ActionResult.ok(String key, [Map<String, String> args = const <String, String>{}]) =>
      ActionResult._(true, LocalizedText(key, args));

  factory ActionResult.fail(String key, [Map<String, String> args = const <String, String>{}]) =>
      ActionResult._(false, LocalizedText(key, args));

  final bool success;
  final LocalizedText message;

  @override
  String toString() => '${success ? 'OK' : 'FAIL'}: ${message.key} ${message.args}';
}
