import 'package:flutter/widgets.dart';

/// Colour tokens from the Figma file (Components frame variables).
abstract final class KColors {
  static const ink = Color(0xFF1C2B26);
  static const textMuted = Color(0xFF4F5B56);
  static const textSubtle = Color(0xFF5F6B66);
  static const surface = Color(0xFFFFFFFF);
  static const ground = Color(0xFFF6F4EE);
  static const segment = Color(0xFFE6E8E2);

  static const green700 = Color(0xFF1F5E4A); // verified by a health post (solid green)
  static const green600 = Color(0xFF2D7560);
  static const green300 = Color(0xFF8DBBA8);
  static const green200 = Color(0xFFDCEBE3);
  static const green100 = Color(0xFFCDE3D8);
  static const green50 = Color(0xFFE3EFE9); // marked by the parent (light green)

  static const border = Color(0xFFE2E5E0);
  static const borderSoft = Color(0xFFD5D9D3);
  static const borderStrong = Color(0xFFC9CFC9);
  static const neutral400 = Color(0xFF8C978F); // borders and decoration only, too light for text
  /// Placeholder and empty-value text: 5.1:1 on white, 4.7:1 on the ground colour (WCAG AA).
  static const hint = Color(0xFF66706A);

  static const orange = Color(0xFFC2410C);
  static const saffron = Color(0xFFF4B860);
  static const saffronInk = Color(0xFF3A2205);
  static const amberBg = Color(0xFFFFF7EA);
  static const amberBorder = Color(0xFFE0A04A);
  static const amberInk = Color(0xFF8A4B0F);
  static const redBg = Color(0xFFFBE4E0);
  static const redInk = Color(0xFF9F1D14);

  // Dark FCHV header stat tiles.
  static const statRed = Color(0xFFFFB4A8);
  static const statRedLabel = Color(0xFFE8D2CE);
  static const statRedBg = Color(0xFF3A1B17);
  static const statAmberLabel = Color(0xFFEADBC0);
  static const statAmberBg = Color(0xFF3A2A0E);
  static const statGreen = Color(0xFF9FD6BE);
  static const statGreenBg = Color(0xFF183D31);
}
