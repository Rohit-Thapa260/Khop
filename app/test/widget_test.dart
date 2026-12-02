import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khop/core/api/api_client.dart';
import 'package:khop/core/providers.dart';
import 'package:khop/core/router.dart';
import 'package:khop/features/admin/admin_screen.dart';
import 'package:khop/features/auth/landing_screen.dart';
import 'package:khop/features/auth/login_screen.dart';
import 'package:khop/features/auth/password_screens.dart';
import 'package:khop/features/auth/register_parent_screen.dart';
import 'package:khop/features/hp_setup/pending_screen.dart';
import 'package:khop/features/hp_setup/register_hp_screen.dart';
import 'package:khop/features/hp_setup/staff_screen.dart';
import 'package:khop/features/parent/add_child_screen.dart';
import 'package:khop/features/parent/home_screen.dart';
import 'package:khop/features/parent/notifications_screen.dart';
import 'package:khop/features/parent/vaccine_card_screen.dart';
import 'package:khop/models/models.dart';
import 'package:khop/widgets/buttons.dart';
import 'package:khop/widgets/k_icon.dart';
import 'package:khop/widgets/next_due_card.dart';

import 'support/fixtures.dart';
import 'support/harness.dart';

/// The round back button in the screen header (KHeader).
final backButton = find.byWidgetPredicate((w) => w is KIconButton && w.icon == KIcons.chevronLeft);

void main() {
  group('Landing page', () {
    screenTest('shows parent and health post options, the admin link and the language switch', (tester) async {
      await pumpScreen(tester, const LandingScreen());
      expect(find.text('Parent or guardian'), findsOneWidget);
      expect(find.text('Health post'), findsOneWidget);
      // Log in twice (parent, health post), Register, Register a health post.
      expect(find.text('Log in'), findsNWidgets(2));
      expect(find.text('Register'), findsOneWidget);
      expect(find.text('Register your health post'), findsOneWidget);
      expect(find.text('Admin login'), findsOneWidget);
      expect(find.text('नेपाली'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      // No back button: it is a top-level screen.
      expect(backButton, findsNothing);
    });

    screenTest('renders in Nepali', (tester) async {
      await pumpScreen(tester, const LandingScreen(), lang: 'ne');
      expect(find.text('अभिभावक वा संरक्षक'), findsOneWidget);
      expect(find.text('लगइन'), findsNWidgets(2));
    });
  });

  group('Login (phone + password, no OTP)', () {
    screenTest('has a password field with a show/hide toggle and a Forgot password link', (tester) async {
      await pumpScreen(tester, const LoginScreen(portal: 'parent'));
      expect(find.text('Parent login'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Forgot password?'), findsOneWidget);
      expect(find.text('Send OTP'), findsNothing);
      final field = tester.widget<EditableText>(find.byType(EditableText).last);
      expect(field.obscureText, isTrue);
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      expect(tester.widget<EditableText>(find.byType(EditableText).last).obscureText, isFalse);
    });

    screenTest('validates the Nepali mobile number without calling the API', (tester) async {
      final api = await pumpScreen(tester, const LoginScreen(portal: 'parent'));
      await tester.enterText(find.byType(TextFormField).first, '9612345678');
      await tester.enterText(find.byType(TextFormField).last, 'secret-pass');
      await tester.tap(find.byKey(const Key('login-submit')));
      await tester.pump();
      expect(find.text('Enter a mobile number: 98 or 97 followed by 8 digits'), findsOneWidget);
      expect(api.posts, isEmpty);
    });

    screenTest('logs in with phone, password and the page\'s portal', (tester) async {
      final api = await pumpScreen(tester, const LoginScreen(portal: 'health_post'), routes: {
        '/auth/login': (_) => throw ApiException('nope', status: 401, code: 'invalid_credentials', details: {'triesLeft': 4}),
      });
      await tester.enterText(find.byType(TextFormField).first, '9800000004');
      await tester.enterText(find.byType(TextFormField).last, 'wrong-pass');
      await tester.tap(find.byKey(const Key('login-submit')));
      await tester.pump();
      final body = api.posts.single.$2 as Map;
      expect(api.posts.single.$1, '/auth/login');
      expect(body['portal'], 'health_post');
      expect(body['password'], 'wrong-pass');
      expect(find.textContaining('4 tries left'), findsOneWidget);
    });

    screenTest('a parent on the health post page sees the right message and a button to Parent login', (tester) async {
      await pumpScreen(tester, const LoginScreen(portal: 'health_post'), routes: {
        '/auth/login': (_) => throw ApiException('x', status: 403, code: 'wrong_portal', details: {'portal': 'parent'}),
      });
      await tester.enterText(find.byType(TextFormField).first, '9800000001');
      await tester.enterText(find.byType(TextFormField).last, 'khop1234');
      await tester.tap(find.byKey(const Key('login-submit')));
      await tester.pump();
      expect(find.text('This is a parent account. Use Parent login.'), findsOneWidget);
      expect(find.text('Go to Parent login'), findsOneWidget);
    });

    screenTest('a locked account says so clearly', (tester) async {
      await pumpScreen(tester, const LoginScreen(portal: 'parent'), routes: {
        '/auth/login': (_) => throw ApiException('x', status: 423, code: 'account_locked', details: {'minutes': 15}),
      });
      await tester.enterText(find.byType(TextFormField).first, '9800000001');
      await tester.enterText(find.byType(TextFormField).last, 'whatever1');
      await tester.tap(find.byKey(const Key('login-submit')));
      await tester.pump();
      expect(find.textContaining('locked for 15 minutes'), findsOneWidget);
    });
  });

  group('Parent registration', () {
    Map<String, Object? Function(Map<String, dynamic>?)> routes() => {
      '/auth/otp/send': (_) => {'sent': true, 'resendAfter': 60},
      '/auth/otp/verify': (_) => {'verificationToken': 'verify-token', 'matchedChildren': <Object>[]},
      '/health-posts': (_) => {
        'items': [{...hp(), 'status': 'approved'}],
        'districts': ['Kathmandu'],
      },
    };

    screenTest('shows "Step X of 6" and keeps entered data when going back a step', (tester) async {
      final api = await pumpScreen(tester, const RegisterParentScreen(), routes: routes());
      expect(find.text('STEP 1 OF 6'), findsOneWidget);

      // Step 1: phone, then the 6-digit code.
      await tester.enterText(find.byType(TextFormField), '9800000009');
      await tester.tap(find.text('Send OTP'));
      await tester.pump();
      expect(api.posts.last.$1, '/auth/otp/send');
      expect((api.posts.last.$2 as Map)['purpose'], 'register');
      await tester.enterText(find.byType(TextField), '123456');
      await tester.pump();
      await tester.pump();
      expect(find.text('STEP 2 OF 6'), findsOneWidget);

      // Step 2: name and password.
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Maya Gurung');
      await tester.enterText(fields.at(1), 'secret-pass');
      await tester.enterText(fields.at(2), 'secret-pass');
      await tester.tap(find.byKey(const Key('reg-next-2')));
      await tester.pump();
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 400));
      }
      expect(find.text('STEP 3 OF 6'), findsOneWidget);

      // Back to step 2: everything is still there.
      await tester.tap(backButton);
      await tester.pump();
      expect(find.text('STEP 2 OF 6'), findsOneWidget);
      expect(find.text('Maya Gurung'), findsOneWidget);
      final pw = tester.widget<EditableText>(find.byType(EditableText).at(1));
      expect(pw.controller.text, 'secret-pass');
      expect(pw.obscureText, isTrue, reason: 'password stays hidden');

      // Back to step 1: the phone stays verified.
      await tester.tap(backButton);
      await tester.pump();
      expect(find.text('STEP 1 OF 6'), findsOneWidget);
      expect(find.textContaining('9800000009'), findsOneWidget);
      expect(find.textContaining('is verified'), findsOneWidget);
    });

    screenTest('passwords must match and be 8+ characters', (tester) async {
      await pumpScreen(tester, const RegisterParentScreen(), routes: routes());
      await tester.enterText(find.byType(TextFormField), '9800000009');
      await tester.tap(find.text('Send OTP'));
      await tester.pump();
      await tester.enterText(find.byType(TextField), '123456');
      await tester.pump();
      await tester.pump();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Maya Gurung');
      await tester.enterText(fields.at(1), 'short');
      await tester.enterText(fields.at(2), 'other');
      await tester.tap(find.byKey(const Key('reg-next-2')));
      await tester.pump();
      expect(find.text('Use at least 8 characters'), findsOneWidget);
      expect(find.text('The passwords do not match'), findsOneWidget);
      expect(find.text('STEP 2 OF 6'), findsOneWidget);
    });
  });

  group('Navigation', () {
    final pushed = <String, (Widget, Map<String, dynamic>?)>{
      'parent login': (const LoginScreen(portal: 'parent'), null),
      'health post login': (const LoginScreen(portal: 'health_post'), null),
      'admin login': (const AdminLoginScreen(), null),
      'forgot password': (const ForgotPasswordScreen(), null),
      'parent registration': (const RegisterParentScreen(), null),
      'health post registration': (const RegisterHealthPostScreen(), null),
      'change password': (const ChangePasswordScreen(), parentMe()),
      'add child': (const AddChildScreen(), parentMe()),
      'staff': (const StaffScreen(), staffMe(role: 'in_charge')),
      'add worker': (const AddWorkerScreen(), staffMe(role: 'in_charge')),
      'resubmit': (const ResubmitScreen(), staffMe(role: 'in_charge', postStatus: 'rejected')),
      'admin post detail': (const AdminPostScreen(id: 'hp1'), adminMe()),
      'notifications': (const NotificationsScreen(), parentMe()),
      'vaccine card': (const VaccineCardScreen(childId: 'c2'), parentMe()),
    };
    final routes = <String, Object? Function(Map<String, dynamic>?)>{
      '/children': (_) => {'items': [aarav(), anu()]},
      '/notifications': (_) => {'items': notifications(), 'unread': 1},
      '/notifications/unread-count': (_) => {'unread': 1},
      '/health-posts/hp1/staff': (_) => {'items': <Object>[]},
      '/admin/health-posts/hp1': (_) => {...hp(), 'status': 'pending', 'createdAt': DateTime.now().toIso8601String(), 'inCharge': {'id': 'u7', 'name': 'Gita Thapa', 'phone': '9800000007'}},
    };
    for (final MapEntry(key: name, value: (screen, me)) in pushed.entries) {
      screenTest('$name has a back button', (tester) async {
        await pumpScreen(tester, screen, routes: routes, me: me);
        expect(backButton, findsOneWidget);
      });
    }

    screenTest('the forced first-login password screen has no back button', (tester) async {
      await pumpScreen(tester, const ChangePasswordScreen(forced: true), me: staffMe(mustChange: true));
      expect(backButton, findsNothing);
      expect(find.text('Temporary password'), findsOneWidget);
      expect(find.text('Log out'), findsOneWidget);
    });

    screenTest('pending in-charge: status screen with Check status and Logout only', (tester) async {
      await pumpScreen(tester, const PendingScreen(), me: staffMe(role: 'in_charge', postStatus: 'pending'));
      expect(find.byKey(const Key('check-status')), findsOneWidget);
      expect(find.text('Log out'), findsOneWidget);
      expect(backButton, findsNothing);
    });

    screenTest('rejected in-charge sees the reason and Edit and send again', (tester) async {
      await pumpScreen(tester, const PendingScreen(), me: staffMe(role: 'in_charge', postStatus: 'rejected'));
      expect(find.text('Reason: Ward number does not match'), findsOneWidget);
      expect(find.text('Edit and send again'), findsOneWidget);
    });
  });

  group('Router redirects by role', () {
    Me me(Map<String, dynamic> j) => Me.fromJson(j);
    String? go(Map<String, dynamic>? j, String loc) =>
        redirectFor(j == null ? const SessionLoggedOut() : SessionLoggedIn(me(j)), loc);

    test('logged out users go to the landing page', () {
      expect(go(null, '/home'), '/welcome');
      expect(go(null, '/hp'), '/welcome');
      expect(go(null, '/login/parent'), isNull);
      expect(go(null, '/admin/login'), isNull);
    });

    test('each role lands on its home and cannot deep-link into another role', () {
      expect(go(parentMe(), '/welcome'), '/home');
      expect(go(parentMe(), '/hp'), '/home');
      expect(go(parentMe(), '/admin'), '/home');
      expect(go(staffMe(), '/login/health-post'), '/hp');
      expect(go(staffMe(), '/home'), '/hp');
      expect(go(staffMe(), '/admin/posts/x'), '/hp');
      expect(go(staffMe(), '/hp/staff'), '/hp', reason: 'workers have no Staff section');
      expect(go(staffMe(role: 'in_charge'), '/hp/staff'), isNull);
      expect(go(adminMe(), '/home'), '/admin');
      expect(go(adminMe(), '/hp'), '/admin');
      expect(go(adminMe(), '/admin/posts/x'), isNull);
    });

    test('pending or rejected in-charge only sees the status screen', () {
      final pending = staffMe(role: 'in_charge', postStatus: 'pending');
      expect(go(pending, '/hp'), '/hp/pending');
      expect(go(pending, '/hp/pending'), isNull);
      expect(go(pending, '/hp/resubmit'), '/hp/pending');
      final rejected = staffMe(role: 'in_charge', postStatus: 'rejected');
      expect(go(rejected, '/hp/resubmit'), isNull);
      // Approved: the pending screen sends them to the dashboard.
      expect(go(staffMe(role: 'in_charge'), '/hp/pending'), '/hp');
    });

    test('a worker with a temporary password must set a new one first', () {
      final m = staffMe(mustChange: true);
      expect(go(m, '/hp'), '/set-password');
      expect(go(m, '/set-password'), isNull);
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
