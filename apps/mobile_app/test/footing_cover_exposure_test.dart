import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/footing_engine.dart';

// Table 4-13, p 4-72 (PDF 152), read as it is printed: the cover by exposure
// class and f_cu, and never less than the largest bar in the section.
void main() {
  // Fire set to none, so the exposure table is what is being read. The fire
  // cover is its own test below.
  double cover(int exposure, {double fcu = 30, double bar = 16}) =>
      FootingsConfig(
        exposureClass: exposure,
        fcu: fcu,
        footingBarMm: bar,
        fireHours: 0,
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
    FootingResult design(int exposure, {int fire = 0, double fcu = 30}) =>
        FootingsDesign(
      FootingsConfig(exposureClass: exposure, fireHours: fire, fcu: fcu),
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
    // The fire table takes over when it is the larger: 2 h is 40 mm, so every
    // class from 1 to 3 lands on 640 + 40 + 16 = 696.
    expect(design(1, fire: 2).thicknessMm, 696);
    expect(design(2, fire: 2).thicknessMm, 696);
    // 4 h is 50 mm: 640 + 50 + 16 = 706.
    expect(design(1, fire: 4).thicknessMm, 706);

    final c4 = FootingsDesign(
      FootingsConfig(exposureClass: 4, fcu: 25, fireHours: 0),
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
