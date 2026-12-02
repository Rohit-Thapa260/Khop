import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/admin/admin_screen.dart';
import '../features/auth/landing_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/password_screens.dart';
import '../features/auth/register_parent_screen.dart';
import '../features/auth/splash_screen.dart';
import '../features/hp_setup/pending_screen.dart';
import '../features/hp_setup/register_hp_screen.dart';
import '../features/hp_setup/staff_screen.dart';
import '../features/parent/add_child_screen.dart';
import '../features/parent/profile_screen.dart';
import '../features/routes_parent.dart';
import '../features/routes_staff.dart';
import '../models/models.dart';
import 'providers.dart';

/// The home screen for a signed-in user, from their role and the health post status read from /me.
String homeFor(Me me) {
  if (me.mustChangePassword) return '/set-password';
  if (me.isAdmin) return '/admin';
  if (me.isStaff) return me.activeMembership != null ? '/hp' : '/hp/pending';
  if (me.pendingChildMatches > 0) return '/found';
  return '/home';
}

/// Screens anyone can open while logged out.
const publicRoutes = {
  '/splash',
  '/welcome',
  '/login/parent',
  '/login/health-post',
  '/admin/login',
  '/register/parent',
  '/register/health-post',
  '/forgot-password',
};

/// Whether [me] may open [loc]. A user can never open another role's screens, even by deep link.
bool canOpen(Me me, String loc) {
  if (loc == '/change-password' || loc == '/notifications') return true;
  if (me.isAdmin) return loc.startsWith('/admin');
  if (me.isStaff) {
    if (!loc.startsWith('/hp')) return false;
    final active = me.activeMembership != null;
    // A pending / rejected / suspended / deactivated account sees only the status screen (and resubmit).
    if (!active) {
      return loc == '/hp/pending' ||
          (loc == '/hp/resubmit' && me.isInCharge && me.membership?.healthPost.status == 'rejected');
    }
    if (loc == '/hp/pending' || loc == '/hp/resubmit') return false;
    if (loc.startsWith('/hp/staff')) return me.isInCharge;
    return true;
  }
  // Parent
  return !loc.startsWith('/hp') && !loc.startsWith('/admin');
}

/// Pure redirect logic (also used by tests).
String? redirectFor(SessionState session, String loc) {
  if (session is SessionUnknown) return loc == '/splash' ? null : '/splash';
  if (session is SessionLoggedOut) {
    return publicRoutes.contains(loc) && loc != '/splash' ? null : '/welcome';
  }
  final me = (session as SessionLoggedIn).me;
  final home = homeFor(me);
  // A worker with a temporary password must set their own before anything else.
  if (me.mustChangePassword) return loc == '/set-password' ? null : '/set-password';
  if (publicRoutes.contains(loc) || loc == '/set-password') return home;
  return canOpen(me, loc) ? null : home;
}

final rootNavigatorKey = GlobalKey<NavigatorState>();

/// Consistent page transition for every route (slide in from the right, like Android's default).
Page<void> _page(GoRouterState s, Widget child) => CustomTransitionPage<void>(
  key: s.pageKey,
  child: child,
  transitionDuration: const Duration(milliseconds: 240),
  reverseTransitionDuration: const Duration(milliseconds: 200),
  transitionsBuilder: (context, animation, secondary, child) => SlideTransition(
    position: Tween(
      begin: const Offset(1, 0),
      end: Offset.zero,
    ).chain(CurveTween(curve: Curves.easeOutCubic)).animate(animation),
    child: child,
  ),
);

GoRoute route(String path, Widget Function(GoRouterState s) build) =>
    GoRoute(path: path, pageBuilder: (_, s) => _page(s, build(s)));

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) => redirectFor(ref.read(sessionProvider), state.matchedLocation),
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/welcome', builder: (_, _) => const LandingScreen()),
      route('/login/parent', (_) => const LoginScreen(portal: 'parent')),
      route('/login/health-post', (_) => const LoginScreen(portal: 'health_post')),
      route('/admin/login', (_) => const AdminLoginScreen()),
      route('/register/parent', (_) => const RegisterParentScreen()),
      route('/register/health-post', (_) => const RegisterHealthPostScreen()),
      route('/forgot-password', (s) => ForgotPasswordScreen(portal: s.uri.queryParameters['portal'] ?? 'parent')),
      GoRoute(path: '/set-password', builder: (_, _) => const ChangePasswordScreen(forced: true)),
      route('/change-password', (_) => const ChangePasswordScreen()),
      // Admin
      GoRoute(path: '/admin', builder: (_, _) => const AdminScreen()),
      route('/admin/posts/:id', (s) => AdminPostScreen(id: s.pathParameters['id']!)),
      route('/admin/profile', (_) => const ProfileScreen()),
      // Health post account status and staff (in-charge)
      GoRoute(path: '/hp/pending', builder: (_, _) => const PendingScreen()),
      route('/hp/resubmit', (_) => const ResubmitScreen()),
      route('/hp/staff', (_) => const StaffScreen()),
      route('/hp/staff/add', (_) => const AddWorkerScreen()),
      // Parent child management
      route('/child/:id/edit', (s) => EditChildScreen(childId: s.pathParameters['id']!)),
      route('/child/:id/past-doses', (s) => PastDosesScreen(childId: s.pathParameters['id']!)),
      ...parentRoutes(),
      ...staffRoutes(),
    ],
  );
});
