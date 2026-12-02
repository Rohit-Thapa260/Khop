
// Renders key screens to PNG (tool/goldens/*.png) to compare with the Figma frames.
// Regenerate with:  flutter test tool/screenshots_test.dart --update-goldens
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khop/features/auth/landing_screen.dart';
import 'package:khop/features/auth/login_screen.dart';
import 'package:khop/features/hp/dashboard_screen.dart';
import 'package:khop/features/hp/child_profile_screen.dart';
import 'package:khop/features/parent/home_screen.dart';
import 'package:khop/features/parent/notifications_screen.dart';
import 'package:khop/features/parent/schedule_screen.dart';
import 'package:khop/features/parent/vaccine_card_screen.dart';
import 'package:khop/features/stretch/chat_screens.dart';
import 'package:khop/features/stretch/reports_screen.dart';
import 'package:khop/features/stretch/sessions_screen.dart';
import 'package:khop/core/utils/format.dart';

import '../test/support/fixtures.dart';
import '../test/support/harness.dart';

Future<void> shot(WidgetTester tester, String name) =>
    expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));

void main() {
  final parentRoutes = <String, Object? Function(Map<String, dynamic>?)>{
    '/children': (_) => {'items': [aarav(), anu()]},
    '/notifications/unread-count': (_) => {'unread': 1},
    '/notifications': (_) => {'items': notifications(), 'unread': 1},
  };

  for (final lang in ['en', 'ne']) {
    screenTest('landing $lang', (t) async {
      await pumpScreen(t, const LandingScreen(), lang: lang);
      await shot(t, 'v2_landing_$lang');
    });
    screenTest('login $lang', (t) async {
      await pumpScreen(t, const LoginScreen(portal: 'parent'), lang: lang);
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

  screenTest('sessions', (t) async {
    final d = today();
    await pumpScreen(t, const SessionsScreen(), routes: {
      '/hp/sessions': (_) => {
        'items': [
          {'id': 's1', 'date': isoDate(d.add(const Duration(days: 2))), 'startTime': '10:00', 'endTime': '14:00', 'place': 'Ward 5 Health Post', 'expectedChildren': 14},
          {'id': 's2', 'date': isoDate(d.add(const Duration(days: 4))), 'startTime': '11:00', 'endTime': '13:00', 'place': 'Outreach clinic, Tole 3', 'expectedChildren': 6},
        ],
      },
    }, me: staffMe());
    await shot(t, 'h12_sessions_en');
  });
  screenTest('reports', (t) async {
    await pumpScreen(t, const ReportsScreen(), routes: {
      '/hp/reports': (_) => {
        'year': 2083, 'month': 8, 'healthPost': {'name': 'Ward 5 Health Post', 'ward': 5},
        'dosesGiven': 46, 'overdue': 5, 'completed': 12, 'childrenRegistered': 7, 'dropoutPercent': 4.2,
        'byVaccine': [
          {'nameEn': 'BCG', 'nameNe': 'बीसीजी', 'count': 4}, {'nameEn': 'OPV', 'nameNe': 'ओपीभी', 'count': 11},
          {'nameEn': 'Pentavalent', 'nameNe': 'पेन्टा', 'count': 11}, {'nameEn': 'MR', 'nameNe': 'एमआर', 'count': 5},
        ],
      },
    }, me: staffMe());
    await shot(t, 'h13_reports_en');
  });
  screenTest('chat', (t) async {
    final now = DateTime.now().toUtc();
    await pumpScreen(t, const ChatScreen(healthPostId: 'hp1'), routes: {
      '/messages': (_) => {
        'healthPost': {'id': 'hp1', 'name': 'Ward 5 Health Post', 'phone': '014000005'},
        'parent': {'id': 'u1', 'name': 'Sita Shrestha', 'phone': '9800000001'},
        'items': [
          {'id': 'm1', 'body': "Namaste! There's a vaccination session this Friday, 10 AM – 2 PM. Please bring Aarav's vaccine card.", 'createdAt': now.subtract(const Duration(hours: 2)).toIso8601String(), 'mine': false},
          {'id': 'm2', 'body': 'Thank you. Can we come at 1 PM?', 'createdAt': now.subtract(const Duration(hours: 1)).toIso8601String(), 'mine': true},
        ],
      },
    }, me: parentMe());
    await shot(t, 'p15_chat_en');
  });
}
