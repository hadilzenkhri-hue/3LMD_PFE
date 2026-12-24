import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/l10n/app_localizations.dart';
import '../core/l10n/localized_text.dart';
import '../core/routes.dart';
import '../data/mock_data.dart';
import '../models/enums.dart';
import '../widgets/dashboard_widgets.dart';
import '../widgets/status_badge.dart';

/// Login route: credential sign-in plus one-click demo accounts.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  UserRole _role = UserRole.student;
  bool _obscure = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _handle(
      context.read<AppState>().login(
        _emailController.text,
        _passwordController.text,
        _role,
      ),
    );
  }

  void _demo(UserRole role) {
    final AppState state = context.read<AppState>();
    _handle(switch (role) {
      UserRole.student => state.loginAsDemoStudent(),
      UserRole.teacher => state.loginAsDemoTeacher(),
      UserRole.admin => state.loginAsDemoAdmin(),
    });
  }

  void _handle(ActionResult result) {
    final UserRole? role = context.read<AppState>().currentRole;
    if (result.success && role != null) {
      final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
      final String message = result.message.resolve(context.l10n);
      AppRoutes.goHome(context, role);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    } else {
      showResult(context, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AppState state = context.watch<AppState>();
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.school_rounded, color: theme.colorScheme.secondary),
            if (MediaQuery.sizeOf(context).width >= 600) ...<Widget>[
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  l10n.appShortTitle,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
            ],
          ],
        ),
        actions: <Widget>[
          if (MediaQuery.sizeOf(context).width < 520)
            IconButton(
              key: const Key('toggle-language'),
              tooltip: l10n.switchLanguageTooltip,
              onPressed: state.toggleLocale,
              icon: const Icon(Icons.translate_rounded),
            )
          else
            Tooltip(
              message: l10n.switchLanguageTooltip,
              child: TextButton.icon(
                key: const Key('toggle-language'),
                onPressed: state.toggleLocale,
                icon: const Icon(Icons.translate_rounded),
                label: Text(l10n.switchLanguage),
              ),
            ),
          IconButton(
            key: const Key('toggle-theme'),
            tooltip: state.isDark ? l10n.lightMode : l10n.darkMode,
            onPressed: state.toggleTheme,
            icon: Icon(
              state.isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool wide = constraints.maxWidth >= 900;
          final double horizontalPadding = constraints.maxWidth < 600 ? 16 : 24;
          final double contentWidth =
              (constraints.maxWidth - horizontalPadding * 2)
                  .clamp(0.0, 1100.0)
                  .toDouble();
          final Widget form = _LoginCard(
            formKey: _formKey,
            emailController: _emailController,
            passwordController: _passwordController,
            role: _role,
            obscure: _obscure,
            onRoleChanged: (UserRole r) => setState(() => _role = r),
            onToggleObscure: () => setState(() => _obscure = !_obscure),
            onSubmit: _submit,
            onDemo: _demo,
          );

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: 24,
            ),
            child: Center(
              child: SizedBox(
                width: contentWidth,
                child: wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Expanded(child: _BrandingPanel()),
                          const SizedBox(width: 32),
                          SizedBox(width: 440, child: form),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          const _BrandingPanel(compact: true),
                          const SizedBox(height: 24),
                          form,
                        ],
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BrandingPanel extends StatelessWidget {
  const _BrandingPanel({this.compact = false});

  final bool compact;

  /// Academic year starting in September, e.g. "2026/2027".
  String _academicYear(DateTime now) {
    final int start = now.month >= 9 ? now.year : now.year - 1;
    return '$start/${start + 1}';
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final ThemeData theme = Theme.of(context);
    final DateTime now = DateTime.now();
    final String today = DateFormat.yMMMMEEEEd(l10n.locale.toLanguageTag())
        .format(now);
    final bool dark = theme.brightness == Brightness.dark;
    final Color heroStart = dark
        ? const Color(0xFF1B3554)
        : const Color(0xFF1D426B);
    final Color heroEnd = dark
        ? const Color(0xFF101D30)
        : const Color(0xFF102B49);

    return Container(
      key: const Key('branding-panel'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: <Color>[heroStart, heroEnd],
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: heroStart.withValues(alpha: 0.18),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: EdgeInsets.all(compact ? 22 : 30),
          child: Stack(
            children: <Widget>[
              PositionedDirectional(
                top: -88,
                end: -78,
                child: Container(
                  width: 230,
                  height: 230,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.045),
                  ),
                ),
              ),
              PositionedDirectional(
                bottom: -132,
                start: -96,
                child: Container(
                  width: 270,
                  height: 270,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.07),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: compact
                    ? CrossAxisAlignment.center
                    : CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Text(
                      l10n.university,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: const Color(0xFFF1D58C),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    l10n.appTitle,
                    key: const Key('branding-title'),
                    textAlign: compact ? TextAlign.center : TextAlign.start,
                    style:
                        (compact
                                ? theme.textTheme.headlineSmall
                                : theme.textTheme.displaySmall)
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              height: 1.22,
                            ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.tagline,
                    textAlign: compact ? TextAlign.center : TextAlign.start,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.78),
                      height: 1.55,
                    ),
                  ),
                  if (!compact) ...<Widget>[
                    const SizedBox(height: 30),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.statusPreview,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: <Widget>[
                                StatusBadge(status: ProjectStatus.accepted),
                                StatusBadge(status: ProjectStatus.pending),
                                StatusBadge(status: ProjectStatus.rejected),
                                StatusBadge(status: ProjectStatus.draft),
                              ],
                            ),
                            const SizedBox(height: 20),
                            const Divider(),
                            const SizedBox(height: 16),
                            _InfoRow(
                              icon: Icons.event_rounded,
                              label: l10n.today,
                              value: today,
                            ),
                            const SizedBox(height: 8),
                            _InfoRow(
                              icon: Icons.calendar_month_rounded,
                              label: l10n.academicYear,
                              value: _academicYear(now),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      children: <Widget>[
        Icon(icon, size: 18, color: theme.colorScheme.secondary),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        Flexible(
          child: Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _LoginCard extends StatelessWidget {
  const _LoginCard({
    required this.formKey,
    required this.emailController,
    required this.passwordController,
    required this.role,
    required this.obscure,
    required this.onRoleChanged,
    required this.onToggleObscure,
    required this.onSubmit,
    required this.onDemo,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final UserRole role;
  final bool obscure;
  final ValueChanged<UserRole> onRoleChanged;
  final VoidCallback onToggleObscure;
  final VoidCallback onSubmit;
  final ValueChanged<UserRole> onDemo;

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final ThemeData theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                l10n.loginTitle,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.loginSubtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              Text(l10n.role, style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              SegmentedButton<UserRole>(
                showSelectedIcon: false,
                segments: <ButtonSegment<UserRole>>[
                  ButtonSegment<UserRole>(
                    value: UserRole.student,
                    label: Text(l10n.student),
                    icon: const Icon(Icons.person_rounded),
                  ),
                  ButtonSegment<UserRole>(
                    value: UserRole.teacher,
                    label: Text(l10n.supervisor),
                    icon: const Icon(Icons.co_present_rounded),
                  ),
                  ButtonSegment<UserRole>(
                    value: UserRole.admin,
                    label: Text(l10n.admin),
                    icon: const Icon(Icons.admin_panel_settings_rounded),
                  ),
                ],
                selected: <UserRole>{role},
                onSelectionChanged: (Set<UserRole> s) => onRoleChanged(s.first),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                textDirection: TextDirection.ltr,
                autofillHints: const <String>[AutofillHints.email],
                decoration: InputDecoration(
                  labelText: l10n.email,
                  hintText: l10n.emailHint,
                  prefixIcon: const Icon(Icons.alternate_email_rounded),
                ),
                validator: (String? v) {
                  final String value = v?.trim() ?? '';
                  if (value.isEmpty) return l10n.requiredField;
                  if (!_emailPattern.hasMatch(value)) return l10n.invalidEmail;
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: passwordController,
                obscureText: obscure,
                autofillHints: const <String>[AutofillHints.password],
                onFieldSubmitted: (_) => onSubmit(),
                decoration: InputDecoration(
                  labelText: l10n.password,
                  prefixIcon: const Icon(Icons.lock_rounded),
                  suffixIcon: IconButton(
                    tooltip: obscure ? l10n.showPassword : l10n.hidePassword,
                    onPressed: onToggleObscure,
                    icon: Icon(
                      obscure
                          ? Icons.visibility_rounded
                          : Icons.visibility_off_rounded,
                    ),
                  ),
                ),
                validator: (String? v) =>
                    (v == null || v.isEmpty) ? l10n.requiredField : null,
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: () =>
                      showResult(context, ActionResult.ok('login.forgotHint')),
                  child: Text(l10n.forgotPassword),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                key: const Key('sign-in'),
                onPressed: onSubmit,
                child: Text(l10n.signIn),
              ),
              const SizedBox(height: 24),
              Row(
                children: <Widget>[
                  const Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      l10n.t('login.demoTitle'),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: <Widget>[
                  for (final (UserRole r, IconData icon)
                      in const <(UserRole, IconData)>[
                        (UserRole.student, Icons.person_rounded),
                        (UserRole.teacher, Icons.co_present_rounded),
                        (UserRole.admin, Icons.admin_panel_settings_rounded),
                      ])
                    OutlinedButton.icon(
                      key: Key('demo-${r.name}'),
                      onPressed: () => onDemo(r),
                      icon: Icon(icon, size: 18),
                      label: Text(l10n.t('login.demo.${r.name}')),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                l10n.format('login.demoHint', <String, String>{
                  'password': MockSeed.demoPassword,
                }),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
