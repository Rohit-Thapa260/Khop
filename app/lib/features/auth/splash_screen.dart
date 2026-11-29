import 'package:flutter/material.dart';

import '../../core/l10n_ext.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../widgets/k_icon.dart';

/// P1 / H1 · Splash. Shown while the saved session is restored.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      backgroundColor: KColors.green700,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(color: KColors.surface, borderRadius: BorderRadius.circular(26)),
              child: const Center(child: KIcon(KIcons.shieldCheck, size: 44, color: KColors.green700)),
            ),
            const SizedBox(height: 12),
            Text('खोप', style: KText.displayXL.copyWith(color: KColors.surface, fontSize: 64)),
            const SizedBox(height: 16),
            Text('Khop', style: KText.h4.copyWith(color: KColors.green100)),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                l.tagline,
                textAlign: TextAlign.center,
                style: KText.bodySmall.copyWith(color: KColors.surface),
              ),
            ),
            const Spacer(),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: KColors.surface),
            ),
            const SizedBox(height: 20),
            Text(l.taglineNe, style: KText.captionSmall.copyWith(color: KColors.green100)),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
