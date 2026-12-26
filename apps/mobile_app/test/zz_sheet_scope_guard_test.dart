// A sheet with no SheetScope must fail loudly, not draw white on white.
//
// SheetPalette.of reads a SheetScope, not the Material theme, and falls back to
// the dark palette when there is none. On a light page that fallback paints
// near-white ink into a white card: both are there, nothing is readable, and a
// golden of it passes because a golden does not know what it should look like.
// This test is the alarm that was missing.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_theme.dart';
import 'package:astruct/design/tokens.dart';

void main() {
  testWidgets('a sheet outside a SheetScope throws instead of going pale', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(Brightness.light),
        home: Builder(
          builder: (context) {
            // Reading the palette is what a sheet does first.
            final p = SheetPalette.of(context);
            return ColoredBox(color: p.ground, child: const SizedBox.expand());
          },
        ),
      ),
    );

    final error = tester.takeException();
    expect(
      error,
      isNotNull,
      reason:
          'a sheet with no SheetScope drew silently; the palette came from '
          'the dark fallback and the page said nothing',
    );
    expect(error.toString(), contains('SheetScope'));
  });

  testWidgets('a sheet inside a SheetScope draws that palette', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(Brightness.light),
        home: SheetScope(
          palette: SheetPalette.light,
          child: Builder(
            builder: (context) => ColoredBox(
              color: SheetPalette.of(context).ground,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
