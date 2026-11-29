import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khop/features/auth/login_screen.dart';
import 'package:khop/features/parent/home_screen.dart';
import 'package:khop/widgets/next_due_card.dart';

import 'support/fixtures.dart';
import 'support/harness.dart';

void main() {
  group('Login (P2)', () {
    screenTest('shows both roles and the language switch', (tester) async {
      await pumpScreen(tester, const LoginScreen());
      expect(find.text('Parent / guardian'), findsOneWidget);
      expect(find.text('Health post / FCHV'), findsOneWidget);
      expect(find.text('नेपाली'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('Send OTP'), findsOneWidget);
    });

    screenTest('rejects an invalid phone number without calling the API', (tester) async {
      final api = await pumpScreen(tester, const LoginScreen());
      await tester.enterText(find.byType(TextFormField), '12345');
      await tester.tap(find.text('Send OTP'));
      await tester.pump();
      expect(find.text('Enter a 10-digit mobile number starting with 97 or 98'), findsOneWidget);
      expect(api.posts, isEmpty);
    });

    screenTest('requests an OTP for a valid number', (tester) async {
      final api = await pumpScreen(tester, const LoginScreen(), routes: {
        '/auth/otp/request': (_) => {'sent': true, 'expiresIn': 300},
      });
      await tester.enterText(find.byType(TextFormField), '9800000001');
      await tester.tap(find.text('Send OTP'));
      await tester.pump();
      expect(api.posts.first.$1, '/auth/otp/request');
      expect((api.posts.first.$2 as Map)['phone'], '9800000001');
    });

    screenTest('choosing Health post shows the "Register it" link', (tester) async {
      await pumpScreen(tester, const LoginScreen());
      expect(find.textContaining('Health post not on Khop yet?', findRichText: true), findsNothing);
      await tester.tap(find.text('Health post / FCHV'));
      await tester.pump();
      expect(find.textContaining('Health post not on Khop yet?', findRichText: true), findsOneWidget);
    });

    screenTest('renders in Nepali', (tester) async {
      await pumpScreen(tester, const LoginScreen(), lang: 'ne');
      expect(find.text('अभिभावक'), findsOneWidget);
      expect(find.text('कोड पठाउनुहोस्'), findsOneWidget);
    });
  });

  group('Home (P6)', () {
    Map<String, Object? Function(Map<String, dynamic>?)> routes() => {
      '/children': (_) => {'items': [aarav(), anu()]},
      '/notifications/unread-count': (_) => {'unread': 1},
    };

    screenTest('shows the greeting, child chips and the Next due card', (tester) async {
      await pumpScreen(tester, const HomeScreen(), routes: routes(), me: parentMe());
      expect(find.text('Sita Shrestha'), findsOneWidget);
      expect(find.textContaining('Aarav ·'), findsOneWidget);
      expect(find.textContaining('Anu ·'), findsOneWidget);
      expect(find.byType(NextDueCard), findsOneWidget);
      expect(find.text('10-week vaccines'), findsOneWidget);
      expect(find.text('In 4 days'), findsOneWidget);
      expect(find.text('OPV 2'), findsOneWidget);
    });

    screenTest('switching child shows that child (all done)', (tester) async {
      await pumpScreen(tester, const HomeScreen(), routes: routes(), me: parentMe());
      await tester.tap(find.textContaining('Anu ·'));
      await tester.pump();
      expect(find.text('All vaccines done!'), findsOneWidget);
      expect(find.byType(NextDueCard), findsNothing);
    });

    screenTest('shows the empty state when there are no children', (tester) async {
      await pumpScreen(tester, const HomeScreen(), routes: {
        '/children': (_) => {'items': []},
        '/notifications/unread-count': (_) => {'unread': 0},
      }, me: parentMe());
      expect(find.text('No children yet'), findsOneWidget);
      expect(find.text('Add a child'), findsOneWidget);
    });

    screenTest('shows an error with Retry when the API fails', (tester) async {
      await pumpScreen(tester, const HomeScreen(), routes: {}, me: parentMe());
      expect(find.text('Retry'), findsOneWidget);
    });
  });
}
