// The drawing and the schedule must say the same number. A bar count that the
// section works out for itself is a count that can drift from the table beside
// it, and the bender reads the section.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/report/stair_pdf.dart';
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_drawings.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_space.dart';
import 'package:astruct/report/doc_l10n.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every section names the bar count the schedule counts', () {
    const room = StairSpaceInput(
      openingLengthMm: 4000,
      openingWidthMm: 2800,
      floorHeightMm: 4900,
    );
    final d = StairDetailer.detail(
      spaceInput: room,
      base: const StairInput(fy: 400, fcu: 25, coverMm: 20),
      space: StairSpaceSolver.solve(room),
    );
    final s1 = d.marks.firstWhere((m) => m.mark == 'S1');
    final perFlight = (s1.count / d.flights.length).round();

    for (final fl in d.flights) {
      final v = StairDrawing.sectionForFlight(d, fl);
      final labels = v.texts.map((t) => t.text).join(' | ');
      expect(
        labels,
        contains('S1 $perFlight phi'),
        reason:
            'flight ${fl.index}: the schedule orders $perFlight bars per '
            'flight (${s1.count} over ${d.flights.length} flights) and the '
            'section must say the same. It says: $labels',
      );
      expect(
        labels,
        contains('As ${fl.design.asRequired.round()}'),
        reason:
            'flight ${fl.index}: the section must print the area the '
            'engine asked for',
      );
    }
  });

  test('the cell notes and the section label agree on the count', () {
    const room = StairSpaceInput(
      openingLengthMm: 4000,
      openingWidthMm: 2800,
      floorHeightMm: 4900,
    );
    final d = StairDetailer.detail(
      spaceInput: room,
      base: const StairInput(fy: 400, fcu: 25, coverMm: 20),
      space: StairSpaceSolver.solve(room),
    );
    final s1 = d.marks.firstWhere((m) => m.mark == 'S1');
    final perFlight = (s1.count / d.flights.length).round();
    final report = StairPdfReport(
      lang: DocLang.english,
      detail: d,
      projectName: 'Test',
      date: DateTime(2026, 12, 23),
    );
    for (final fl in d.flights) {
      expect(
        report.barsInFlightForTest(fl),
        '$perFlight phi${s1.diameterMm.round()}',
        reason: 'the cell note for flight ${fl.index}',
      );
    }
  });
}
