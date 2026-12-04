import 'package:flutter/material.dart';

import '../core/l10n_ext.dart';
import '../core/theme/colors.dart';
import '../core/theme/typography.dart';
import '../core/utils/format.dart';
import '../models/models.dart';
import 'k_icon.dart';

/// Figma "Schedule Row" (the dose chip): one age milestone with four looks —
/// Verified (solid green, recorded by a health post), Self-reported (light green, marked by the parent),
/// Due (amber) and Upcoming (grey ring). Overdue uses the red tokens.
/// Every state has its own icon as well as its colour (v3): verified ✓, marked by parent clock (waiting for the
/// health post), due calendar, overdue warning.
class ScheduleRow extends StatelessWidget {
  const ScheduleRow({
    super.key,
    required this.visit,
    required this.state,
    this.onTap,
    this.pendingSync = false,
    this.parentView = true,
  });

  final Visit visit;
  final VisitState state;
  final VoidCallback? onTap;
  final bool pendingSync;

  /// "Marked by you" for parents, "Marked by parent" for staff.
  final bool parentView;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final lang = context.lang;
    final isDue = state == VisitState.due;
    final isOverdue = state == VisitState.overdue;
    final farAway = visit.dueDate.difference(today()).inDays > 120;

    final (bg, border, borderW) = switch (state) {
      VisitState.due => (KColors.amberBg, KColors.amberBorder, 2.0),
      // v3: overdue is red (the Figma file used the due amber), so it is not told apart by the text alone.
      VisitState.overdue => (KColors.redBg, KColors.redInk, 1.5),
      _ => (KColors.surface, KColors.border, 1.0),
    };

    String age = visit.ageLabel(lang);
    if (isDue) age = '$age · ${l.due}';
    if (isOverdue) age = '$age · ${l.daysLate(today().difference(visit.dueDate).inDays)}';

    final given = visit.givenDate;
    final String dateText = switch (state) {
      VisitState.verified => given != null ? l.givenOn(f.bs(given, year: false)) : f.bs(visit.dueDate, year: false),
      VisitState.selfReported => f.bs(given ?? visit.dueDate, year: false),
      VisitState.due => f.bs(visit.dueDate, year: false),
      VisitState.overdue => l.wasDue(f.bs(visit.dueDate, year: false)),
      VisitState.upcoming => farAway ? f.bsMonthYear(visit.dueDate) : f.bs(visit.dueDate, year: false),
    };

    final semantics =
        '${visit.ageLabel(lang)}: ${visit.vaccines(lang)}. ${switch (state) {
          VisitState.verified => l.verified,
          VisitState.selfReported => parentView ? l.markedByYou : l.markedByParent,
          VisitState.due => l.filterDue,
          VisitState.overdue => l.overdue,
          VisitState.upcoming => '',
        }} $dateText';

    return Semantics(
      label: semantics,
      button: onTap != null,
      excludeSemantics: true,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: border, width: borderW),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  _Marker(state: state),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.lang == 'ne' ? age : age.toUpperCase(),
                          style: KText.overline.copyWith(
                            color: isOverdue ? KColors.redInk : (isDue ? KColors.amberInk : KColors.textMuted),
                            letterSpacing: context.lang == 'ne' ? 0 : null,
                          ),
                        ),
                        Text(visit.vaccines(lang), style: KText.bodyMediumSemibold),
                        if (state == VisitState.selfReported || pendingSync)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Row(
                              children: [
                                const KIcon(KIcons.clock, size: 14, color: KColors.green700),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    pendingSync
                                        ? '${parentView ? l.markedByYou : l.markedByParent} · ${l.waitingSync}'
                                        : (parentView ? l.markedByYou : l.markedByParent),
                                    style: KText.tag.copyWith(color: KColors.green700),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _DatePill(state: state, text: dateText),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Marker extends StatelessWidget {
  const _Marker({required this.state});
  final VisitState state;

  @override
  Widget build(BuildContext context) {
    return switch (state) {
      VisitState.verified => _circle(
        KColors.green700,
        null,
        const KIcon(KIcons.check, size: 18, color: KColors.surface),
      ),
      VisitState.selfReported => _circle(
        KColors.green50,
        Border.all(color: KColors.green700, width: 1.5),
        const KIcon(KIcons.clock, size: 18, color: KColors.green700),
      ),
      VisitState.due => _circle(
        KColors.saffron,
        null,
        const KIcon(KIcons.calendar, size: 18, color: KColors.saffronInk),
      ),
      VisitState.overdue => _circle(
        KColors.redInk,
        null,
        const KIcon(KIcons.alert, size: 18, color: KColors.surface),
      ),
      VisitState.upcoming => _circle(null, Border.all(color: KColors.borderStrong, width: 2), null),
    };
  }

  Widget _circle(Color? c, BoxBorder? b, Widget? child) => Container(
    width: 34,
    height: 34,
    decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: b),
    child: child == null ? null : Center(child: child),
  );
}

class _DatePill extends StatelessWidget {
  const _DatePill({required this.state, required this.text});
  final VisitState state;
  final String text;

  @override
  Widget build(BuildContext context) {
    if (state == VisitState.upcoming) {
      return Text(text, style: KText.tag.copyWith(color: KColors.textMuted));
    }
    final (bg, fg, border) = switch (state) {
      VisitState.verified => (KColors.green50, KColors.green700, null),
      VisitState.selfReported => (KColors.surface, KColors.green700, Border.all(color: KColors.green300)),
      VisitState.overdue => (KColors.surface, KColors.redInk, Border.all(color: KColors.redInk)),
      _ => (KColors.saffron, KColors.saffronInk, null),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999), border: border),
      child: Text(text, style: KText.tag.copyWith(color: fg)),
    );
  }
}

/// A single dose as a small chip, used inside cards (verify / record / vaccine card).
class DoseChip extends StatelessWidget {
  const DoseChip({super.key, required this.label, required this.status});
  final String label;
  final DoseStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (status) {
      DoseStatus.verified => (KColors.green700, KColors.surface, null),
      DoseStatus.givenByParent => (KColors.green50, KColors.green700, Border.all(color: KColors.green300)),
      DoseStatus.missed => (KColors.redBg, KColors.redInk, null),
      DoseStatus.due => (KColors.surface, KColors.textMuted, Border.all(color: KColors.borderSoft)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8), border: border),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_icon(status) case final i?) ...[KIcon(i, size: 14, color: fg), const SizedBox(width: 4)],
          Text(label, style: KText.labelSmall.copyWith(color: fg)),
        ],
      ),
    );
  }

  /// Verified ✓, marked by the parent (waiting for the health post) clock, missed warning, due none.
  static KIcons? _icon(DoseStatus s) => switch (s) {
    DoseStatus.verified => KIcons.check,
    DoseStatus.givenByParent => KIcons.clock,
    DoseStatus.missed => KIcons.alert,
    DoseStatus.due => null,
  };
}
