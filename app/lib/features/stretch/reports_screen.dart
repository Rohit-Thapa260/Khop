import 'package:flutter/material.dart';

import '../../core/l10n_ext.dart';
import '../../core/theme/typography.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';

/// Stretch goal (phase 7). Placeholder until implemented.
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return KPage(
      header: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(l.reports, style: KText.h2),
      ),
      children: [EmptyView(icon: KIcons.calendar, title: l.reports, message: l.reportsMonth)],
    );
  }
}
