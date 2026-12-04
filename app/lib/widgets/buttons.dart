import 'package:flutter/material.dart';

import '../core/l10n_ext.dart';
import '../core/theme/colors.dart';
import '../core/theme/typography.dart';
import 'k_icon.dart';

enum KButtonVariant { primary, secondary, ghost, accent, onDark, outlineOnDark }

enum KButtonSize { large, medium }

/// Figma "Button": Large = 56 px full-width CTA, Medium = 46 px in cards.
/// Every size keeps at least a 48 dp touch target.
class KButton extends StatelessWidget {
  const KButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = KButtonVariant.primary,
    this.size = KButtonSize.large,
    this.icon,
    this.loading = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final KButtonVariant variant;
  final KButtonSize size;
  final KIcons? icon;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final large = size == KButtonSize.large;
    final (bg, fg, border) = switch (variant) {
      KButtonVariant.primary => (KColors.green700, KColors.surface, null),
      KButtonVariant.secondary => (
        Colors.transparent,
        KColors.green700,
        const BorderSide(color: KColors.green700, width: 1.5),
      ),
      KButtonVariant.ghost => (Colors.transparent, KColors.green700, null),
      KButtonVariant.accent => (KColors.orange, KColors.surface, null),
      KButtonVariant.onDark => (KColors.surface, KColors.green700, null),
      KButtonVariant.outlineOnDark => (
        Colors.transparent,
        KColors.surface,
        const BorderSide(color: KColors.green300, width: 1.5),
      ),
    };
    final disabled = onPressed == null || loading;
    final radius = BorderRadius.circular(variant == KButtonVariant.accent ? 999 : (large ? 14 : 12));
    final child = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
        else if (icon != null)
          KIcon(icon!, size: 18, color: fg),
        if (loading || icon != null) const SizedBox(width: 8),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: (large ? KText.buttonLarge : KText.buttonMedium).copyWith(color: fg),
          ),
        ),
      ],
    );
    return Semantics(
      button: true,
      enabled: !disabled,
      child: Opacity(
        opacity: disabled && !loading ? 0.45 : 1,
        child: Material(
          color: bg,
          shape: RoundedRectangleBorder(borderRadius: radius, side: border ?? BorderSide.none),
          child: InkWell(
            onTap: disabled ? null : onPressed,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: large ? 56 : 48, minWidth: 48),
              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: child),
            ),
          ),
        ),
      ),
    );
  }
}

/// Round icon-only button (back, notifications) with a 48 dp target.
///
/// v3: long-press shows [semanticLabel] as a tooltip, and [count] shows the number of unread items in a badge
/// (a plain dot when only [badge] is set).
class KIconButton extends StatelessWidget {
  const KIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    this.badge = false,
    this.count = 0,
    this.size = 48,
  });

  final KIcons icon;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final bool badge;
  final int count;
  final double size;

  @override
  Widget build(BuildContext context) {
    final label = count > 0 ? '$semanticLabel ($count)' : semanticLabel;
    final shown = count > 99 ? '${context.fmt.n(99)}+' : context.fmt.n(count);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Material(
                  color: KColors.surface,
                  shape: const CircleBorder(side: BorderSide(color: KColors.border)),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onPressed,
                    child: SizedBox(
                      width: size,
                      height: size,
                      child: Center(child: KIcon(icon, size: 22)),
                    ),
                  ),
                ),
                if (count > 0)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: KColors.orange,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: KColors.surface, width: 2),
                      ),
                      child: Text(shown, style: KText.tag.copyWith(color: KColors.surface, height: 1.1)),
                    ),
                  )
                else if (badge)
                  Positioned(
                    right: 2,
                    top: 2,
                    child: Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        color: KColors.orange,
                        shape: BoxShape.circle,
                        border: Border.all(color: KColors.surface, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
