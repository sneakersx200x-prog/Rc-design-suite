// The A3 sheet builds, and it is a PDF: two flights and three.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/report/stair_pdf.dart';
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_space.dart';
import 'package:astruct/report/doc_l10n.dart';

StairDetail _detail(StairSpaceInput space) => StairDetailer.detail(
  spaceInput: space,
  base: const StairInput(fy: 400, fcu: 25, coverMm: 20),
  space: StairSpaceSolver.solve(space),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the two-flight stair sheet is an A3 PDF', () async {
    final d = _detail(const StairSpaceInput());
    final bytes = await StairPdfReport(
      lang: DocLang.english,
      detail: d,
      projectName: 'Test',
      date: DateTime(2026, 12, 23),
    ).build();
    expect(bytes.length, greaterThan(3000));
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    // A temporary folder, not the attachments folder: the build server has no
    // /downloads, and a test that writes there fails on the machine that
    // matters.
    final tmp = Directory.systemTemp.createTempSync('stair-pdf');
    addTearDown(() => tmp.deleteSync(recursive: true));
    File('${tmp.path}/stair-a3.pdf').writeAsBytesSync(bytes);
  });

  test(
    'the three-flight sheet builds, and the clearance is a number',
    () async {
      const room = StairSpaceInput(
        openingLengthMm: 4000,
        openingWidthMm: 2800,
        floorHeightMm: 4900,
      );
      final d = _detail(room);
      expect(d.space.flights, 3);
      // The clear height between flight 3 and flight 1 under it.
      expect(d.clearanceMm, greaterThan(2100));
      final check = d.checks.firstWhere((c) => c.name.contains('stacked'));
      expect(check.passes, isTrue);
      final bytes = await StairPdfReport(
        lang: DocLang.english,
        detail: d,
        projectName: 'Three flights',
        date: DateTime(2026, 12, 23),
      ).build();
      expect(bytes.length, greaterThan(3000));
      final tmp = Directory.systemTemp.createTempSync('stair-pdf3');
      addTearDown(() => tmp.deleteSync(recursive: true));
      File('${tmp.path}/stair-3flight.pdf').writeAsBytesSync(bytes);
    },
  );
}
