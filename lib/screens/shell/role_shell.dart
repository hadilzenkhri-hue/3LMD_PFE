import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/routes.dart';
import '../../models/models.dart';
import '../../widgets/dashboard_widgets.dart';
import 'shell_scope.dart';
import 'shell_section.dart';

/// Common dashboard frame for all roles: top bar, responsive navigation
/// (rail on wide screens, drawer on narrow ones) and the active section.
class RoleShell extends StatefulWidget {
  const RoleShell({super.key, required this.role});

  final UserRole role;

  static const double wideBreakpoint = 1000;
  static const double extendedBreakpoint = 1280;

  @override
  State<RoleShell> createState() => _RoleShellState();
}

class _RoleShellState extends State<RoleShell> {
  int _index = 0;
  int _serial = 0;
  Object? _arguments;

  void _select(int i) => setState(() {
        _index = i;
        _arguments = null;
        _serial++;
      });

  void _goTo(String sectionId, {Object? arguments}) {
    final int i = ShellSection.forRole(widget.role).indexWhere((ShellSection s) => s.id == sectionId);
    if (i < 0) return;
    setState(() {
      _index = i;
      _arguments = arguments;
      _serial++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<ShellSection> sections = ShellSection.forRole(widget.role);
    final int index = _index.clamp(0, sections.length - 1);
    final double width = MediaQuery.sizeOf(context).width;
    final bool wide = width >= RoleShell.wideBreakpoint;
    final ShellSection current = sections[index];

    final Widget content = ShellScope(
      goTo: _goTo,
      arguments: _arguments,
      serial: _serial,
      child: KeyedSubtree(
        key: ValueKey<String>('section-${current.id}'),
        // A fresh page state on every navigation, so prefills apply.
        child: KeyedSubtree(key: ValueKey<int>(_serial), child: Builder(builder: current.builder)),
      ),
    );

    return Scaffold(
      appBar: _TopBar(role: widget.role, compact: width < 700),
      drawer: wide
          ? null
          : _NavDrawer(sections: sections, selected: index, onSelect: _select, role: widget.role),
      body: wide
          ? Row(
              children: <Widget>[
                _SideRail(
                  sections: sections,
                  selected: index,
                  onSelect: _select,
                  extended: width >= RoleShell.extendedBreakpoint,
                ),
                const VerticalDivider(width: 1),
                Expanded(child: content),
              ],
            )
          : content,
    );
  }
}

// -----------------------------------------------------------------------------
// Top bar
// -----------------------------------------------------------------------------

class _TopBar extends StatelessWidget implements PreferredSizeWidget {
  const _TopBar({required this.role, required this.compact});

  final UserRole role;
  final bool compact;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AppState state = context.watch<AppState>();
    final ThemeData theme = Theme.of(context);

    return AppBar(
      titleSpacing: 12,
      title: Row(
        children: <Widget>[
          Icon(Icons.school_rounded, color: theme.colorScheme.secondary),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              compact ? l10n.appShortTitle : l10n.university,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (!compact) ...<Widget>[
            const SizedBox(width: 12),
            RoleBadge(role: role),
          ],
        ],
      ),
      actions: <Widget>[
        const _NotificationsButton(),
        if (compact)
          IconButton(
            key: const Key('toggle-language'),
            tooltip: l10n.switchLanguageTooltip,
            onPressed: state.toggleLocale,
            icon: const Icon(Icons.translate_rounded),
          )
        else
          TextButton.icon(
            key: const Key('toggle-language'),
            onPressed: state.toggleLocale,
            icon: const Icon(Icons.translate_rounded),
            label: Text(l10n.switchLanguage),
          ),
        IconButton(
          key: const Key('toggle-theme'),
          tooltip: state.isDark ? l10n.lightMode : l10n.darkMode,
          onPressed: state.toggleTheme,
          icon: Icon(state.isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
        ),
        IconButton(
          key: const Key('logout'),
          tooltip: l10n.t('shell.logout'),
          onPressed: () {
            final AppState s = context.read<AppState>();
            final AppLocalizations l = context.l10n;
            final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
            final String message = s.logout().message.resolve(l);
            AppRoutes.goLogin(context);
            messenger.showSnackBar(SnackBar(content: Text(message)));
          },
          icon: const Icon(Icons.logout_rounded),
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}

class RoleBadge extends StatelessWidget {
  const RoleBadge({super.key, required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final IconData icon = switch (role) {
      UserRole.student => Icons.person_rounded,
      UserRole.teacher => Icons.co_present_rounded,
      UserRole.admin => Icons.admin_panel_settings_rounded,
    };
    return Container(
      key: Key('role-badge-${role.name}'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: cs.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 16, color: cs.primary),
          const SizedBox(width: 6),
          Text(
            context.l10n.t('role.${role.name}'),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: cs.primary,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _NotificationsButton extends StatelessWidget {
  const _NotificationsButton();

  @override
  Widget build(BuildContext context) {
    final int unread = context.select<AppState, int>((AppState s) => s.unreadCount);
    return MenuAnchor(
      alignmentOffset: const Offset(0, 4),
      menuChildren: const <Widget>[_NotificationPanel()],
      builder: (BuildContext context, MenuController controller, Widget? child) {
        return IconButton(
          key: const Key('notifications'),
          tooltip: context.l10n.t('shell.notifications'),
          onPressed: () => controller.isOpen ? controller.close() : controller.open(),
          icon: Badge(
            isLabelVisible: unread > 0,
            label: Text('$unread'),
            child: const Icon(Icons.notifications_rounded),
          ),
        );
      },
    );
  }
}

class _NotificationPanel extends StatelessWidget {
  const _NotificationPanel();

  @override
  Widget build(BuildContext context) {
    final AppState state = context.watch<AppState>();
    final AppLocalizations l10n = context.l10n;
    final ThemeData theme = Theme.of(context);
    final List<NotificationItem> items = state.visibleNotifications;

    return SizedBox(
      key: const Key('notification-panel'),
      width: 360,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 8, 4),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.t('shell.notifications'),
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  TextButton(
                    onPressed: state.unreadCount == 0 ? null : state.markAllNotificationsRead,
                    child: Text(l10n.t('shell.markAllRead')),
                  ),
                ],
              ),
            ),
            const Divider(),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l10n.t('shell.noNotifications')),
              )
            else
              for (final NotificationItem n in items.take(8))
                ListTile(
                  dense: true,
                  onTap: () => state.markNotificationRead(n.id),
                  leading: Icon(
                    n.isRead ? Icons.notifications_none_rounded : Icons.circle,
                    size: n.isRead ? 20 : 10,
                    color: n.isRead ? theme.colorScheme.onSurfaceVariant : theme.colorScheme.secondary,
                  ),
                  title: Text(
                    n.title.resolve(l10n),
                    style: TextStyle(fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w700),
                  ),
                  subtitle: Text('${n.message.resolve(l10n)}\n${formatDateTime(context, n.timestamp)}'),
                  isThreeLine: true,
                ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Navigation
// -----------------------------------------------------------------------------

class _SideRail extends StatelessWidget {
  const _SideRail({
    required this.sections,
    required this.selected,
    required this.onSelect,
    required this.extended,
  });

  final List<ShellSection> sections;
  final int selected;
  final ValueChanged<int> onSelect;
  final bool extended;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return LayoutBuilder(builder: (BuildContext context, BoxConstraints c) {
      return SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: c.maxHeight),
          child: IntrinsicHeight(
            child: NavigationRail(
              extended: extended,
              minExtendedWidth: 240,
              labelType: extended ? NavigationRailLabelType.none : NavigationRailLabelType.all,
              selectedIndex: selected,
              onDestinationSelected: onSelect,
              destinations: <NavigationRailDestination>[
                for (final ShellSection s in sections)
                  NavigationRailDestination(
                    icon: Icon(s.icon, key: Key('nav-${s.id}')),
                    selectedIcon: Icon(s.selectedIcon, key: Key('nav-${s.id}')),
                    label: Text(l10n.t(s.labelKey)),
                  ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class _NavDrawer extends StatelessWidget {
  const _NavDrawer({
    required this.sections,
    required this.selected,
    required this.onSelect,
    required this.role,
  });

  final List<ShellSection> sections;
  final int selected;
  final ValueChanged<int> onSelect;
  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final ThemeData theme = Theme.of(context);
    final String name = context.select<AppState, String?>((AppState s) => s.currentDisplayName) ??
        l10n.t('shell.administration');

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(l10n.university, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.secondary)),
                  const SizedBox(height: 8),
                  Text(name, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  RoleBadge(role: role),
                ],
              ),
            ),
            const Divider(),
            const SizedBox(height: 8),
            for (int i = 0; i < sections.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                child: ListTile(
                  key: Key('drawer-${sections[i].id}'),
                  selected: i == selected,
                  selectedTileColor: theme.colorScheme.primary.withValues(alpha: 0.10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  leading: Icon(i == selected ? sections[i].selectedIcon : sections[i].icon),
                  title: Text(l10n.t(sections[i].labelKey)),
                  onTap: () {
                    onSelect(i);
                    Scaffold.of(context).closeDrawer();
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
