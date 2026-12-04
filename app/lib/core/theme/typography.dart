import 'package:flutter/widgets.dart';

import 'colors.dart';

/// Text styles from the Figma file. All use the Mukta typeface (Latin + Devanagari).
///
/// Readability rules (v3): nothing smaller than 13 sp, and a line height of at least 1.4 on body, label and
/// caption text so Devanagari matras (ि, ी, ु, ू, े, ै) are not clipped. Headings use 1.3–1.35 because they
/// are short and set bold; the display style is only used for the Latin/Devanagari logo word.
abstract final class KText {
  static const _f = 'Mukta';

  static TextStyle _s(double size, FontWeight w, double height, {Color color = KColors.ink, double ls = 0}) =>
      TextStyle(fontFamily: _f, fontSize: size, fontWeight: w, height: height, color: color, letterSpacing: ls);

  /// Smallest font size allowed anywhere in the app.
  static const minSize = 13.0;

  /// Smallest line height for body, label and caption text.
  static const minBodyHeight = 1.4;

  static final displayXL = _s(52, FontWeight.w800, 1.0);
  static final h1 = _s(26, FontWeight.w800, 1.3);
  static final h2 = _s(24, FontWeight.w700, 1.3);
  static final h3 = _s(22, FontWeight.w700, 1.3);
  static final h4 = _s(18, FontWeight.w700, 1.35);
  static final stat = _s(26, FontWeight.w800, 1.2);

  static final bodyLarge = _s(17, FontWeight.w400, 1.4);
  static final bodyLargeBold = _s(17, FontWeight.w700, 1.4);
  static final bodyMedium = _s(16, FontWeight.w400, 1.45);
  static final bodyMediumSemibold = _s(16, FontWeight.w600, 1.4);
  static final bodyMediumBold = _s(16, FontWeight.w700, 1.4);
  static final bodySmall = _s(15, FontWeight.w400, 1.45, color: KColors.textMuted);
  static final caption = _s(14, FontWeight.w400, 1.4, color: KColors.textMuted);
  static final captionSmall = _s(13, FontWeight.w400, 1.4, color: KColors.textSubtle);

  static final buttonLarge = _s(18, FontWeight.w700, 1.4);
  static final buttonMedium = _s(15, FontWeight.w700, 1.4);
  static final labelMedium = _s(15, FontWeight.w600, 1.4);
  static final labelMediumBold = _s(15, FontWeight.w700, 1.4);
  static final labelSmall = _s(14, FontWeight.w600, 1.4);
  static final tag = _s(13, FontWeight.w700, 1.4);
  // Figma letter spacing 6% of 13px.
  static final overline = _s(13, FontWeight.w700, 1.4, color: KColors.textMuted, ls: 0.78);
  static final nav = _s(13, FontWeight.w600, 1.4, color: KColors.textSubtle);
  static final navActive = _s(13, FontWeight.w700, 1.4, color: KColors.green700);

  /// Every style above that holds body, label or caption text (checked by test/theme_test.dart).
  static List<TextStyle> get bodyStyles => [
    bodyLarge, bodyLargeBold, bodyMedium, bodyMediumSemibold, bodyMediumBold, bodySmall, caption, captionSmall,
    buttonLarge, buttonMedium, labelMedium, labelMediumBold, labelSmall, tag, overline, nav, navActive,
  ];

  /// Every style in the theme.
  static List<TextStyle> get all => [displayXL, h1, h2, h3, h4, stat, ...bodyStyles];
}
