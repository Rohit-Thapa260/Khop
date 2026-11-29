import 'package:flutter/material.dart';

import '../core/theme/colors.dart';
import '../core/theme/typography.dart';
import 'buttons.dart';
import 'k_icon.dart';

/// Screen header with the round back button, title and optional subtitle (Figma "Header").
class KHeader extends StatelessWidget {
  const KHeader({super.key, required this.title, this.subtitle, this.onBack, this.trailing, this.showBack = true});

  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final Widget? trailing;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final back = MaterialLocalizations.of(context).backButtonTooltip;
    return Row(
      children: [
        if (showBack) ...[
          KIconButton(
            icon: KIcons.chevronLeft,
            size: 44,
            semanticLabel: back,
            onPressed: onBack ?? () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: KText.h3, maxLines: 2, overflow: TextOverflow.ellipsis),
              if (subtitle != null) Text(subtitle!, style: KText.caption),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Standard page: ground background, 20 px side padding, scrollable body and an optional
/// bottom action area that stays above the keyboard.
class KPage extends StatelessWidget {
  const KPage({
    super.key,
    this.header,
    required this.children,
    this.bottom,
    this.bottomNav,
    this.onRefresh,
    this.gap = 16,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 20),
    this.background = KColors.ground,
  });

  final Widget? header;
  final List<Widget> children;
  final Widget? bottom;
  final Widget? bottomNav;
  final Future<void> Function()? onRefresh;
  final double gap;
  final EdgeInsets padding;
  final Color background;

  @override
  Widget build(BuildContext context) {
    Widget list = ListView(
      padding: padding,
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        if (header != null) ...[header!, SizedBox(height: gap)],
        for (var i = 0; i < children.length; i++) ...[children[i], if (i < children.length - 1) SizedBox(height: gap)],
      ],
    );
    if (onRefresh != null) {
      list = RefreshIndicator(onRefresh: onRefresh!, color: KColors.green700, child: list);
    }
    return Scaffold(
      backgroundColor: background,
      bottomNavigationBar: bottomNav,
      body: SafeArea(
        bottom: bottomNav == null,
        child: Column(
          children: [
            Expanded(child: list),
            if (bottom != null) Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 16), child: bottom),
          ],
        ),
      ),
    );
  }
}

/// White rounded card with the design's 1 px border.
class KCard extends StatelessWidget {
  const KCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 18,
    this.onTap,
    this.color = KColors.surface,
    this.borderColor = KColors.border,
    this.borderWidth = 1,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final VoidCallback? onTap;
  final Color color;
  final Color borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: r,
        side: BorderSide(color: borderColor, width: borderWidth),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Uppercase overline label ("CONTINUE AS", "NEXT DUE").
class Overline extends StatelessWidget {
  const Overline(this.text, {super.key, this.color = KColors.textMuted});
  final String text;
  final Color color;

  static final _devanagari = RegExp('[ऀ-ॿ]');

  @override
  Widget build(BuildContext context) {
    // Letter spacing splits Devanagari conjuncts, so Nepali overlines use none.
    final ne = _devanagari.hasMatch(text);
    return Text(
      ne ? text : text.toUpperCase(),
      style: KText.overline.copyWith(color: color, letterSpacing: ne ? 0 : null),
    );
  }
}

/// Section heading with an optional link on the right ("Coming up · Full schedule").
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(title, style: KText.h4)),
      if (action != null)
        InkWell(
          onTap: onAction,
          borderRadius: BorderRadius.circular(8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(action!, style: KText.labelMedium.copyWith(color: KColors.green700)),
              ),
            ),
          ),
        ),
    ],
  );
}

/// Light-green info box ("Until you're approved you can't see...").
class InfoBox extends StatelessWidget {
  const InfoBox({super.key, required this.text, this.icon = KIcons.info, this.tone = InfoTone.green});
  final String text;
  final KIcons icon;
  final InfoTone tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      InfoTone.green => (KColors.green50, KColors.green700),
      InfoTone.amber => (KColors.amberBg, KColors.amberInk),
      InfoTone.red => (KColors.redBg, KColors.redInk),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: KIcon(icon, size: 18, color: fg),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: KText.caption.copyWith(color: fg)),
          ),
        ],
      ),
    );
  }
}

enum InfoTone { green, amber, red }

/// Large rounded square icon used at the top of status screens (H5, R2, P4).
class HeroIcon extends StatelessWidget {
  const HeroIcon({super.key, required this.icon, this.tone = InfoTone.green, this.solid = false});
  final KIcons icon;
  final InfoTone tone;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = solid
        ? (KColors.green700, KColors.surface, null)
        : switch (tone) {
            InfoTone.green => (KColors.green50, KColors.green700, null),
            InfoTone.amber => (KColors.amberBg, KColors.amberInk, KColors.amberBorder),
            InfoTone.red => (KColors.redBg, KColors.redInk, null),
          };
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          border: border == null ? null : Border.all(color: border),
        ),
        child: Center(child: KIcon(icon, size: 32, color: fg)),
      ),
    );
  }
}

/// The step list on H5 / R2 (done steps get a solid green check, pending an amber ring).
class StepList extends StatelessWidget {
  const StepList({super.key, required this.steps});
  final List<StepItem> steps;

  @override
  Widget build(BuildContext context) {
    return KCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: KColors.border),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  _marker(steps[i].done),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(steps[i].title, style: KText.bodyMediumBold),
                        if (steps[i].subtitle != null) Text(steps[i].subtitle!, style: KText.caption),
                      ],
                    ),
                  ),
                  ?steps[i].trailing,
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _marker(bool done) => Container(
    width: 28,
    height: 28,
    decoration: BoxDecoration(
      color: done ? KColors.green700 : null,
      shape: BoxShape.circle,
      border: done ? null : Border.all(color: KColors.amberBorder, width: 2),
    ),
    child: done ? const Center(child: KIcon(KIcons.check, size: 16, color: KColors.surface)) : null,
  );
}

class StepItem {
  const StepItem({required this.title, this.subtitle, required this.done, this.trailing});
  final String title;
  final String? subtitle;
  final bool done;
  final Widget? trailing;
}
