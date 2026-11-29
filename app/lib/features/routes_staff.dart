import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n_ext.dart';
import '../widgets/k_icon.dart';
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
  GoRoute(
    path: '/hp/child/:id',
    builder: (_, s) => ChildProfileScreen(childId: s.pathParameters['id']!),
  ),
  GoRoute(
    path: '/hp/verify/:id',
    builder: (_, s) => VerifyScreen(childId: s.pathParameters['id']!),
  ),
  GoRoute(
    path: '/hp/record',
    builder: (_, s) => RecordScreen(childId: s.uri.queryParameters['child']),
  ),
  GoRoute(path: '/hp/register-child', builder: (_, _) => const RegisterChildScreen()),
  GoRoute(path: '/hp/profile', builder: (_, _) => const ProfileScreen()),
  GoRoute(path: '/hp/messages', builder: (_, _) => const MessagesScreen(staff: true)),
  GoRoute(
    path: '/hp/chat/:parentId',
    builder: (_, s) => ChatScreen(parentUserId: s.pathParameters['parentId']),
  ),
  GoRoute(
    path: '/hp/chat-child/:childId',
    builder: (_, s) => ChatScreen(childId: s.pathParameters['childId']),
  ),
];

class _StaffShell extends StatelessWidget {
  const _StaffShell({required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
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
    );
  }
}
