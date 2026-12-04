// v3 UI checks: status badges carry an icon and a word, and the main screens survive the phone's large text
// settings (1.3x and 1.5x) in English and Nepali without overflow errors.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khop/features/hp/dashboard_screen.dart';
import 'package:khop/features/parent/home_screen.dart';
import 'package:khop/features/parent/schedule_screen.dart';
import 'package:khop/widgets/buttons.dart';
import 'package:khop/widgets/cards.dart';
import 'package:khop/widgets/k_icon.dart';
import 'package:khop/widgets/pills.dart';

import 'support/fixtures.dart';
import 'support/harness.dart';

void main() {
  final parentRoutes = <String, Object? Function(Map<String, dynamic>?)>{
    '/children': (_) => {'items': [aarav(), anu()]},
    '/notifications/unread-count': (_) => {'unread': 3},
  };
  final staffRoutes = <String, Object? Function(Map<String, dynamic>?)>{
    '/hp/dashboard': (_) => dashboard(),
    '/notifications/unread-count': (_) => {'unread': 0},
  };

  group('Status badges', () {
    for (final (tone, icon) in [
      (PillTone.done, KIcons.check),
      (PillTone.due, KIcons.calendar),
      (PillTone.overdue, KIcons.alert),
      (PillTone.pending, KIcons.clock),
    ]) {
      screenTest('$tone pill shows its icon and its word', (tester) async {
        await pumpScreen(tester, Scaffold(body: Center(child: StatusPill(label: 'Word', tone: tone))));
        expect(find.text('Word'), findsOneWidget);
        expect(find.byWidgetPredicate((w) => w is KIcon && w.icon == icon), findsOneWidget);
      });
    }
  });

  group('Home', () {
    screenTest('Add a child chip has a text label and the bell shows the unread count', (tester) async {
      await pumpScreen(tester, const HomeScreen(), routes: parentRoutes, me: parentMe());
      expect(find.text('Add a child'), findsOneWidget);
      final bell = tester.widget<KIconButton>(find.byWidgetPredicate((w) => w is KIconButton && w.icon == KIcons.bell));
      expect(bell.count, 3);
      expect(find.text('3'), findsOneWidget);
    });
  });

  group('Dashboard', () {
    screenTest('stat tiles are light with an icon each', (tester) async {
      await pumpScreen(tester, const DashboardScreen(), routes: staffRoutes, me: staffMe());
      expect(find.byType(StatTile), findsNWidgets(3));
      for (final icon in [KIcons.alert, KIcons.calendar, KIcons.check]) {
        expect(
          find.descendant(of: find.byType(StatTile), matching: find.byWidgetPredicate((w) => w is KIcon && w.icon == icon)),
          findsOneWidget,
        );
      }
    });
  });

  group('Large text (phone font size setting)', () {
    for (final scale in [1.3, 1.5]) {
      for (final lang in ['en', 'ne']) {
        Future<void> atScale(WidgetTester tester, Widget screen, Map<String, Object? Function(Map<String, dynamic>?)> routes,
            Map<String, dynamic> me) async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await pumpScreen(tester, screen, routes: routes, me: me, lang: lang);
          // Overflow ("RenderFlex overflowed") is reported as a test exception.
          expect(tester.takeException(), isNull);
        }

        screenTest('Home at ${scale}x ($lang)', (t) => atScale(t, const HomeScreen(), parentRoutes, parentMe()));
        screenTest('Schedule at ${scale}x ($lang)', (t) => atScale(t, const ScheduleScreen(), parentRoutes, parentMe()));
        screenTest('Dashboard at ${scale}x ($lang)', (t) => atScale(t, const DashboardScreen(), staffRoutes, staffMe()));
      }
    }
  });
}
