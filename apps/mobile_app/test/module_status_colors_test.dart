import 'package:astruct/design/module_done_mark.dart';
import 'package:astruct/design/module_state.dart';
import 'package:astruct/design/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_frame.dart';

void main() {
  testWidgets('the bundled state registry distinguishes built and partial', (
    tester,
  ) async {
    await tester.runAsync(loadModuleStates);
    expect(moduleStateOf('beams'), ModuleState.built);
    expect(moduleStateOf('tools'), ModuleState.inProgress);
    expect(moduleStateOf('unlisted'), ModuleState.inProgress);
  });

  for (final brightness in Brightness.values) {
    testWidgets('all three marks are legible on ${brightness.name}', (
      tester,
    ) async {
      await tester.pumpWidget(
        appFrame(
          Scaffold(
            body: Row(
              children: [
                for (final state in ModuleState.values)
                  ModuleDoneMark(state: state),
              ],
            ),
          ),
          brightness: brightness,
          language: 'en',
        ),
      );
      BoxDecoration mark(String label) =>
          tester
                  .widget<Container>(
                    find.descendant(
                      of: find.bySemanticsLabel(label),
                      matching: find.byType(Container),
                    ),
                  )
                  .decoration!
              as BoxDecoration;
      final p = brightness == Brightness.light
          ? SheetPalette.light
          : SheetPalette.dark;
      final amber = (mark('PARTIAL').border! as Border).top.color;
      expect(amber, p.review);
      expect(mark('PARTIAL').color, isNull);
      final green = mark('COMPLETE').color!;
      final red = mark('Not started').color!;
      expect(green.g, greaterThan(green.r));
      expect(red.r, greaterThan(red.g));
      for (final ink in [amber, green, red]) {
        final a = ink.computeLuminance(), b = p.card.computeLuminance();
        final contrast = a > b
            ? (a + 0.05) / (b + 0.05)
            : (b + 0.05) / (a + 0.05);
        expect(contrast, greaterThanOrEqualTo(3));
      }
    });
  }
}
