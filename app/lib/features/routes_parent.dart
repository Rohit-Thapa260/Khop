import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n_ext.dart';
import '../widgets/k_icon.dart';
import '../widgets/nav.dart';
import 'parent/add_child_screen.dart';
import 'parent/child_found_screen.dart';
import 'parent/health_posts_screen.dart';
import 'parent/home_screen.dart';
import 'parent/notifications_screen.dart';
import 'parent/reminders_screen.dart';
import 'parent/profile_screen.dart';
import 'parent/schedule_screen.dart';
import 'parent/vaccine_card_screen.dart';
import 'stretch/chat_screens.dart';

/// Parent routes: four tabs (Home, Schedule, Children, Profile) plus pushed screens.
List<RouteBase> parentRoutes() => [
  StatefulShellRoute.indexedStack(
    builder: (context, state, shell) => _ParentShell(shell: shell),
    branches: [
      StatefulShellBranch(
        routes: [GoRoute(path: '/home', builder: (_, _) => const HomeScreen())],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: '/schedule',
            builder: (_, s) => ScheduleScreen(pickGiven: s.uri.queryParameters['pickGiven'] == '1'),
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [GoRoute(path: '/children', builder: (_, _) => const MyChildrenScreen())],
      ),
      StatefulShellBranch(
        routes: [GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen())],
      ),
    ],
  ),
  // Shared by parents and staff.
  GoRoute(path: '/notifications', builder: (_, _) => const NotificationsScreen()),
  GoRoute(path: '/reminders', builder: (_, _) => const RemindersScreen()),
  GoRoute(path: '/health-posts', builder: (_, _) => const HealthPostsScreen()),
  GoRoute(
    path: '/card/:childId',
    builder: (_, s) => VaccineCardScreen(childId: s.pathParameters['childId']!),
  ),
  GoRoute(path: '/messages', builder: (_, _) => const MessagesScreen(staff: false)),
  GoRoute(
    path: '/chat/:postId',
    builder: (_, s) => ChatScreen(healthPostId: s.pathParameters['postId']),
  ),
  GoRoute(path: '/found', builder: (_, _) => const ChildFoundScreen()),
  GoRoute(path: '/add-child', builder: (_, _) => const AddChildScreen()),
  // Opened from notifications: one child's schedule outside the tabs.
  GoRoute(
    path: '/schedule/:childId',
    builder: (_, s) => ScheduleScreen(childId: s.pathParameters['childId'], standalone: true),
  ),
];

class _ParentShell extends StatelessWidget {
  const _ParentShell({required this.shell});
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
          NavItem(KIcons.home, l.navHome),
          NavItem(KIcons.calendar, l.navSchedule),
          NavItem(KIcons.users, l.navChildren),
          NavItem(KIcons.user, l.navProfile),
        ],
      ),
    );
  }
}
