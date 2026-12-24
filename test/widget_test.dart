import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:smart_pfe/core/app_state.dart';
import 'package:smart_pfe/main.dart';
import 'package:smart_pfe/models/enums.dart';
import 'package:smart_pfe/models/models.dart' show DemoAccount;
import 'package:smart_pfe/screens/login_screen.dart';
import 'package:smart_pfe/screens/shell/role_shell.dart';
import 'package:smart_pfe/screens/shell/shell_section.dart';

void main() {
  // No network in tests: fall back to the default font instead of fetching.
  GoogleFonts.config.allowRuntimeFetching = false;

  Widget buildApp(AppState state) => ChangeNotifierProvider<AppState>.value(
    value: state,
    child: const SmartPfeApp(),
  );

  void useSize(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final Finder f = find.byKey(Key(key));
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  TextDirection directionOf(WidgetTester tester, Finder f) =>
      Directionality.of(tester.element(f.first));

  testWidgets('language toggle flips text and direction', (
    WidgetTester tester,
  ) async {
    useSize(tester, const Size(1400, 1000));
    final AppState state = AppState();
    await tester.pumpWidget(buildApp(state));
    await tester.pumpAndSettle();

    expect(find.text('جامعة قاصدي مرباح - ورقلة'), findsOneWidget);
    expect(
      directionOf(tester, find.byKey(const Key('sign-in'))),
      TextDirection.rtl,
    );

    await tapKey(tester, 'toggle-language');

    expect(state.isArabic, isFalse);
    expect(find.text('Kasdi Merbah University - Ouargla'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget); // short label, no mid-word wrap
    expect(
      directionOf(tester, find.byKey(const Key('sign-in'))),
      TextDirection.ltr,
    );
  });

  for (final double width in <double>[390, 320]) {
    testWidgets(
      'login fits a ${width.toInt()}px phone without horizontal overflow',
      (WidgetTester tester) async {
        useSize(tester, Size(width, 844));
        final AppState state = AppState();
        await tester.pumpWidget(buildApp(state));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final Rect panel = tester.getRect(
          find.byKey(const Key('branding-panel')),
        );
        final Rect title = tester.getRect(
          find.byKey(const Key('branding-title')),
        );
        final Rect signIn = tester.getRect(find.byKey(const Key('sign-in')));
        expect(panel.left, greaterThanOrEqualTo(0));
        expect(panel.right, lessThanOrEqualTo(width));
        expect(title.left, greaterThanOrEqualTo(0));
        expect(title.right, lessThanOrEqualTo(width));
        expect(signIn.left, greaterThanOrEqualTo(0));
        expect(signIn.right, lessThanOrEqualTo(width));
      },
    );
  }

  testWidgets('theme toggle switches to dark mode', (
    WidgetTester tester,
  ) async {
    final AppState state = AppState(locale: const Locale('en'));
    await tester.pumpWidget(buildApp(state));
    await tester.pumpAndSettle();

    expect(
      Theme.of(tester.element(find.byKey(const Key('sign-in')))).brightness,
      Brightness.light,
    );
    await tapKey(tester, 'toggle-theme');
    expect(state.isDark, isTrue);
    expect(
      Theme.of(tester.element(find.byKey(const Key('sign-in')))).brightness,
      Brightness.dark,
    );
  });

  testWidgets('wrong credentials stay on the login screen', (
    WidgetTester tester,
  ) async {
    useSize(tester, const Size(1400, 1000));
    final AppState state = AppState(locale: const Locale('en'));
    await tester.pumpWidget(buildApp(state));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).first,
      'nobody@univ-ouargla.dz',
    );
    await tester.enterText(find.byType(TextFormField).last, 'wrong');
    await tapKey(tester, 'sign-in');

    expect(find.text('Incorrect email or password.'), findsOneWidget);
    expect(find.byType(RoleShell), findsNothing);
  });

  for (final UserRole role in UserRole.values) {
    testWidgets(
      'demo ${role.name} login opens its shell, every section renders, logout returns',
      (WidgetTester tester) async {
        useSize(tester, const Size(1400, 1000));
        final AppState state = AppState(locale: const Locale('en'));
        await tester.pumpWidget(buildApp(state));
        await tester.pumpAndSettle();

        await tapKey(tester, 'demo-${role.name}');

        expect(state.currentRole, role);
        expect(find.byType(RoleShell), findsOneWidget);
        expect(find.byKey(Key('role-badge-${role.name}')), findsOneWidget);
        expect(find.byType(NavigationRail), findsOneWidget);

        for (final ShellSection s in ShellSection.forRole(role)) {
          await tester.tap(find.byKey(Key('nav-${s.id}')));
          await tester.pumpAndSettle();
          expect(
            find.byKey(ValueKey<String>('section-${s.id}')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        }

        // Same sections in Arabic (RTL).
        await tapKey(tester, 'toggle-language');
        expect(
          directionOf(tester, find.byType(NavigationRail)),
          TextDirection.rtl,
        );
        await tapKey(tester, 'toggle-language');

        await tapKey(tester, 'logout');
        expect(state.isLoggedIn, isFalse);
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.byType(RoleShell), findsNothing);
      },
    );
  }

  testWidgets('narrow screens use a drawer', (WidgetTester tester) async {
    useSize(tester, const Size(420, 900));
    final AppState state = AppState(locale: const Locale('en'));
    await tester.pumpWidget(buildApp(state));
    await tester.pumpAndSettle();

    await tapKey(tester, 'demo-student');
    expect(find.byType(NavigationRail), findsNothing);

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('drawer-explore')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('section-explore')),
      findsOneWidget,
    );
    expect(find.byType(Drawer), findsNothing); // closed after selection
  });

  for (final UserRole role in <UserRole>[UserRole.student, UserRole.teacher]) {
    testWidgets(
      'every ${role.name} section renders on a phone in Arabic (RTL)',
      (WidgetTester tester) async {
        useSize(tester, const Size(390, 844));
        final AppState state = AppState();
        await tester.pumpWidget(buildApp(state));
        await tester.pumpAndSettle();
        await tapKey(tester, 'demo-${role.name}');

        for (final ShellSection s in ShellSection.forRole(role)) {
          await tester.tap(find.byType(DrawerButton));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(Key('drawer-${s.id}')));
          await tester.pumpAndSettle();
          expect(
            find.byKey(ValueKey<String>('section-${s.id}')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull, reason: s.id);
        }
        expect(directionOf(tester, find.byType(RoleShell)), TextDirection.rtl);
      },
    );
  }

  testWidgets('notification panel shows unread items and marks them read', (
    WidgetTester tester,
  ) async {
    useSize(tester, const Size(1400, 1000));
    final AppState state = AppState(locale: const Locale('en'));
    await tester.pumpWidget(buildApp(state));
    await tester.pumpAndSettle();
    await tapKey(tester, 'demo-admin');

    expect(state.unreadCount, 2);
    await tester.tap(find.byKey(const Key('notifications')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('notification-panel')), findsOneWidget);
    expect(find.text('Topics awaiting approval'), findsOneWidget);

    await tester.tap(find.text('Mark all as read'));
    await tester.pumpAndSettle();
    expect(state.unreadCount, 0);
  });

  testWidgets('admin can run an allocation from the shell', (
    WidgetTester tester,
  ) async {
    useSize(tester, const Size(1400, 1000));
    final AppState state = AppState(locale: const Locale('en'));
    await tester.pumpWidget(buildApp(state));
    await tester.pumpAndSettle();
    await tapKey(tester, 'demo-admin');

    await tester.tap(find.byKey(const Key('nav-allocation')));
    await tester.pumpAndSettle();
    await tapKey(tester, 'run-hybrid');

    expect(state.lastAllocation?.method, AllocationMethod.hybrid);
    expect(find.text('Satisfaction rate'), findsOneWidget);

    await tapKey(tester, 'approve-allocation');
    expect(state.lastAllocation!.isApproved, isTrue);
    expect(state.allocationCandidates, isEmpty);
  });

  testWidgets('admin account and comparison pages are available', (
    WidgetTester tester,
  ) async {
    useSize(tester, const Size(1400, 1200));
    final AppState state = AppState(locale: const Locale('en'));
    await tester.pumpWidget(buildApp(state));
    await tester.pumpAndSettle();
    await tapKey(tester, 'demo-admin');

    await tapKey(tester, 'nav-accounts');
    expect(
      find.byKey(const ValueKey<String>('section-accounts')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('add-account')), findsOneWidget);
    await tapKey(tester, 'add-account');
    await tester.enterText(
      find.byKey(const Key('account-email')),
      'second.member@univ-ouargla.dz',
    );
    await tester.enterText(
      find.byKey(const Key('account-password')),
      'memberpass123',
    );
    await tapKey(tester, 'save-account');
    expect(
      state.accounts.any(
        (DemoAccount account) =>
            account.email == 'second.member@univ-ouargla.dz',
      ),
      isTrue,
    );

    await tapKey(tester, 'nav-defense');
    expect(find.byKey(const Key('add-defense')), findsOneWidget);
    await tapKey(tester, 'add-defense');
    expect(find.byKey(const Key('save-defense')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('defense-room')), 'QA Room');
    await tapKey(tester, 'save-defense');
    expect(state.groupById('G6')?.defenseInfo, isNotNull);

    await tapKey(tester, 'nav-reports');
    expect(
      find.byKey(const ValueKey<String>('section-reports')),
      findsOneWidget,
    );
    final OutlinedButton exportBefore = tester.widget<OutlinedButton>(
      find.byKey(const Key('export-comparison')),
    );
    expect(exportBefore.onPressed, isNull);
    await tapKey(tester, 'run-comparison');
    expect(state.allocationBenchmarks.length, 3);
    await tester.drag(find.byType(ListView).last, const Offset(0, -1200));
    await tester.pumpAndSettle();
    final OutlinedButton exportAfter = tester.widget<OutlinedButton>(
      find.byKey(const Key('export-comparison')),
    );
    expect(exportAfter.onPressed, isNotNull);
  });

  testWidgets('shell routes are guarded when logged out', (
    WidgetTester tester,
  ) async {
    final AppState state = AppState(locale: const Locale('en'));
    await tester.pumpWidget(buildApp(state));
    await tester.pumpAndSettle();

    tester.state<NavigatorState>(find.byType(Navigator)).pushNamed('/admin');
    await tester.pumpAndSettle();
    expect(find.byType(RoleShell), findsNothing);
    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
