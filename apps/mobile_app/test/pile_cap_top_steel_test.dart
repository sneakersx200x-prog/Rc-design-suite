// The top mat is the clause's area, not a defaulted bar.
//
// `topBarMm` was a default of 16 mm, so the top steel was a requirement standing
// in for a value nobody computed. cl. 6-7-2-2-6 asks 0.10% of the gross section
// each way for shrinkage and temperature steel; the bar is now chosen to provide
// it, and an engineer's own diameter still wins when one is given.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/pile_cap_engine.dart';

void main() {
  test('the default input has no top bar diameter', () {
    expect(
      const PileCapInput(fcu: 30, fy: 400, maxAggregateMm: 20).topBarMm,
      isNull,
    );
  });

  test('the bar is chosen to provide 0.10% of the section', () {
    // 800 mm thick: 0.10% is 800 mm2/m. phi16 at 250 mm provides 804, so phi16
    // is the smallest bar that can and the spacing follows from it.
    final d = PileCapDesign.tryFrom(
      const PileCapInput(
        fcu: 30,
        fy: 400,
        thicknessMm: 800,
        maxAggregateMm: 20,
      ),
    )!;
    expect(d.asTopPerMetre, closeTo(800, 1e-9));
    expect(d.topBarMmChosen, 16);
    expect(d.topSpacingMm, closeTo(250, 1e-9));
  });

  test('a thick cap still gets the smallest bar that can carry the area', () {
    // 1400 mm thick: 1400 mm2/m. phi16 at 100 mm provides 2010, so phi16 is
    // still enough and the spacing tightens to 125. The chooser must test what
    // the bar can provide, not what it provides at 250 mm.
    final d = PileCapDesign.tryFrom(
      const PileCapInput(
        fcu: 30,
        fy: 400,
        thicknessMm: 1400,
        maxAggregateMm: 20,
      ),
    )!;
    expect(d.asTopPerMetre, closeTo(1400, 1e-9));
    expect(d.topBarMmChosen, 16);
    expect(d.topSpacingMm, closeTo(125, 1e-9));
  });

  test('an engineer\'s own diameter wins over the chosen one', () {
    final d = PileCapDesign.tryFrom(
      const PileCapInput(
        fcu: 30,
        fy: 400,
        thicknessMm: 800,
        topBarMm: 20,
        maxAggregateMm: 20,
      ),
    )!;
    expect(d.topBarMmChosen, 20);
  });

  test('the top steel quantity follows the chosen bar', () {
    final chosen = PileCapDesign.tryFrom(
      const PileCapInput(
        fcu: 30,
        fy: 400,
        thicknessMm: 800,
        maxAggregateMm: 20,
      ),
    )!;
    final given = PileCapDesign.tryFrom(
      const PileCapInput(
        fcu: 30,
        fy: 400,
        thicknessMm: 800,
        topBarMm: 25,
        maxAggregateMm: 20,
      ),
    )!;
    expect(given.steelTopKg, greaterThan(chosen.steelTopKg));
  });
}
