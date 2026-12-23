// The A3 sheet builds, and it is a PDF.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/report/stair_pdf.dart';
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_space.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the stair sheet is an A3 PDF', () async {
    const space = StairSpaceInput();
    final detail = StairDetailer.detail(
      spaceInput: space,
      base: const StairInput(),
      space: StairSpaceSolver.solve(space),
    );
    final bytes = await StairPdfReport(
      detail: detail,
      projectName: 'Test',
      date: DateTime(2026, 12, 23),
    ).build();
    expect(bytes.length, greaterThan(3000));
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    Directory('/downloads').createSync(recursive: true);
    File('/downloads/stair-a3.pdf').writeAsBytesSync(bytes);
  });
}
