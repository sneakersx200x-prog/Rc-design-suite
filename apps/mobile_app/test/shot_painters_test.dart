@Tags(['golden'])
library;

// The workbook painters, rendered so the ink they draw in is reviewed as a
// picture and not only as a constant.
//
//   flutter test test/shot_painters_test.dart --update-goldens
//
// These painters sit behind the influence views. They used to draw with the
// workbook's own colours - a gold bar, a dark gold link, a brown concrete - in a
// screen whose sheet is black. They draw in the app's ink now, and this is where
// that is looked at.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/design/tokens.dart' show SheetPalette;
import 'package:astruct/painters.dart';

const _key = ValueKey('shot');

Widget _sheet(CustomPainter painter, {double w = 340, double h = 200}) {
  // The ground comes from the sheet palette the app draws on, never from a
  // literal here: a test that types its own background is testing a background
  // the user will never see.
  final ground = SheetPalette.dark.ground;
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildAstructTheme(Brightness.dark),
    home: Scaffold(
      backgroundColor: ground,
      body: Center(
        child: RepaintBoundary(
          key: _key,
          child: Container(
            width: w,
            height: h,
            color: ground,
            child: CustomPaint(painter: painter, size: Size(w, h)),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('the beam section in the app ink', (tester) async {
    tester.view.physicalSize = const Size(1080, 720);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _sheet(const BeamSectionPainter(widthMm: 250, depthMm: 500)),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byKey(_key),
      matchesGoldenFile('goldens/shot_painter_beam_section.png'),
    );
  });

  testWidgets('the column section in the app ink', (tester) async {
    tester.view.physicalSize = const Size(1080, 720);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_sheet(const ColumnSectionPainter()));
    await tester.pumpAndSettle();

    await expectLater(
      find.byKey(_key),
      matchesGoldenFile('goldens/shot_painter_column_section.png'),
    );
  });
}
