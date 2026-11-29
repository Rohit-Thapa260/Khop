import 'package:flutter/material.dart';

import '../core/theme/colors.dart';
import '../core/theme/typography.dart';
import 'buttons.dart';
import 'k_icon.dart';
import 'layout.dart';
import 'pills.dart';

/// Figma "Upcoming Row": age badge + vaccines + date.
class UpcomingRow extends StatelessWidget {
  const UpcomingRow({super.key, required this.ageTop, required this.ageBottom, required this.vaccines, required this.date, this.onTap});
  final String ageTop;
  final String ageBottom;
  final String vaccines;
  final String date;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => KCard(
        radius: 14,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 52,
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(color: KColors.green50, borderRadius: BorderRadius.circular(10)),
              child: Column(
                children: [
                  Text(ageTop, style: KText.tag.copyWith(color: KColors.green700, height: 1.2)),
                  Text(ageBottom, style: KText.tag.copyWith(color: KColors.green700, height: 1.2), maxLines: 1, overflow: TextOverflow.fade, softWrap: false),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(vaccines, style: KText.bodyMediumSemibold),
                  Text(date, style: KText.caption),
                ],
              ),
            ),
          ],
        ),
      );
}

/// Round initials avatar.
class Avatar extends StatelessWidget {
  const Avatar(this.text, {super.key, this.size = 48});
  final String text;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(color: KColors.green50, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: Text(text, style: (size >= 48 ? KText.h4 : KText.labelMediumBold).copyWith(color: KColors.green700)),
      );

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first).toUpperCase();
  }
}

/// Figma "Child Card" (P11): avatar, name, meta and a status pill.
class ChildCard extends StatelessWidget {
  const ChildCard({super.key, required this.name, required this.meta, this.pill, this.onTap});
  final String name;
  final String meta;
  final StatusPill? pill;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => KCard(
        radius: 16,
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Avatar(name.characters.first.toUpperCase()),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: KText.bodyLargeBold),
                  Text(meta, style: KText.caption),
                  if (pill != null) ...[const SizedBox(height: 4), pill!],
                ],
              ),
            ),
            const KIcon(KIcons.chevronRight, size: 20, color: KColors.textSubtle),
          ],
        ),
      );
}

/// Figma "Health Post Card" (P12).
class HealthPostCard extends StatelessWidget {
  const HealthPostCard({super.key, required this.name, required this.meta, this.hours, this.onTap});
  final String name;
  final String meta;
  final String? hours;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => KCard(
        radius: 16,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: KColors.green50, borderRadius: BorderRadius.circular(12)),
              child: const Center(child: KIcon(KIcons.mapPin, size: 20, color: KColors.green700)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: KText.bodyMediumBold),
                  Text(meta, style: KText.caption),
                  if (hours != null) Text(hours!, style: KText.captionSmall),
                ],
              ),
            ),
            const KIcon(KIcons.chevronRight, size: 20, color: KColors.textSubtle),
          ],
        ),
      );
}

/// Figma "Menu Row" (P13 profile).
class MenuRow extends StatelessWidget {
  const MenuRow({super.key, required this.icon, required this.label, this.value, this.onTap, this.trailing, this.last = false});
  final KIcons icon;
  final String label;
  final String? value;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool last;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(border: last ? null : const Border(bottom: BorderSide(color: KColors.border))),
          child: Row(
            children: [
              KIcon(icon, size: 20, color: KColors.green700),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: KText.bodyMediumSemibold),
                    if (value != null) Text(value!, style: KText.caption),
                  ],
                ),
              ),
              trailing ?? const KIcon(KIcons.chevronRight, size: 20, color: KColors.textSubtle),
            ],
          ),
        ),
      );
}

/// Figma "Follow-up Card" (H6): overdue/due child with Call, SMS and Mark given.
class FollowUpCard extends StatelessWidget {
  const FollowUpCard({
    super.key,
    required this.name,
    required this.meta,
    required this.vaccines,
    required this.pill,
    this.onTap,
    this.onCall,
    this.onSms,
    required this.primaryLabel,
    this.onPrimary,
    required this.callLabel,
    required this.smsLabel,
  });

  final String name;
  final String meta;
  final String vaccines;
  final StatusPill pill;
  final VoidCallback? onTap;
  final VoidCallback? onCall;
  final VoidCallback? onSms;
  final String primaryLabel;
  final VoidCallback? onPrimary;
  final String callLabel;
  final String smsLabel;

  @override
  Widget build(BuildContext context) => KCard(
        radius: 16,
        onTap: onTap,
        padding: const EdgeInsets.all(14),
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
                      Text(name, style: KText.bodyLargeBold),
                      Text(meta, style: KText.caption),
                    ],
                  ),
                ),
                pill,
              ],
            ),
            const SizedBox(height: 10),
            Text(vaccines, style: KText.labelMedium),
            const SizedBox(height: 10),
            Row(
              children: [
                KButton(label: callLabel, icon: KIcons.phone, variant: KButtonVariant.secondary, size: KButtonSize.medium, expand: false, onPressed: onCall),
                const SizedBox(width: 8),
                KButton(label: smsLabel, icon: KIcons.message, variant: KButtonVariant.secondary, size: KButtonSize.medium, expand: false, onPressed: onSms),
                const SizedBox(width: 8),
                Expanded(child: KButton(label: primaryLabel, icon: KIcons.check, size: KButtonSize.medium, onPressed: onPrimary)),
              ],
            ),
          ],
        ),
      );
}

/// Figma "Stat Tile" on the dark FCHV header.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.value, required this.label, required this.tone, this.onTap, this.selected = false});
  final String value;
  final String label;
  final PillTone tone;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, lab) = switch (tone) {
      PillTone.overdue => (KColors.statRedBg, KColors.statRed, KColors.statRedLabel),
      PillTone.due => (KColors.statAmberBg, KColors.saffron, KColors.statAmberLabel),
      _ => (KColors.statGreenBg, KColors.statGreen, KColors.green100),
    };
    return Semantics(
      button: onTap != null,
      selected: selected,
      label: '$value $label',
      excludeSemantics: true,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            constraints: const BoxConstraints(minHeight: 72),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: selected ? Border.all(color: fg, width: 1.5) : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: KText.stat.copyWith(color: fg)),
                const SizedBox(height: 4),
                Text(label, style: KText.tag.copyWith(color: lab, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
