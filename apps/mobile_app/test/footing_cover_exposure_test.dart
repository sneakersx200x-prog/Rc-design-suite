import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/footing_engine.dart';

// Table 4-13, p 4-72 (PDF 152), read as it is printed: the cover by exposure
// class and f_cu, and never less than the largest bar in the section.
void main() {
  double cover(int exposure, {double fcu = 30, double bar = 16}) =>
      FootingsConfig(exposureClass: exposure, fcu: fcu, footingBarMm: bar)
          .coverMm;

  test('the table, class by class', () {
    expect(cover(1), 20);
    expect(cover(2), 20); // fcu 30 > 25
    expect(cover(3), 25);
    expect(cover(4), 35);
    // The f_cu <= 25 column.
    expect(cover(2, fcu: 25), 25);
    expect(cover(3, fcu: 25), 30);
    expect(cover(4, fcu: 25), 40);
  });

  test('the cover is never less than the largest bar', () {
    // Class 1 gives 20, but a 25 mm bar needs 25.
    expect(cover(1, bar: 25), 25);
  });

  test('the thickness follows the cover, on the seeded corner column', () {
    // 640 of dowel anchorage (40 x 16) + the cover + one bar diameter of 16.
    FootingResult design(int exposure) => FootingsDesign(
      FootingsConfig(exposureClass: exposure),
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

    // 640 + 20 + 16 = 676, the number main asked for.
    expect(design(1).thicknessMm, 676);
    // 640 + 40 + 16 = 696 on f_cu <= 25 at class 4, the other number asked for.
    final c4 = FootingsDesign(
      FootingsConfig(exposureClass: 4, fcu: 25),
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
    expect(c4.thicknessMm, 696);
  });
}
