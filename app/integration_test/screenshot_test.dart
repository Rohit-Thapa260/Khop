// Report screenshots: launches the real app against a running API, goes through every screen in
// order and saves numbered PNGs to report_screenshots/ (via test_driver/integration_test.dart).
//
// Run from app/ with the API running and an Android device or emulator connected:
//   flutter drive --driver=test_driver/integration_test.dart \
//     --target=integration_test/screenshot_test.dart \
//     --dart-define=API_URL=http://10.0.2.2:3000 \
//     --dart-define=DEMO_PASSWORD=<seed demo password> \
//     --dart-define=ADMIN_ID=<admin email or phone> --dart-define=ADMIN_PASSWORD=<admin password>
// Passwords are passed at run time and never stored in this file. Uses the fictitious seed data.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:khop/app.dart';
import 'package:khop/core/providers.dart';
import 'package:khop/core/router.dart';

const demoPassword = String.fromEnvironment('DEMO_PASSWORD', defaultValue: 'khop1234');
const adminId = String.fromEnvironment('ADMIN_ID');
const adminPassword = String.fromEnvironment('ADMIN_PASSWORD');

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('report screenshots', (tester) async {
    final container = ProviderContainer(retry: (_, _) => null);
    var n = 0;

    // Lets real network calls and animations finish (pumpAndSettle never settles with loaders).
    Future<void> wait([int ms = 2500]) async {
      for (var t = 0; t < ms; t += 100) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> shot(String name) async {
      n++;
      final file = '${n.toString().padLeft(2, '0')}_$name';
      await binding.takeScreenshot(file);
      debugPrint('[screenshot] $file');
    }

    Future<void> go(String path, String name, {int ms = 2500}) async {
      container.read(routerProvider).go(path);
      await wait(ms);
      await shot(name);
    }

    // Closes an open bottom sheet through the navigator that owns it (root or tab navigator).
    Future<void> closeSheet() async {
      final sheet = find.byType(BottomSheet);
      if (sheet.evaluate().isEmpty) return;
      Navigator.of(tester.element(sheet.last)).pop();
      await wait(800);
    }

    Future<void> logout() async {
      await container.read(sessionProvider.notifier).logout();
      await wait(1500);
    }

    Future<Map<String, dynamic>> api(String path) async =>
        await container.read(apiProvider).get<Map<String, dynamic>>(path);

    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const KhopApp()));
    await binding.convertFlutterSurfaceToImage();
    // The splash only shows for a moment while the session restores, so it is not captured.
    await wait(2500);
    // A previous run may have left a session behind.
    if (container.read(sessionProvider) is SessionLoggedIn) await logout();
    await container.read(localeProvider.notifier).set('en', syncServer: false);
    await wait(800);

    // ---------- Logged out ----------
    await go('/welcome', 'landing');
    await go('/login/parent', 'login_parent');
    await go('/register/parent', 'register_parent');
    await go('/forgot-password', 'forgot_password');
    await go('/login/health-post', 'login_health_post');
    await go('/register/health-post', 'register_health_post');
    await go('/admin/login', 'admin_login');
    await container.read(localeProvider.notifier).set('ne', syncServer: false);
    await go('/welcome', 'landing_nepali');
    await container.read(localeProvider.notifier).set('en', syncServer: false);

    // ---------- Parent: Sita (9800000001) ----------
    await container
        .read(sessionProvider.notifier)
        .login(phone: '9800000001', password: demoPassword, portal: 'parent');
    await wait(3000);
    await shot('parent_home');
    final children = (await api('/children'))['items'] as List;
    final firstChild = children.first as Map<String, dynamic>;
    final childId = firstChild['id'] as String;
    final postId = (firstChild['healthPost'] as Map<String, dynamic>?)?['id'] as String?;
    await go('/schedule', 'schedule');
    await go('/schedule?pickGiven=1', 'mark_as_given', ms: 3000);
    await closeSheet();
    await go('/children', 'my_children');
    await go('/add-child', 'add_child');
    await go('/card/$childId', 'vaccine_card');
    await go('/notifications', 'notifications_parent');
    await go('/reminders', 'reminder_settings');
    await go('/health-posts', 'health_posts');
    await go('/profile', 'profile');
    await go('/messages', 'messages_parent');
    if (postId != null) await go('/chat/$postId', 'chat_parent');
    await container.read(localeProvider.notifier).set('ne', syncServer: false);
    await go('/home', 'parent_home_nepali');
    await go('/schedule', 'schedule_nepali');
    await container.read(localeProvider.notifier).set('en', syncServer: false);
    await logout();

    // ---------- Health post in-charge: Hari (9800000003) ----------
    await container
        .read(sessionProvider.notifier)
        .login(phone: '9800000003', password: demoPassword, portal: 'health_post');
    await wait(3000);
    await shot('hp_dashboard');
    final dash = await api('/hp/dashboard');
    final smsButton = find.text('SMS');
    if (smsButton.evaluate().isNotEmpty) {
      await tester.tap(smsButton.first);
      await wait(2000);
      await shot('contact_parent');
      await closeSheet();
    }
    final verify = (dash['verify'] as List?) ?? const [];
    final cards = [...verify, ...((dash['overdue'] as List?) ?? const []), ...((dash['due'] as List?) ?? const [])];
    if (verify.isNotEmpty) {
      await go('/hp/verify/${(verify.first as Map)['childId']}', 'verify_report');
    }
    await go('/hp/record', 'record_dose');
    await go('/hp/children', 'hp_children');
    if (cards.isNotEmpty) await go('/hp/child/${(cards.first as Map)['childId']}', 'hp_child_profile');
    await go('/hp/register-child', 'register_child');
    await go('/hp/sessions', 'sessions');
    await go('/hp/reports', 'reports');
    await go('/hp/staff', 'staff');
    await go('/hp/staff/add', 'add_worker');
    await go('/hp/messages', 'messages_hp');
    await go('/notifications', 'notifications_hp');
    await container.read(localeProvider.notifier).set('ne', syncServer: false);
    await go('/hp', 'hp_dashboard_nepali');
    await container.read(localeProvider.notifier).set('en', syncServer: false);
    await logout();

    // ---------- In-charge of a post waiting for approval: Gita (9800000007) ----------
    await container
        .read(sessionProvider.notifier)
        .login(phone: '9800000007', password: demoPassword, portal: 'health_post');
    await wait(3000);
    await shot('hp_pending_approval');
    await logout();

    // ---------- Admin ----------
    if (adminId.isNotEmpty && adminPassword.isNotEmpty) {
      await container.read(sessionProvider.notifier).adminLogin(identifier: adminId, password: adminPassword);
      await wait(3000);
      await shot('admin_health_posts');
      final pending = await api('/admin/health-posts?status=pending');
      final items = (pending['items'] as List?) ?? const [];
      if (items.isNotEmpty) await go('/admin/posts/${(items.first as Map)['id']}', 'admin_post_detail');
      await logout();
    }
  });
}
