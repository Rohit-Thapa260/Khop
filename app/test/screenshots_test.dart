@Tags(['screenshots'])
library;

// Renders key screens to PNG (test/goldens/*.png) to compare with the Figma frames.
// Regenerate with:  flutter test --tags screenshots --update-goldens
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khop/features/auth/login_screen.dart';
import 'package:khop/features/hp/dashboard_screen.dart';
import 'package:khop/features/hp/child_profile_screen.dart';
import 'package:khop/features/parent/home_screen.dart';
import 'package:khop/features/parent/notifications_screen.dart';
import 'package:khop/features/parent/schedule_screen.dart';
import 'package:khop/features/parent/vaccine_card_screen.dart';

import 'support/fixtures.dart';
import 'support/harness.dart';

Future<void> shot(WidgetTester tester, String name) =>
    expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));

void main() {
  final parentRoutes = <String, Object? Function(Map<String, dynamic>?)>{
    '/children': (_) => {'items': [aarav(), anu()]},
    '/notifications/unread-count': (_) => {'unread': 1},
    '/notifications': (_) => {'items': notifications(), 'unread': 1},
  };

  for (final lang in ['en', 'ne']) {
    screenTest('login $lang', (t) async {
      await pumpScreen(t, const LoginScreen(), lang: lang);
      await shot(t, 'p2_login_$lang');
    });
    screenTest('home $lang', (t) async {
      await pumpScreen(t, const HomeScreen(), routes: parentRoutes, me: parentMe(), lang: lang);
      await shot(t, 'p6_home_$lang');
    });
    screenTest('dashboard $lang', (t) async {
      await pumpScreen(t, const DashboardScreen(), routes: {
        '/hp/dashboard': (_) => dashboard(),
        '/notifications/unread-count': (_) => {'unread': 0},
      }, me: staffMe(), lang: lang);
      await shot(t, 'h6_dashboard_$lang');
    });
  }

  screenTest('schedule', (t) async {
    await pumpScreen(t, const ScheduleScreen(), routes: parentRoutes, me: parentMe());
    await shot(t, 'p7_schedule_en');
  });
  screenTest('notifications', (t) async {
    await pumpScreen(t, const NotificationsScreen(), routes: parentRoutes, me: parentMe());
    await shot(t, 'p9_notifications_en');
  });
  screenTest('vaccine card', (t) async {
    await pumpScreen(t, const VaccineCardScreen(childId: 'c2'), routes: parentRoutes, me: parentMe());
    await shot(t, 'p16_card_en');
  });
  screenTest('child profile', (t) async {
    await pumpScreen(t, const ChildProfileScreen(childId: 'c3'), routes: {
      '/children/c3': (_) => {...prakriti(), 'guardianName': 'Rita Magar', 'guardianUsesApp': true},
    }, me: staffMe());
    await shot(t, 'h15_child_profile_en');
  });
}
