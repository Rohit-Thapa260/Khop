import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/push/push_service.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../models/models.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/buttons.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/pills.dart';
import '../../widgets/states.dart';
import 'hp_details_form.dart';

/// "Waiting for admin approval" (R2) for a pending in-charge, and the status screen for a rejected,
/// suspended or deactivated health post account. Check status + pull-to-refresh re-read /me from
/// the server, and the screen polls every 30 s, so approval moves the in-charge into the dashboard
/// without reinstalling or clearing data.
class PendingScreen extends ConsumerStatefulWidget {
  const PendingScreen({super.key});

  @override
  ConsumerState<PendingScreen> createState() => _PendingScreenState();
}

class _PendingScreenState extends ConsumerState<PendingScreen> {
  bool _busy = false;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(const Duration(seconds: 30), (_) => _check(quiet: true));
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _check({bool quiet = false}) async {
    if (_busy) return;
    if (!quiet) setState(() => _busy = true);
    final me = await ref.read(sessionProvider.notifier).refreshMe();
    if (!mounted) return;
    setState(() => _busy = false);
    if (me == null) {
      if (!quiet) showSnack(context, context.l10n.errorOffline);
      return;
    }
    if (me.activeMembership != null) {
      showSnack(context, context.l10n.hpApprovedWelcome);
      context.go('/hp');
    } else if (!quiet) {
      showSnack(context, context.l10n.statusUnchanged);
    }
  }

  Future<void> _logout() => ref.read(sessionProvider.notifier).logout(fcmToken: ref.read(pushServiceProvider).token);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = ref.watch(sessionProvider);
    final me = s is SessionLoggedIn ? s.me : null;
    final m = me?.membership;
    final post = m?.healthPost;
    final status = m?.status == 'disabled' ? 'disabled' : (post?.status ?? 'pending');
    final (title, intro, tone, pill) = switch (status) {
      'rejected' => (l.rejectedTitle, l.rejectedIntro, InfoTone.red, (l.statusRejected, PillTone.overdue)),
      'suspended' => (l.suspendedTitle, l.suspendedIntro, InfoTone.red, (l.statusSuspended, PillTone.overdue)),
      'disabled' => (l.deactivatedTitle, l.deactivatedIntro, InfoTone.red, (l.statusDisabled, PillTone.overdue)),
      _ => (l.checkingPost, l.checkingIntro, InfoTone.amber, (l.inReview, PillTone.pending)),
    };
    return ExitGuard(
      child: KPage(
        header: KHeader(
          title: l.applicationStatus,
          showBack: false,
          trailing: TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: _logout,
            child: Text(l.logout, style: KText.bodyMediumBold.copyWith(color: KColors.green700)),
          ),
        ),
        onRefresh: _check,
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (status == 'rejected' && m?.isInCharge == true) ...[
              KButton(label: l.editAndResubmit, onPressed: () => context.push('/hp/resubmit')),
              const SizedBox(height: 10),
            ],
            KButton(
              key: const Key('check-status'),
              label: l.checkStatus,
              variant: status == 'rejected' ? KButtonVariant.secondary : KButtonVariant.primary,
              onPressed: _check,
              loading: _busy,
            ),
          ],
        ),
        children: [
          HeroIcon(icon: KIcons.shieldCheck, tone: tone),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: KText.h2),
              const SizedBox(height: 6),
              Text(intro, style: KText.bodySmall),
            ],
          ),
          if (status == 'rejected' && (post?.rejectionReason ?? '').isNotEmpty)
            InfoBox(text: l.rejectionReason(post!.rejectionReason!), tone: InfoTone.red),
          if (status == 'suspended' && (post?.rejectionReason ?? '').isNotEmpty)
            InfoBox(text: post!.rejectionReason!, tone: InfoTone.red),
          if (post != null)
            StepList(
              steps: [
                StepItem(title: l.detailsSubmitted, subtitle: _postLine(context, post), done: true),
                StepItem(title: l.phoneVerified, subtitle: '+977 ${context.fmt.n(me!.phone)}', done: true),
                StepItem(
                  title: l.verifiedByKhop,
                  subtitle: status == 'pending' ? l.workingDays : null,
                  done: false,
                  trailing: StatusPill(label: pill.$1, tone: pill.$2),
                ),
              ],
            ),
          if (status == 'pending') InfoBox(text: l.smsWhenApproved, icon: KIcons.message),
          Text(l.pullToRefresh, style: KText.captionSmall, textAlign: TextAlign.center),
        ],
      ),
    );
  }

  String _postLine(BuildContext context, HealthPostRef p) =>
      [p.localName(context.lang), hpTypeLabel(context, p.type), ?p.district].join(' · ');
}

/// Edit the rejected registration and send it to the admin again (back to pending).
class ResubmitScreen extends ConsumerStatefulWidget {
  const ResubmitScreen({super.key});

  @override
  ConsumerState<ResubmitScreen> createState() => _ResubmitScreenState();
}

class _ResubmitScreenState extends ConsumerState<ResubmitScreen> {
  final _form = GlobalKey<FormState>();
  HpDraft? _draft;
  String? _postId;
  bool _busy = false;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    final s = ref.read(sessionProvider);
    final post = s is SessionLoggedIn ? s.me.membership?.healthPost : null;
    if (post != null) {
      _postId = post.id;
      _draft = HpDraft.from(post);
      for (final c in [_draft!.name, _draft!.municipality, _draft!.ward, _draft!.address, _draft!.phone]) {
        c.addListener(() => _dirty = true);
      }
    }
  }

  @override
  void dispose() {
    _draft?.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref.read(apiProvider).put('/health-posts/$_postId', _draft!.toJson());
      await ref.read(sessionProvider.notifier).refreshMe();
      if (!mounted) return;
      showSnack(context, context.l10n.resubmitted);
      context.pop();
    } catch (e) {
      if (mounted) showSnack(context, authErrorText(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (_draft == null) {
      return KPage(
        header: KHeader(title: l.editDetails),
        children: [EmptyView(title: l.errorGeneric)],
      );
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (!_dirty || await confirmDiscard(context)) {
          if (context.mounted) context.pop();
        }
      },
      child: Form(
        key: _form,
        child: KPage(
          header: KHeader(
            title: l.editDetails,
            subtitle: l.resubmitSubtitle,
            onBack: () => Navigator.of(context).maybePop(),
          ),
          bottom: KButton(label: l.sendAgain, onPressed: _submit, loading: _busy),
          children: [HpDetailsForm(draft: _draft!)],
        ),
      ),
    );
  }
}
