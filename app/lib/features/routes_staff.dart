import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/providers.dart';
import '../widgets/buttons.dart';
import '../widgets/layout.dart';

/// Health post staff routes. Filled in during phase 4.
List<RouteBase> staffRoutes() => [
      GoRoute(path: '/hp', builder: (_, _) => const _Placeholder('Dashboard')),
    ];

class _Placeholder extends ConsumerWidget {
  const _Placeholder(this.title);
  final String title;
  @override
  Widget build(BuildContext context, WidgetRef ref) => KPage(
        header: KHeader(title: title, showBack: false),
        children: [
          KButton(label: 'Staff requests', onPressed: () => context.push('/hp/staff')),
          KButton(label: 'Log out', onPressed: () => ref.read(sessionProvider.notifier).logout()),
        ],
      );
}
