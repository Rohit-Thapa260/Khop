import 'package:flutter/material.dart';

import '../core/theme/colors.dart';
import '../core/theme/typography.dart';
import 'k_icon.dart';

enum PillTone { done, due, overdue, neutral, pending }

/// Figma "Status Pill": Done (green), Due (saffron), Overdue (red), Waiting (saffron), Neutral (grey).
///
/// Status is never shown by colour alone: each tone also has an icon (Done ✓, Due calendar, Overdue warning,
/// Waiting clock) next to the word. [icon] overrides the tone's icon; neutral pills have none by default.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label, this.tone = PillTone.due, this.icon});

  final String label;
  final PillTone tone;
  final KIcons? icon;

  static KIcons? iconFor(PillTone tone) => switch (tone) {
    PillTone.done => KIcons.check,
    PillTone.due => KIcons.calendar,
    PillTone.overdue => KIcons.alert,
    PillTone.pending => KIcons.clock,
    PillTone.neutral => null,
  };

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      PillTone.done => (KColors.green50, KColors.green700),
      PillTone.due || PillTone.pending => (KColors.saffron, KColors.saffronInk),
      PillTone.overdue => (KColors.redBg, KColors.redInk),
      PillTone.neutral => (KColors.segment, KColors.textMuted),
    };
    final i = icon ?? iconFor(tone);
    return Container(
      padding: EdgeInsets.fromLTRB(i == null ? 10 : 8, 2, 10, 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (i != null) ...[KIcon(i, size: 14, color: fg), const SizedBox(width: 4)],
          Text(label, style: KText.tag.copyWith(color: fg)),
        ],
      ),
    );
  }
}

/// Figma "Vaccine Tag": dose tag on the dark Next-due card.
class VaccineTag extends StatelessWidget {
  const VaccineTag(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(color: KColors.green600, borderRadius: BorderRadius.circular(8)),
    child: Text(label, style: KText.labelSmall.copyWith(color: KColors.surface)),
  );
}

/// Figma "Chip": child switcher and language toggle pill (40 px tall, 48 dp target).
class KChip extends StatelessWidget {
  const KChip({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: selected ? KColors.ink : KColors.surface,
              borderRadius: BorderRadius.circular(999),
              border: selected ? null : Border.all(color: KColors.borderSoft),
            ),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: (selected ? KText.labelMediumBold : KText.labelMedium).copyWith(
                  color: selected ? KColors.surface : KColors.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small rounded count badge (unread notifications, messages).
class CountBadge extends StatelessWidget {
  const CountBadge(this.count, {super.key});
  final String count;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
    padding: const EdgeInsets.symmetric(horizontal: 6),
    alignment: Alignment.center,
    decoration: BoxDecoration(color: KColors.orange, borderRadius: BorderRadius.circular(999)),
    child: Text(count, style: KText.tag.copyWith(color: KColors.surface, height: 1.2)),
  );
}
