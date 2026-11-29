import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/admin/admin_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/otp_screen.dart';
import '../features/auth/splash_screen.dart';
import '../features/hp_setup/join_screen.dart';
import '../features/hp_setup/register_post_screen.dart';
import '../features/hp_setup/registered_screen.dart';
import '../features/hp_setup/review_screen.dart';
import '../features/hp_setup/staff_requests_screen.dart';
import '../features/hp_setup/waiting_screen.dart';
import '../features/routes_parent.dart';
import '../features/routes_staff.dart';
import '../models/models.dart';
import 'providers.dart';

/// Where a signed-in user belongs, from their role and membership status.
String homeFor(Me me) {
  if (me.role == 'admin') return '/admin';
  if (me.role == 'staff') {
    final m = me.membership;
    if (m == null || m.status == 'rejected') return '/hp/join';
    if (m.isInCharge) {
      if (m.healthPost.status == 'pending') return '/hp/review';
      if (m.healthPost.status == 'rejected') return '/hp/review';
    }
    if (m.status == 'pending') return '/hp/waiting';
    return m.isActive ? '/hp' : '/hp/join';
  }
  if (me.pendingChildMatches > 0) return '/found';
  if (me.childrenCount == 0) return '/add-child';
  return '/home';
}

const _publicRoutes = {'/splash', '/login', '/otp'};
const _staffSetupRoutes = {'/hp/join', '/hp/waiting', '/hp/register', '/hp/review', '/hp/registered'};

final rootNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final session = ref.read(sessionProvider);
      final loc = state.matchedLocation;
      if (session is SessionUnknown) return loc == '/splash' ? null : '/splash';
      if (session is SessionLoggedOut) return _publicRoutes.contains(loc) && loc != '/splash' ? null : '/login';
      final me = (session as SessionLoggedIn).me;
      final home = homeFor(me);
      if (_publicRoutes.contains(loc)) return home;
      // Staff without an active membership can only see their setup/status screens.
      if (me.role == 'staff' &&
          loc.startsWith('/hp') &&
          !_staffSetupRoutes.contains(loc) &&
          me.activeMembership == null) {
        return home;
      }
      if (loc == '/admin' && me.role != 'admin') return home;
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(
        path: '/login',
        builder: (_, s) => LoginScreen(initialRole: s.uri.queryParameters['role'] ?? 'parent'),
      ),
      GoRoute(
        path: '/otp',
        builder: (_, s) {
          final extra = s.extra as Map<String, String>? ?? const {};
          return OtpScreen(phone: extra['phone'] ?? '', role: extra['role'] ?? 'parent');
        },
      ),
      GoRoute(path: '/admin', builder: (_, _) => const AdminScreen()),
      // Health post setup (R1–R3, H4, H5, H11)
      GoRoute(path: '/hp/join', builder: (_, _) => const JoinScreen()),
      GoRoute(path: '/hp/waiting', builder: (_, _) => const WaitingScreen()),
      GoRoute(path: '/hp/register', builder: (_, _) => const RegisterPostScreen()),
      GoRoute(path: '/hp/review', builder: (_, _) => const ReviewScreen()),
      GoRoute(path: '/hp/registered', builder: (_, _) => const RegisteredScreen()),
      GoRoute(path: '/hp/staff', builder: (_, _) => const StaffRequestsScreen()),
      ...parentRoutes(),
      ...staffRoutes(),
    ],
  );
});
