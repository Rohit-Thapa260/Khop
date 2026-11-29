import 'package:flutter/material.dart';

import '../core/l10n_ext.dart';
import '../core/theme/colors.dart';
import '../core/theme/typography.dart';
import '../models/models.dart';
import 'buttons.dart';
import 'k_icon.dart';
import 'layout.dart';
import 'pills.dart';

/// Figma "Next due card": answers what, when and where on the parent's Home screen.
class NextDueCard extends StatelessWidget {
  const NextDueCard({super.key, required this.next, this.healthPostName, this.onTap, this.onDirections, this.onRemind});

  final NextDue next;
  final String? healthPostName;
  final VoidCallback? onTap;
  final VoidCallback? onDirections;
  final VoidCallback? onRemind;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final lang = context.lang;
    final late = next.daysUntil < 0;
    final where = [f.bs(next.dueDate), ?healthPostName].join(' · ');
    return Material(
      color: KColors.green700,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Overline(l.nextDue, color: KColors.green100)),
                  StatusPill(
                    label: late ? l.daysLate(-next.daysUntil) : l.inDays(next.daysUntil),
                    tone: late ? PillTone.overdue : PillTone.due,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(context.visitTitle(next.ageLabelEn, next.ageLabel(lang)), style: KText.h1.copyWith(color: KColors.surface)),
              const SizedBox(height: 2),
              Text(where, style: KText.bodyMedium.copyWith(color: KColors.green200)),
              const SizedBox(height: 14),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [for (final v in next.vaccines) VaccineTag(v.short(lang))],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: KButton(
                      label: l.directions,
                      icon: KIcons.mapPin,
                      variant: KButtonVariant.onDark,
                      size: KButtonSize.medium,
                      onPressed: onDirections,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: KButton(
                      label: l.remindMe,
                      icon: KIcons.bell,
                      variant: KButtonVariant.outlineOnDark,
                      size: KButtonSize.medium,
                      onPressed: onRemind,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
