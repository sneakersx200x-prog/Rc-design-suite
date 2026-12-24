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

  test('the thickness follows the cover, on the seeded corner column', () {
    // 640 of dowel anchorage (40 x 16) + the cover + one bar diameter of 16.
    FootingResult design(int exposure, {double fcu = 30}) => FootingsDesign(
      FootingsConfig(
        qAllow: 250,
        foundingDepth: 1.5,
        exposureClass: exposure,
        fcu: fcu,
        // The steel grade and the dead/live split are the project's too: the
        // design refuses on any one of the three, and this test is about the
        // cover.
        fy: 400,
        serviceRatio: 1.44496908375492,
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

    // 640 + 20 + 16 = 676 at class 1, f_cu 30.
    expect(design(1).thicknessMm, 676);
    // 640 + 25 + 16 = 681 at class 2.
    expect(design(2).thicknessMm, 681);
    // 640 + 30 + 16 = 686 at class 3.
    expect(design(3).thicknessMm, 686);
    // 640 + 40 + 16 = 696 at class 4, f_cu 30.
    expect(design(4).thicknessMm, 696);
    // 640 + 45 + 16 = 701 on f_cu <= 25 at class 4.
    final c4 = FootingsDesign(
      FootingsConfig(
        qAllow: 250,
        foundingDepth: 1.5,
        exposureClass: 4,
        fcu: 25,
        fy: 400,
        serviceRatio: 1.44496908375492,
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
    expect(c4.thicknessMm, 701);
  });
}
