import 'package:flutter/material.dart';

import '../../core/l10n_ext.dart';
import '../../core/theme/typography.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';

/// Stretch goal (phase 7). Placeholder until implemented.
class SessionsScreen extends StatelessWidget {
  const SessionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return KPage(
      header: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(l.sessions, style: KText.h2),
      ),
      children: [EmptyView(icon: KIcons.calendar, title: l.sessions, message: l.noSessionsDesc)],
    );
  }
}
