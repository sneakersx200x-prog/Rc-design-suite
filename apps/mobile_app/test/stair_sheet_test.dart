// The sheet's own arithmetic: what the schedule says and what the heading says
// are the same steel.
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_drawings.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_space.dart';
import 'package:flutter_test/flutter_test.dart';

StairDetail _detail(StairSpaceInput space) => StairDetailer.detail(
  spaceInput: space,
  base: const StairInput(fy: 400, fcu: 25, coverMm: 20),
  space: StairSpaceSolver.solve(space),
);

void main() {
  test('the bar schedule adds up to the steel in the heading', () {
    for (final room in const [
      StairSpaceInput(),
      StairSpaceInput(
        openingLengthMm: 4000,
        openingWidthMm: 2800,
        floorHeightMm: 4900,
      ),
    ]) {
      final d = _detail(room);
      final fromMarks = d.marks.fold<double>(0, (a, m) => a + m.massKg);
      // One rounding, printed twice: a heading that says 187 kg over a schedule
      // that totals 187.3 kg teaches a reader to distrust both.
      expect((fromMarks - d.totalMassKg).abs(), lessThan(0.05));
      expect(d.totalMassKg, greaterThan(0));
    }
  });

  test('every flight gets its own section, at its own thickness', () {
    final d = _detail(
      const StairSpaceInput(
        openingLengthMm: 4000,
        openingWidthMm: 2800,
        floorHeightMm: 4900,
      ),
    );
    expect(d.flights.length, 3);
    for (final f in d.flights) {
      final v = StairDrawing.sectionForFlight(d, f);
      expect(v.title, 'SECTION ${f.index}');
      // The section carries this flight's bars, not the worst flight's.
      expect(v.note, contains('As ${f.design.asRequired.round()} mm2/m'));
      expect(v.segs, isNotEmpty);
    }
  });

  test('the elevation names a level at every landing', () {
    final d = _detail(
      const StairSpaceInput(
        openingLengthMm: 4000,
        openingWidthMm: 2800,
        floorHeightMm: 4900,
      ),
    );
    final levels = StairDrawing.elevationView(d).texts
        .map((t) => t.text)
        .where((t) => t.startsWith('+'))
        .toList();
    // Ground, two landings and the top: four numbers on a three-flight stair.
    expect(levels, ['+0.00', '+1.69', '+3.38', '+4.90']);
  });
}
