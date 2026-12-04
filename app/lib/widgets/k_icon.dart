import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/theme/colors.dart';

/// The 19 stroke icons exported from the Figma Components frame, plus `alert` and `clock` (v3, same
/// 24 px / 1.8 stroke style) for the status badges.
enum KIcons {
  home,
  calendar,
  users,
  user,
  bell,
  chevronLeft,
  chevronDown,
  phone,
  check,
  plus,
  mapPin,
  shieldCheck,
  chart,
  camera,
  info,
  search,
  message,
  chevronRight,
  send,
  alert,
  clock;

  String get asset {
    final snake = name.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');
    return 'assets/icons/$snake.svg';
  }
}

class KIcon extends StatelessWidget {
  const KIcon(this.icon, {super.key, this.size = 24, this.color = KColors.ink, this.semanticLabel});

  final KIcons icon;
  final double size;
  final Color color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    icon.asset,
    width: size,
    height: size,
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    semanticsLabel: semanticLabel,
    excludeFromSemantics: semanticLabel == null,
  );
}
