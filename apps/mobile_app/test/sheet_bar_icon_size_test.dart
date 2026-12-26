import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/footing_screen.dart';
import 'package:astruct/design/sheet_scaffold.dart';

import 'app_frame.dart';
import 'full_project_fixture.dart';

/// One bar, one icon size.
///
/// The bar reads as a single row of controls, so the controls have to measure
/// the same. A screen that passes a 20 beside a 16 makes the row look assembled
/// from two parts, and nobody notices until the screenshot is beside the
/// reference. This holds every icon in [SheetBarActions] to one size.
void main() {
  testWidgets('every control in the bar draws at one size', (t) async {
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    installFullProject(name: 'فيلا المعادي');
    addTearDown(clearFullProject);

    await t.pumpWidget(
      appFrame(
        const FootingScreen(),
        brightness: Brightness.dark,
        language: 'ar',
      ),
    );
    await t.pump(const Duration(milliseconds: 700));
    // Not this test's subject: at 360 dp in Arabic the bottom bar overflows by
    // 11 px on every screen, on this tree and on the one before the bar moved
    // (bar-base.png), so it is taken and left to its own row.
    expect(t.takeException(), isA<FlutterError>());

    final icons = find.descendant(
      of: find.byType(SheetBarActions),
      matching: find.byType(Icon),
    );
    expect(icons, findsWidgets, reason: 'the bar drew no icons at all');
    final sizes = <double>{};
    for (final element in icons.evaluate()) {
      final icon = element.widget as Icon;
      sizes.add(icon.size ?? 0);
    }
    expect(sizes.length, 1, reason: 'the bar mixes icon sizes: $sizes');
    expect(sizes.single, 16, reason: 'the bar icons are not the agreed 16');
  });
}
