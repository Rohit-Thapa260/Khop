import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/push/push_service.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../models/models.dart';
import '../../widgets/buttons.dart';
import '../../widgets/cards.dart';
import '../../widgets/form.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/nav.dart';
import '../../widgets/pills.dart';
import '../../widgets/states.dart';
import 'contact_sheet.dart';
import 'hp_data.dart';

enum DashTab { overdue, due, verify }

/// H6 / N3 · FCHV "Today" dashboard: overdue, due this week and parent reports to verify.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  DashTab _tab = DashTab.overdue;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final async = ref.watch(dashboardProvider);
    final unread = ref.watch(unreadCountProvider).value ?? 0;
    final dash = async.value?.data;

    Future<void> refresh() async {
      ref.read(dataVersionProvider.notifier).bump();
      await ref.read(dashboardProvider.future).catchError((_) => async.value!);
    }

    final header = Container(
      color: KColors.ink,
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 16, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dash == null
                          ? ''
                          : '${dash.healthPost.localName(context.lang)} · ${context.staffRoleLabel(dash.staffRole)}',
                      style: KText.labelSmall.copyWith(color: const Color(0xFFB9C7C0)),
                    ),
                    Text(
                      l.hpDashboardGreeting((dash?.staffName ?? '').split(' ').first),
                      style: KText.h2.copyWith(color: KColors.surface),
                    ),
                  ],
                ),
              ),
              KIconButton(
                icon: KIcons.message,
                semanticLabel: l.messages,
                onPressed: () => context.push('/hp/messages'),
              ),
              const SizedBox(width: 4),
              KIconButton(
                icon: KIcons.bell,
                semanticLabel: l.notifications,
                badge: unread > 0,
                onPressed: () => context.push('/notifications'),
              ),
              const SizedBox(width: 4),
              KIconButton(icon: KIcons.user, semanticLabel: l.profile, onPressed: () => context.push('/hp/profile')),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  value: f.n(dash?.counts['overdue'] ?? 0),
                  label: l.statOverdue,
                  tone: PillTone.overdue,
                  selected: _tab == DashTab.overdue,
                  onTap: () => setState(() => _tab = DashTab.overdue),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(
                  value: f.n(dash?.counts['due'] ?? 0),
                  label: l.statDueWeek,
                  tone: PillTone.due,
                  selected: _tab == DashTab.due,
                  onTap: () => setState(() => _tab = DashTab.due),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(value: f.n(dash?.counts['givenToday'] ?? 0), label: l.givenToday, tone: PillTone.done),
              ),
            ],
          ),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: KColors.ground,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: KButton(
        label: l.recordDose,
        icon: KIcons.plus,
        variant: KButtonVariant.accent,
        expand: false,
        onPressed: () => context.push('/hp/record'),
      ),
      body: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          padding: EdgeInsets.zero,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            header,
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: async.when(
                  loading: () => [const SkeletonList(count: 3, height: 150)],
                  error: (e, _) => [ErrorView(error: e, onRetry: refresh)],
                  data: (cached) => _body(context, cached),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context, Cached<Dashboard> cached) {
    final l = context.l10n;
    final f = context.fmt;
    final d = cached.data;
    final list = switch (_tab) {
      DashTab.overdue => d.overdue,
      DashTab.due => d.due,
      DashTab.verify => d.verify,
    };
    final s = ref.watch(sessionProvider);
    final isInCharge = s is SessionLoggedIn && s.me.isInCharge;
    return [
      if (cached.stale) ...[OfflineBanner(savedAt: cached.savedAt), const SizedBox(height: 12)],
      // In-charge only: the Staff section (add workers, deactivate, reset passwords).
      if (isInCharge) ...[
        KCard(
          key: const Key('dash-staff'),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          onTap: () => context.push('/hp/staff'),
          child: Row(
            children: [
              const KIcon(KIcons.users, size: 20, color: KColors.green700),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.staff, style: KText.bodyMediumBold),
                    Text(l.staffCardDesc, style: KText.caption),
                  ],
                ),
              ),
              const KIcon(KIcons.chevronRight, size: 20, color: KColors.textMuted),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
      KSegmented<DashTab>(
        options: [
          (DashTab.overdue, l.tabOverdue(f.n(d.counts['overdue'] ?? 0))),
          (DashTab.due, l.tabDue(f.n(d.counts['due'] ?? 0))),
          (DashTab.verify, l.tabVerify(f.n(d.counts['verify'] ?? 0))),
        ],
        value: _tab,
        onChanged: (t) => setState(() => _tab = t),
      ),
      const SizedBox(height: 12),
      if (list.isEmpty)
        switch (_tab) {
          DashTab.overdue => EmptyView(icon: KIcons.shieldCheck, title: l.nobodyOverdue, message: l.nobodyOverdueDesc),
          DashTab.due => EmptyView(icon: KIcons.calendar, title: l.nobodyDue),
          DashTab.verify => EmptyView(icon: KIcons.check, title: l.nothingToVerify, message: l.nothingToVerifyDesc),
        }
      else
        for (final c in list) ...[_card(context, c), const SizedBox(height: 12)],
    ];
  }

  Widget _card(BuildContext context, DashCard c) {
    final l = context.l10n;
    final f = context.fmt;
    final lang = context.lang;
    final guardian = c.guardianName?.split(' ').first;
    final meta = [context.ageLabel(c.ageDays), if (guardian != null) l.motherOf(guardian)].join(' · ');
    final StatusPill pill = switch (_tab) {
      DashTab.overdue => StatusPill(label: l.daysLate(-c.days), tone: PillTone.overdue),
      DashTab.due => StatusPill(label: l.inDays(c.days), tone: PillTone.due),
      DashTab.verify => StatusPill(
        label: c.givenDate == null ? l.pending : l.markedGivenOn(f.bs(c.givenDate!, year: false)),
        tone: PillTone.pending,
      ),
    };
    return FollowUpCard(
      name: c.childName,
      meta: meta,
      vaccines: c.vaccines.map((v) => v.short(lang)).join(' · '),
      pill: pill,
      callLabel: l.call,
      smsLabel: l.sms,
      onTap: () => context.push('/hp/child/${c.childId}'),
      onCall: () => launchUrl(Uri(scheme: 'tel', path: c.guardianPhone)),
      onSms: () => showContactSheet(context, childId: c.childId),
      primaryLabel: _tab == DashTab.verify ? l.verify : l.markGiven,
      onPrimary: () => _tab == DashTab.verify
          ? context.push('/hp/verify/${c.childId}')
          : context.push('/hp/record?child=${c.childId}'),
    );
  }
}
