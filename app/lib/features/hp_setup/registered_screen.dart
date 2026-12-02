import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/links.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';

/// R3 · Approved — share the join code with staff.
class RegisteredScreen extends ConsumerWidget {
  const RegisteredScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final s = ref.watch(sessionProvider);
    final post = s is SessionLoggedIn ? s.me.membership?.healthPost : null;
    final name = post?.localName(context.lang) ?? '';
    final code = post?.joinCode ?? '------';
    return KPage(
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          KButton(
            label: l.goDashboard,
            onPressed: () async {
              // Re-read /me first: a stale cached session would bounce /hp back to the review screen.
              await ref.read(sessionProvider.notifier).refreshMe();
              if (context.mounted) context.go('/hp');
            },
          ),
          const SizedBox(height: 10),
          KButton(
            label: l.reviewRequests,
            variant: KButtonVariant.secondary,
            onPressed: () => context.push('/hp/staff'),
          ),
        ],
      ),
      children: [
        const SizedBox(height: 8),
        const HeroIcon(icon: KIcons.check, solid: true),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.postOnKhop(name), style: KText.h3),
            const SizedBox(height: 6),
            Text(l.shareCodeIntro, style: KText.bodySmall),
          ],
        ),
        KCard(
          borderColor: KColors.green700,
          borderWidth: 2,
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Overline(l.healthPostCode),
              const SizedBox(height: 6),
              Semantics(
                label: code.split('').join(' '),
                excludeSemantics: true,
                child: Text(code, style: KText.displayXL.copyWith(color: KColors.green700, letterSpacing: 8)),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: KButton(
                      label: l.copy,
                      variant: KButtonVariant.secondary,
                      size: KButtonSize.medium,
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: code));
                        showSnack(context, l.copied);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: KButton(
                      label: l.shareBySms,
                      icon: KIcons.message,
                      variant: KButtonVariant.secondary,
                      size: KButtonSize.medium,
                      onPressed: () => openSms('', l.shareCodeSms(name, code)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        KCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (i, t) in [l.step1, l.step2, l.step3].indexed) ...[
                if (i > 0) const Divider(height: 1, color: KColors.border),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: const BoxDecoration(color: KColors.green50, shape: BoxShape.circle),
                        alignment: Alignment.center,
                        child: Text(context.fmt.n(i + 1), style: KText.tag.copyWith(color: KColors.green700)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(t, style: KText.bodySmall.copyWith(color: KColors.ink)),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
