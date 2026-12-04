import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:khop/core/theme/colors.dart';
import 'package:khop/core/theme/typography.dart';

/// WCAG 2.1 relative luminance.
double _luminance(Color c) {
  double ch(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

/// WCAG contrast ratio between two opaque colours (1 to 21).
double contrastRatio(Color a, Color b) {
  final la = _luminance(a), lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  test('contrastRatio matches known values', () {
    expect(contrastRatio(const Color(0xFF000000), const Color(0xFFFFFFFF)), closeTo(21, 0.01));
    expect(contrastRatio(const Color(0xFFFFFFFF), const Color(0xFFFFFFFF)), closeTo(1, 0.01));
  });

  // Text / background pairs the screens actually use. 4.5:1 for normal text (WCAG AA).
  final textPairs = <String, (Color, Color)>{
    'ink on ground': (KColors.ink, KColors.ground),
    'ink on surface': (KColors.ink, KColors.surface),
    'muted on ground': (KColors.textMuted, KColors.ground),
    'muted on surface': (KColors.textMuted, KColors.surface),
    'subtle on ground': (KColors.textSubtle, KColors.ground),
    'subtle on surface': (KColors.textSubtle, KColors.surface),
    'hint on surface': (KColors.hint, KColors.surface),
    'hint on ground': (KColors.hint, KColors.ground),
    'green700 on surface': (KColors.green700, KColors.surface),
    'green700 on green50': (KColors.green700, KColors.green50),
    'surface on green700': (KColors.surface, KColors.green700),
    'green200 on green700': (KColors.green200, KColors.green700),
    'green100 on green700': (KColors.green100, KColors.green700),
    'saffronInk on saffron': (KColors.saffronInk, KColors.saffron),
    'amberInk on amberBg': (KColors.amberInk, KColors.amberBg),
    'redInk on redBg': (KColors.redInk, KColors.redBg),
    'redInk on surface': (KColors.redInk, KColors.surface),
    'surface on orange': (KColors.surface, KColors.orange),
    'surface on ink': (KColors.surface, KColors.ink),
    'muted on segment': (KColors.textMuted, KColors.segment),
    // Stat tiles (v3): number and label on light tints.
    'ink on redBg': (KColors.ink, KColors.redBg),
    'ink on amberBg': (KColors.ink, KColors.amberBg),
    'ink on green50': (KColors.ink, KColors.green50),
  };
  for (final e in textPairs.entries) {
    test('text contrast ≥ 4.5:1 — ${e.key}', () {
      final r = contrastRatio(e.value.$1, e.value.$2);
      expect(r, greaterThanOrEqualTo(4.5), reason: '${e.key} is ${r.toStringAsFixed(2)}:1');
    });
  }

  // Icons and large text: 3:1.
  final iconPairs = <String, (Color, Color)>{
    'green700 icon on ground': (KColors.green700, KColors.ground),
    'textSubtle icon on surface': (KColors.textSubtle, KColors.surface),
    'orange badge on surface': (KColors.orange, KColors.surface),
  };
  for (final e in iconPairs.entries) {
    test('icon contrast ≥ 3:1 — ${e.key}', () {
      expect(contrastRatio(e.value.$1, e.value.$2), greaterThanOrEqualTo(3));
    });
  }

  test('no text style is smaller than 13 sp', () {
    for (final s in KText.all) {
      expect(s.fontSize, greaterThanOrEqualTo(KText.minSize));
    }
  });

  test('body, label and caption text has line height ≥ 1.4 (Devanagari matras)', () {
    for (final s in KText.bodyStyles) {
      expect(s.height, greaterThanOrEqualTo(KText.minBodyHeight), reason: '${s.fontSize}sp ${s.fontWeight}');
    }
  });
}
