// Renders the launcher icon (Figma "Brand" mark) to tool/icon_1024.png.
// Run: flutter test tool/icon_test.dart --update-goldens  then  python tool/make_icons.py
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khop/core/theme/colors.dart';
import 'package:khop/widgets/k_icon.dart';

void main() {
  testWidgets('launcher icon', (tester) async {
    tester.view.physicalSize = const Size(1024, 1024);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: KColors.green700,
          child: Center(child: KIcon(KIcons.shieldCheck, size: 560, color: Colors.white)),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump();
    await expectLater(find.byType(ColoredBox), matchesGoldenFile('icon_1024.png'));
  });
}
