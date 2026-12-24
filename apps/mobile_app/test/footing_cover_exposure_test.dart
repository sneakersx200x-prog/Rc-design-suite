import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/footing_engine.dart';

// Table 4-13, p 4-72 (PDF 152), read as it is printed: the cover by exposure
// class and f_cu, on the general column for beams, columns and footings, and
// never less than the largest bar in the section.
//
// The fire table is deliberately not here: a footing is buried and a fire
// rating would add 15 mm of concrete to every pad for a condition it never
// sees.
void main() {
  double cover(int exposure, {double fcu = 30, double bar = 16}) =>
      FootingsConfig(
        qAllow: 250,
        foundingDepth: 1.5,
        exposureClass: exposure,
        fcu: fcu,
        footingBarMm: bar,
        correctedCover: true,
      ).coverMm;

  test('the general column of the table, class by class', () {
    // f_cu 30 > 25: 20 / 25 / 30 / 40.
    expect(cover(1), 20);
    expect(cover(2), 25);
    expect(cover(3), 30);
    expect(cover(4), 40);
    // f_cu <= 25 is one step more: 25 / 30 / 35 / 45.
    expect(cover(1, fcu: 25), 25);
    expect(cover(2, fcu: 25), 30);
    expect(cover(3, fcu: 25), 35);
    expect(cover(4, fcu: 25), 45);
  });

  test('the cover is never less than the largest bar', () {
    // Class 1 at f_cu 30 gives 20, but a 25 mm bar needs 25.
    expect(cover(1, bar: 25), 25);
  });

  // Old: the thickness followed the cover - 676 at class 1 rising to 701 at
  // class 4 - because the dowel's 40 phi was a term in the thickness and the
  // cover sat under it. cl 6-7-1 sizes a footing and says nothing about
  // anchorage, so the thickness no longer moves with the cover: it is the
  // column's 500 mm on this footing at every class.
  //
  // What the cover moves now is the DETAIL: the depth the dowel has below the
  // column face, and therefore the tail a bent dowel needs. That is the number
  // a thicker footing used to buy, and it is the number this test now reads.
  test('the cover moves the dowel\'s tail, not the thickness', () {
    FootingResult design(int exposure, {double fcu = 30}) => FootingsDesign(
      FootingsConfig(
        qAllow: 250,
        foundingDepth: 1.5,
        exposureClass: exposure,
        fcu: fcu,
        // The project's grade and load split: the config defaults neither, and
        // without them the design refuses and there is no result to read the
        // cover off. Neither number reaches what this test reads - the
        // thickness is the column's own 500 mm and the tail is set by the
        // cover - so this fixture carries them to get a design, not to set one.
        fy: 420,
        serviceRatio: 1.4,
        correctedCover: true,
      ),
      [
        FootingInput(
          code: 'C1',
          type: FootingType.corner,
          puKN: 481.9875,
          columnBMm: 500,
          columnHMm: 500,
          mxKNm: 0,
          myKNm: 0,
          dowelCount: 8,
        ),
      ],
    ).results.single;

    // The thickness is the same at every class: 500 mm, the column's own
    // dimension, which is the clause's governing term here.
    for (final cls in [1, 2, 3, 4]) {
      expect(design(cls).thicknessMm, 500, reason: 'class $cls thickness');
    }
    // The cover still costs the dowel depth: a thicker cover leaves less room
    // below the column face, so the tail grows class by class.
    final tails = [1, 2, 3, 4].map((c) => design(c).dowelTailMm).toList();
    for (var i = 1; i < tails.length; i++) {
      expect(
        tails[i],
        greaterThan(tails[i - 1]),
        reason:
            'class ${i + 1} tail ${tails[i]} against class $i ${tails[i - 1]}'
            ' - a bigger cover leaves less depth for the same bar',
      );
    }
    // And the anchorage itself does not change with the cover: 640 mm is 40 phi
    // of the column's 16 mm bar.
    expect(design(4).anchorageMm, 640);
  });
}
