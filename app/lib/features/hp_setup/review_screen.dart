import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/links.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/pills.dart';
import '../../widgets/states.dart';

/// R2 · Under review: the Khop admin checks the health post before it goes live.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key});

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  bool _busy = false;

  Future<void> _check() async {
    setState(() => _busy = true);
    final me = await ref.read(sessionProvider.notifier).refreshMe();
    if (!mounted) return;
    setState(() => _busy = false);
    if (me == null) return showSnack(context, context.l10n.errorOffline);
    final post = me.membership?.healthPost;
    if (post?.status == 'approved') {
      context.go('/hp/registered'); // `me` is fresh here, so /hp is allowed from R3.
    } else {
      showSnack(context, context.l10n.stillPending);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = ref.watch(sessionProvider);
    final post = s is SessionLoggedIn ? s.me.membership?.healthPost : null;
    final rejected = post?.status == 'rejected';
    return KPage(
      header: KHeader(title: l.applicationSent, onBack: () => ref.read(sessionProvider.notifier).logout()),
      onRefresh: _check,
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          KButton(label: l.checkAgain, onPressed: _check, loading: _busy),
          const SizedBox(height: 10),
          KButton(
            label: l.editDetails,
            variant: KButtonVariant.secondary,
            onPressed: () => openSms('', 'Khop: ${post?.name ?? ""}'),
          ),
        ],
      ),
      children: [
        HeroIcon(icon: KIcons.shieldCheck, tone: rejected ? InfoTone.red : InfoTone.amber),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(rejected ? l.rejectedTitle : l.checkingPost, style: KText.h2),
            const SizedBox(height: 6),
            Text(l.checkingIntro, style: KText.bodySmall),
          ],
        ),
        StepList(
          steps: [
            StepItem(title: l.detailsSubmitted, subtitle: post?.name, done: true),
            StepItem(title: l.facilityCodeGiven, subtitle: post?.district, done: true),
            StepItem(
              title: l.verifiedByKhop,
              subtitle: l.workingDays,
              done: false,
              trailing: StatusPill(
                label: rejected ? l.decline : l.inReview,
                tone: rejected ? PillTone.overdue : PillTone.pending,
              ),
            ),
          ],
        ),
        InfoBox(icon: KIcons.message, text: l.smsWhenApproved),
      ],
    );
  }
}
