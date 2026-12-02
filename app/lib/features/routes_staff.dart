import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n_ext.dart';
import '../core/router.dart' show route;
import '../widgets/k_icon.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/nav.dart';
import 'hp/child_profile_screen.dart';
import 'hp/children_screen.dart';
import 'hp/dashboard_screen.dart';
import 'hp/record_screen.dart';
import 'hp/register_child_screen.dart';
import 'hp/verify_screen.dart';
import 'parent/profile_screen.dart';
import 'stretch/chat_screens.dart';
import 'stretch/reports_screen.dart';
import 'stretch/sessions_screen.dart';

/// Health post staff routes: Today, Children, Sessions, Reports tabs plus pushed screens.
List<RouteBase> staffRoutes() => [
  StatefulShellRoute.indexedStack(
    builder: (context, state, shell) => _StaffShell(shell: shell),
    branches: [
      StatefulShellBranch(
        routes: [GoRoute(path: '/hp', builder: (_, _) => const DashboardScreen())],
      ),
      StatefulShellBranch(
        routes: [GoRoute(path: '/hp/children', builder: (_, _) => const HpChildrenScreen())],
      ),
      StatefulShellBranch(
        routes: [GoRoute(path: '/hp/sessions', builder: (_, _) => const SessionsScreen())],
      ),
      StatefulShellBranch(
        routes: [GoRoute(path: '/hp/reports', builder: (_, _) => const ReportsScreen())],
      ),
    ],
  ),
  route('/hp/child/:id', (s) => ChildProfileScreen(childId: s.pathParameters['id']!)),
  route('/hp/verify/:id', (s) => VerifyScreen(childId: s.pathParameters['id']!)),
  route('/hp/record', (s) => RecordScreen(childId: s.uri.queryParameters['child'])),
  route('/hp/register-child', (_) => const RegisterChildScreen()),
  route('/hp/profile', (_) => const ProfileScreen()),
  route('/hp/messages', (_) => const MessagesScreen(staff: true)),
  route('/hp/chat/:parentId', (s) => ChatScreen(parentUserId: s.pathParameters['parentId'])),
  route('/hp/chat-child/:childId', (s) => ChatScreen(childId: s.pathParameters['childId'])),
];

class _StaffShell extends StatelessWidget {
  const _StaffShell({required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    // Back on another tab returns to the first tab; back on the first tab asks "Exit Khop?".
    return ExitGuard(
      onBackInstead: () {
        if (shell.currentIndex == 0) return false;
        shell.goBranch(0);
        return true;
      },
      child: Scaffold(
        body: shell,
        bottomNavigationBar: KBottomNav(
          index: shell.currentIndex,
          onTap: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
          items: [
            NavItem(KIcons.home, l.navToday),
            NavItem(KIcons.users, l.navChildren),
            NavItem(KIcons.calendar, l.navSessions),
            NavItem(KIcons.chart, l.navReports),
          ],
        ),
      ),
    );
  }
}
