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
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/nav.dart';
import '../../widgets/next_due_card.dart';
import '../../widgets/pills.dart';
import '../../widgets/states.dart';
import 'mark_given_sheet.dart';
import 'parent_data.dart';

/// Opens Google Maps (or any maps app) at a health post.
Future<void> openDirections(HealthPostRef? hp) async {
  if (hp == null) return;
  final q = hp.latitude != null
      ? '${hp.latitude},${hp.longitude}'
      : Uri.encodeComponent('${hp.name} ${hp.municipality ?? ''}');
  await launchUrl(
    Uri.parse('https://www.google.com/maps/search/?api=1&query=$q'),
    mode: LaunchMode.externalApplication,
  );
}

/// P6 · Home: "what, when, where" in one card, then progress and what's coming up.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final async = ref.watch(childrenProvider);
    final s = ref.watch(sessionProvider);
    final me = s is SessionLoggedIn ? s.me : null;
    final unread = ref.watch(unreadCountProvider).value ?? 0;

    final header = Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.namaste, style: KText.bodySmall),
              Text(
                me?.name ?? '+977 ${context.fmt.n(me?.phone ?? '')}',
                style: KText.h2,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        KIconButton(icon: KIcons.message, semanticLabel: l.messages, onPressed: () => context.push('/messages')),
        const SizedBox(width: 4),
        KIconButton(
          icon: KIcons.bell,
          semanticLabel: l.notifications,
          count: unread,
          onPressed: () => context.push('/notifications'),
        ),
      ],
    );

    Future<void> refresh() async {
      ref.read(dataVersionProvider.notifier).bump();
      await ref.read(childrenProvider.future).catchError((_) => const Cached(<ChildModel>[]));
    }

    return KPage(
      header: header,
      onRefresh: refresh,
      gap: 20,
      children: async.when(
        loading: () => [
          const SkeletonList(count: 1, height: 40),
          const SkeletonList(count: 1, height: 260),
          const SkeletonList(count: 2, height: 64),
        ],
        error: (e, _) => [ErrorView(error: e, onRetry: refresh)],
        data: (cached) {
          final kids = cached.data;
          if (kids.isEmpty) {
            return [
              EmptyView(
                icon: KIcons.users,
                title: l.noChildrenYet,
                message: l.noChildrenDesc,
                action: l.addChild,
                onAction: () => context.push('/add-child'),
              ),
            ];
          }
          final child = pickChild(kids, ref.watch(selectedChildIdProvider))!;
          return [
            if (cached.stale || ref.watch(syncProvider).pending.isNotEmpty)
              OfflineBanner(savedAt: cached.stale ? cached.savedAt : null),
            _ChildSwitcher(kids: kids, selected: child),
            _NextDue(child: child),
            _Progress(child: child),
            _ComingUp(child: child),
          ];
        },
      ),
    );
  }
}

class _ChildSwitcher extends ConsumerWidget {
  const _ChildSwitcher({required this.kids, required this.selected});
  final List<ChildModel> kids;
  final ChildModel selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final k in kids) ...[
            KChip(
              label: '${k.firstName} · ${context.ageLabel(k.ageDays)}',
              selected: k.id == selected.id,
              onTap: () => ref.read(selectedChildIdProvider.notifier).select(k.id),
            ),
            const SizedBox(width: 8),
          ],
          // v3: a labelled chip instead of an icon-only dashed circle.
          Semantics(
            button: true,
            label: context.l10n.addChild,
            excludeSemantics: true,
            child: InkWell(
              onTap: () => context.push('/add-child'),
              borderRadius: BorderRadius.circular(999),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.only(left: 12, right: 16),
                  decoration: BoxDecoration(
                    color: KColors.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: KColors.green700, width: 1.5),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const KIcon(KIcons.plus, size: 18, color: KColors.green700),
                      const SizedBox(width: 6),
                      Text(context.l10n.addChild, style: KText.labelMediumBold.copyWith(color: KColors.green700)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NextDue extends StatelessWidget {
  const _NextDue({required this.child});
  final ChildModel child;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final next = child.summary.nextDue;
    if (next == null) {
      return KCard(
        color: KColors.green700,
        borderColor: KColors.green700,
        radius: 22,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const KIcon(KIcons.shieldCheck, size: 32, color: KColors.surface),
            const SizedBox(height: 10),
            Text(l.allDone, style: KText.h1.copyWith(color: KColors.surface)),
            const SizedBox(height: 4),
            Text(l.allDoneDesc(child.firstName), style: KText.bodyMedium.copyWith(color: KColors.green200)),
            const SizedBox(height: 14),
            KButton(
              label: l.vaccineCard,
              variant: KButtonVariant.onDark,
              size: KButtonSize.medium,
              onPressed: () => context.push('/card/${child.id}'),
            ),
          ],
        ),
      );
    }
    final visit = child.visits.firstWhere((v) => v.number == next.visit);
    return NextDueCard(
      next: next,
      healthPostName: child.healthPost?.localName(context.lang),
      onTap: () => showMarkGivenSheet(context, child: child, visit: visit),
      onDirections: child.healthPost == null
          ? () => context.push('/health-posts')
          : () => openDirections(child.healthPost),
      onRemind: () => context.push('/reminders'),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.child});
  final ChildModel child;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final s = child.summary;
    final String note;
    final Color noteColor;
    if (s.overdueCount > 0) {
      note = l.overdueCount(s.overdueCount);
      noteColor = KColors.redInk;
    } else if (s.givenByParent > 0) {
      note = l.waitingVerify(f.n(s.givenByParent));
      noteColor = KColors.textMuted;
    } else {
      note = l.allOnTime;
      noteColor = KColors.textMuted;
    }
    return KCard(
      onTap: () => context.push('/card/${child.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(l.vaccineCard, style: KText.bodyMediumBold)),
              Text(l.dosesOf(f.n(s.done), f.n(s.total)), style: KText.labelMedium.copyWith(color: KColors.textMuted)),
            ],
          ),
          const SizedBox(height: 10),
          Semantics(
            value: '${s.done}/${s.total}',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                height: 10,
                child: Stack(
                  children: [
                    Container(color: KColors.green50),
                    // Light green for parent marks under the solid verified bar.
                    FractionallySizedBox(
                      widthFactor: s.total == 0 ? 0 : s.done / s.total,
                      child: Container(color: KColors.green300),
                    ),
                    FractionallySizedBox(
                      widthFactor: s.total == 0 ? 0 : s.verified / s.total,
                      child: Container(color: KColors.green700),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(note, style: KText.caption.copyWith(color: noteColor)),
        ],
      ),
    );
  }
}

class _ComingUp extends StatelessWidget {
  const _ComingUp({required this.child});
  final ChildModel child;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final lang = context.lang;
    final next = child.summary.nextDue?.visit;
    final upcoming = child.visits.where((v) => v.doses.any((d) => d.isOpen) && v.number != next).take(2).toList();
    if (upcoming.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: l.comingUp, action: l.fullSchedule, onAction: () => context.go('/schedule')),
        for (final v in upcoming) ...[
          UpcomingRow(
            ageTop: _ageParts(v.ageLabel(lang)).$1,
            ageBottom: _ageParts(v.ageLabel(lang)).$2,
            vaccines: v.vaccines(lang),
            date: f.bs(v.dueDate),
            onTap: () => context.go('/schedule'),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  (String, String) _ageParts(String label) {
    final i = label.indexOf(' ');
    return i < 0 ? (label, '') : (label.substring(0, i), label.substring(i + 1));
  }
}

/// Status pill for a child in lists (P11).
StatusPill childPill(BuildContext context, Summary s) {
  final l = context.l10n;
  if (s.overdueCount > 0) return StatusPill(label: l.dosesOverdue(s.overdueCount), tone: PillTone.overdue);
  final n = s.nextDue;
  if (n == null) return StatusPill(label: l.allDosesDone, tone: PillTone.done);
  return StatusPill(label: l.nextDoseIn(n.daysUntil), tone: n.daysUntil <= 7 ? PillTone.due : PillTone.neutral);
}
