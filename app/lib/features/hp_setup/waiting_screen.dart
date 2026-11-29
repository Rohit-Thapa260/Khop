import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/router.dart';
import '../../core/theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/pills.dart';
import '../../widgets/states.dart';

/// H5 · Waiting for the in-charge to approve the join request.
class WaitingScreen extends ConsumerStatefulWidget {
  const WaitingScreen({super.key});

  @override
  ConsumerState<WaitingScreen> createState() => _WaitingScreenState();
}

class _WaitingScreenState extends ConsumerState<WaitingScreen> {
  bool _busy = false;

  Future<void> _check() async {
    setState(() => _busy = true);
    final me = await ref.read(sessionProvider.notifier).refreshMe();
    if (!mounted) return;
    setState(() => _busy = false);
    if (me == null) return showSnack(context, context.l10n.errorOffline);
    final dest = homeFor(me);
    if (dest == '/hp/waiting') {
      showSnack(context, context.l10n.stillPending);
    } else {
      context.go(dest);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = ref.watch(sessionProvider);
    final me = s is SessionLoggedIn ? s.me : null;
    final m = me?.membership;
    final post = m?.healthPost.localName(context.lang) ?? '';
    final phone = m?.healthPost.phone;
    return KPage(
      header: KHeader(title: l.requestSent, onBack: () => ref.read(sessionProvider.notifier).logout()),
      onRefresh: _check,
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          KButton(label: l.checkAgain, onPressed: _check, loading: _busy),
          const SizedBox(height: 10),
          KButton(
            label: l.callHealthPost,
            icon: KIcons.phone,
            variant: KButtonVariant.secondary,
            onPressed: phone == null ? null : () => launchUrl(Uri(scheme: 'tel', path: phone)),
          ),
        ],
      ),
      children: [
        const HeroIcon(icon: KIcons.user, tone: InfoTone.amber),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.waitingApproval, style: KText.h2),
            const SizedBox(height: 6),
            Text(l.waitingIntro(post), style: KText.bodySmall),
          ],
        ),
        StepList(
          steps: [
            StepItem(
              title: l.phoneVerified,
              subtitle: me == null ? null : '+977 ${context.fmt.n(me.phone)}',
              done: true,
            ),
            StepItem(title: l.requestSentStep, subtitle: m == null ? null : context.staffRoleLabel(m.role), done: true),
            StepItem(
              title: l.approvedByInCharge,
              subtitle: l.usuallyDay,
              done: false,
              trailing: StatusPill(label: l.pending, tone: PillTone.pending),
            ),
          ],
        ),
        InfoBox(text: l.waitingInfo),
      ],
    );
  }
}
