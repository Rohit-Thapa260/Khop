import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n_ext.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/buttons.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/nav.dart';

/// Landing page (first screen after the splash): logo, tagline, language switch and the two ways
/// in — parent or guardian, health post — plus a small Admin login link. Not in Figma; built from
/// the Figma components (cards, Large/Medium buttons, Mukta, 48 dp targets).
class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return ExitGuard(
      child: KPage(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        children: [
          const Align(alignment: Alignment.centerRight, child: LanguageSwitch()),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(color: KColors.green700, borderRadius: BorderRadius.circular(16)),
                child: const Center(child: KIcon(KIcons.shieldCheck, size: 28, color: KColors.surface)),
              ),
              const SizedBox(width: 12),
              Text('खोप', style: KText.displayXL.copyWith(color: KColors.green700, height: 1)),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('Khop', style: KText.h4.copyWith(color: KColors.textMuted)),
              ),
            ],
          ),
          Text(l.tagline, style: KText.h3),
          _EntryCard(
            key: const Key('landing-parent'),
            icon: KIcons.users,
            title: l.landingParentTitle,
            subtitle: l.landingParentDesc,
            primaryLabel: l.logIn,
            onPrimary: () => context.push('/login/parent'),
            secondaryLabel: l.register,
            onSecondary: () => context.push('/register/parent'),
          ),
          _EntryCard(
            key: const Key('landing-hp'),
            icon: KIcons.mapPin,
            title: l.landingHpTitle,
            subtitle: l.landingHpDesc,
            primaryLabel: l.logIn,
            onPrimary: () => context.push('/login/health-post'),
            secondaryLabel: l.registerHealthPost,
            onSecondary: () => context.push('/register/health-post'),
          ),
          Center(
            child: TextButton(
              key: const Key('landing-admin'),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => context.push('/admin/login'),
              child: Text(
                l.adminLogin,
                style: KText.caption.copyWith(color: KColors.textMuted, decoration: TextDecoration.underline),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.primaryLabel,
    required this.onPrimary,
    required this.secondaryLabel,
    required this.onSecondary,
  });
  final KIcons icon;
  final String title, subtitle, primaryLabel, secondaryLabel;
  final VoidCallback onPrimary, onSecondary;

  @override
  Widget build(BuildContext context) => KCard(
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: KColors.green50, borderRadius: BorderRadius.circular(12)),
              child: Center(child: KIcon(icon, size: 22, color: KColors.green700)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(title, style: KText.h4)),
          ],
        ),
        const SizedBox(height: 8),
        Text(subtitle, style: KText.bodySmall),
        const SizedBox(height: 14),
        KButton(label: primaryLabel, size: KButtonSize.medium, onPressed: onPrimary),
        const SizedBox(height: 8),
        KButton(
          label: secondaryLabel,
          size: KButtonSize.medium,
          variant: KButtonVariant.secondary,
          onPressed: onSecondary,
        ),
      ],
    ),
  );
}
