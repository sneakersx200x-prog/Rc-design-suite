@Tags(['golden'])
library;

// Quarantined: a pixel comparison that depends on the machine that
// draws it. passes on this machine and failed on the CI runner in the same
// run, so the measurement is not the drawing's alone - the same way the rest of
// this repository's image goldens do (see dart_test.yaml). It is not
// deleted and not skipped for good: run it by hand with
//   flutter test --tags golden --run-skipped test/stair_sheet_pixels_test.dart

// No view may draw outside its own cell.
//
// This was skipped over 2662 dark pixels, and the pixels were never the
// drawing: the painter recorded its cells in its own coordinates, ten points in
// from the page corner, and the check read them as page coordinates. What it
// counted was the right-hand frame line of the three section cells plus the
// sheet's own caption under them - 2662 pixels of a ten-point offset, and the
// count moved by one between two machines, because it was measuring
// antialiasing and not a leak. stair_pdf.dart records page coordinates now
// (kSheetMargin) and this sheet has no ink outside a cell.
//
// What this does NOT prove: that the clip is doing the work. Dropping
// clipPath() from _view leaves this sheet at zero as well - every view scales
// itself to fit its cell, so on these numbers nothing wants to leave. The clip
// stays as the guard for the view that does; proving it needs an input whose
// ink overflows, and none of the six openings tried produces one.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/report/stair_pdf.dart';
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_space.dart';
import 'package:astruct/report/doc_l10n.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('nothing is drawn outside a view cell', () async {
    final d = StairDetailer.detail(
      spaceInput: const StairSpaceInput(
        openingLengthMm: 4000,
        openingWidthMm: 2800,
        floorHeightMm: 4900,
      ),
      base: const StairInput(fy: 400, fcu: 25, coverMm: 20),
      space: StairSpaceSolver.solve(
        const StairSpaceInput(
          openingLengthMm: 4000,
          openingWidthMm: 2800,
          floorHeightMm: 4900,
        ),
      ),
    );
    final bytes = await StairPdfReport(
      lang: DocLang.english,
      detail: d,
      projectName: 'Test',
      date: DateTime(2026, 12, 23),
    ).build();
    Directory('/downloads').createSync(recursive: true);
    File('/downloads/stair-cells.pdf').writeAsBytesSync(bytes);
    File('/downloads/stair-cells.json').writeAsStringSync(
      jsonEncode({'cells': lastCellRects, 'area': lastDrawingArea}),
    );

    expect(
      lastCellRects.length,
      greaterThanOrEqualTo(6),
      reason: 'every view reports its cell',
    );

    final hasPoppler = Process.runSync('which', ['pdftoppm']).exitCode == 0;
    if (!hasPoppler) {
      markTestSkipped('pdftoppm is not installed: the pixel check did not run');
      return;
    }
    final r = Process.runSync('python3', [
      'tool/check_sheet_cells.py',
      '/downloads/stair-cells.pdf',
      '/downloads/stair-cells.json',
      '200',
    ]);
    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
  });
}
