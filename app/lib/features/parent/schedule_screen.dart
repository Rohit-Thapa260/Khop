import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/format.dart';
import '../../models/models.dart';
import '../../widgets/buttons.dart';
import '../../widgets/cards.dart';
import '../../widgets/form.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/nav.dart';
import '../../widgets/pills.dart';
import '../../widgets/schedule_row.dart';
import '../../widgets/states.dart';
import 'mark_given_sheet.dart';
import 'parent_data.dart';

enum _Filter { all, due, done }

/// P7 · Vaccine schedule: the seven visits with the two greens (verified vs marked by the parent).
class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key, this.childId, this.pickGiven = false, this.standalone = false});
  final String? childId;

  /// After "Some vaccines already given" on P5: open the first visit to tick off old doses.
  final bool pickGiven;

  /// Opened from a notification (outside the tab bar): shows a back button.
  final bool standalone;

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  _Filter _filter = _Filter.all;
  bool _openedPicker = false;

  @override
  void initState() {
    super.initState();
    if (widget.childId != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => ref.read(selectedChildIdProvider.notifier).select(widget.childId!),
      );
    }
  }

  void _onVisitTap(ChildModel child, Visit v, VisitState state) {
    if (state == VisitState.selfReported) {
      _confirmUndo(child, v);
    } else if (state != VisitState.verified) {
      showMarkGivenSheet(context, child: child, visit: v);
    }
  }

  Future<void> _confirmUndo(ChildModel child, Visit v) async {
    final l = context.l10n;
    final ids = v.doses.where((d) => d.status == DoseStatus.givenByParent).map((d) => d.vaccineId).toList();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.undoMark, style: KText.h4),
        content: Text(v.vaccines(context.lang), style: KText.bodyMedium),
        actions: [
          KButton(
            label: l.cancel,
            variant: KButtonVariant.ghost,
            size: KButtonSize.medium,
            expand: false,
            onPressed: () => Navigator.pop(c, false),
          ),
          KButton(label: l.undo, size: KButtonSize.medium, expand: false, onPressed: () => Navigator.pop(c, true)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await unmarkDoses(ref, childId: child.id, vaccineIds: ids);
      if (mounted) showSnack(context, l.undone);
    } catch (e) {
      if (mounted) showSnack(context, errorText(context, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final async = ref.watch(childrenProvider);
    final sync = ref.watch(syncProvider);

    return async.when(
      loading: () => const KPage(children: [SkeletonList(count: 7, height: 64)]),
      error: (e, _) => KPage(
        children: [ErrorView(error: e, onRetry: () => ref.invalidate(childrenProvider))],
      ),
      data: (cached) {
        final child = pickChild(cached.data, widget.childId ?? ref.watch(selectedChildIdProvider));
        if (child == null) {
          return KPage(
            children: [
              EmptyView(
                icon: KIcons.users,
                title: l.noChildrenYet,
                action: l.addChild,
                onAction: () => context.push('/add-child'),
              ),
            ],
          );
        }
        final t = today();
        final nextVisit = child.summary.nextDue?.visit;
        final visits = child.visits;
        if (widget.pickGiven && !_openedPicker) {
          _openedPicker = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final first = visits.where((v) => v.doses.any((d) => d.isOpen)).firstOrNull;
            if (first != null && mounted) showMarkGivenSheet(context, child: child, visit: first);
          });
        }
        final shown = visits.where((v) {
          final st = v.state(t, isNext: v.number == nextVisit);
          return switch (_filter) {
            _Filter.all => true,
            _Filter.due => st == VisitState.due || st == VisitState.overdue || (st == VisitState.upcoming),
            _Filter.done => st == VisitState.verified || st == VisitState.selfReported,
          };
        }).toList();
        return KPage(
          gap: 12,
          onRefresh: () async => ref.read(dataVersionProvider.notifier).bump(),
          header: KHeader(
            title: l.scheduleOf(child.firstName),
            subtitle: l.bornOn(f.bs(child.dobAd)),
            showBack: widget.standalone,
          ),
          children: [
            if (cached.data.length > 1)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final k in cached.data) ...[
                      KChip(
                        label: k.firstName,
                        selected: k.id == child.id,
                        onTap: () => ref.read(selectedChildIdProvider.notifier).select(k.id),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
            if (cached.stale || sync.pending.isNotEmpty) OfflineBanner(savedAt: cached.stale ? cached.savedAt : null),
            KSegmented<_Filter>(
              options: [(_Filter.all, l.filterAll), (_Filter.due, l.filterDue), (_Filter.done, l.filterDone)],
              value: _filter,
              onChanged: (v) => setState(() => _filter = v),
            ),
            if (shown.isEmpty) EmptyView(title: l.nothingHere),
            for (final v in shown)
              ScheduleRow(
                visit: v,
                state: v.state(t, isNext: v.number == nextVisit),
                pendingSync: v.doses.any((d) => d.pending),
                onTap: () => _onVisitTap(child, v, v.state(t, isNext: v.number == nextVisit)),
              ),
            Text(l.legend, style: KText.captionSmall),
          ],
        );
      },
    );
  }
}

/// P11 · My children.
class MyChildrenScreen extends ConsumerWidget {
  const MyChildrenScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = context.fmt;
    final s = ref.watch(sessionProvider);
    final phone = s is SessionLoggedIn ? s.me.phone : '';
    final async = ref.watch(childrenProvider);
    return KPage(
      gap: 12,
      onRefresh: () async => ref.read(dataVersionProvider.notifier).bump(),
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Text(l.myChildren, style: KText.h2),
          const SizedBox(height: 8),
          Text(l.linkedTo('+977 ${f.n(phone)}'), style: KText.caption),
        ],
      ),
      children: [
        ...async.when(
          loading: () => [const SkeletonList(count: 2, height: 80)],
          error: (e, _) => [ErrorView(error: e, onRetry: () => ref.invalidate(childrenProvider))],
          data: (cached) => [
            if (cached.stale) OfflineBanner(savedAt: cached.savedAt),
            for (final c in cached.data) ChildCardFor(child: c, onTap: () => _childActions(context, ref, c)),
          ],
        ),
        DashedAddButton(label: l.addChild, onTap: () => context.push('/add-child')),
        InfoBox(text: l.childrenAutoLink),
      ],
    );
  }
}

/// Open the schedule, edit the child's details (name, sex, date of birth) or mark past vaccines.
Future<void> _childActions(BuildContext context, WidgetRef ref, ChildModel c) async {
  final l = context.l10n;
  final choice = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: KColors.surface,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(c.name, style: KText.h4),
            const SizedBox(height: 8),
            for (final (key, icon, label) in [
              ('schedule', KIcons.calendar, l.openSchedule),
              ('edit', KIcons.user, l.editChild),
              ('past', KIcons.check, l.markPastDoses),
            ])
              ListTile(
                minTileHeight: 52,
                contentPadding: EdgeInsets.zero,
                leading: KIcon(icon, size: 22, color: KColors.green700),
                title: Text(label, style: KText.bodyLarge),
                onTap: () => Navigator.pop(sheet, key),
              ),
          ],
        ),
      ),
    ),
  );
  if (!context.mounted || choice == null) return;
  switch (choice) {
    case 'schedule':
      ref.read(selectedChildIdProvider.notifier).select(c.id);
      context.go('/home');
    case 'edit':
      context.push('/child/${c.id}/edit');
    case 'past':
      context.push('/child/${c.id}/past-doses');
  }
}

class ChildCardFor extends StatelessWidget {
  const ChildCardFor({super.key, required this.child, this.onTap});
  final ChildModel child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final meta = [context.ageLabel(child.ageDays), ?child.healthPost?.localName(context.lang)].join(' · ');
    return ChildCard(name: child.name, meta: meta, pill: _pill(context, child.summary), onTap: onTap);
  }

  StatusPill _pill(BuildContext context, Summary s) {
    final l = context.l10n;
    if (s.overdueCount > 0) return StatusPill(label: l.dosesOverdue(s.overdueCount), tone: PillTone.overdue);
    final n = s.nextDue;
    if (n == null) return StatusPill(label: l.allDosesDone, tone: PillTone.done);
    return StatusPill(label: l.nextDoseIn(n.daysUntil), tone: n.daysUntil <= 14 ? PillTone.due : PillTone.neutral);
  }
}

/// Dashed "+ Add a child" button (P11).
class DashedAddButton extends StatelessWidget {
  const DashedAddButton({super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: CustomPaint(
        painter: _Dashed(),
        child: SizedBox(
          height: 56,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const KIcon(KIcons.plus, size: 20, color: KColors.green700),
              const SizedBox(width: 8),
              Text(label, style: KText.buttonMedium.copyWith(color: KColors.green700)),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Dashed extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = KColors.green700
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(16)));
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 10) {
        canvas.drawPath(m.extractPath(d, d + 6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
