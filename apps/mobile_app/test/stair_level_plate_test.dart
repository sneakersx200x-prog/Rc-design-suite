// The level plate prints a level and a rise, and checks rise against rise.
//
// It used to read one absolute level out of the note and subtract the stair's
// rise from it, so a stair rising 3001 mm between two levels 3001 mm apart
// printed «STAIR RISE 3001 mm DOES NOT REACH LEVEL 19334 mm - 16333 mm SHORT»
// in red. A rise is not a level.

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/dxf/stair_sheet.dart';
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_space.dart';

StairDetail _detail() {
  const si = StairSpaceInput(stairWidthMm: 1200);
  return StairDetailer.detail(
    spaceInput: si,
    base: const StairInput(fy: 400, fcu: 30, coverMm: 25),
    space: StairSpaceSolver.solve(si),
  );
}

String _sheet({double? base, double? top}) => stairSheetDxf(
  projectName: 'level',
  levelNote: 'typical floor',
  baseLevelMm: base,
  topLevelMm: top,
  date: DateTime(2026, 12, 26),
  detail: _detail(),
).toDxf();

void main() {
  test('a stair that arrives is not called short', () {
    final d = _detail();
    final rise =
        d.space.totalRisers * (d.space.riseFromRisers / d.space.totalRisers);
    final text = _sheet(base: 16334, top: 16334 + rise);
    expect(
      text.contains('DOES NOT REACH'),
      isFalse,
      reason: 'rise against rise: ${rise.round()} mm over ${rise.round()} mm',
    );
  });

  test('and one that does not arrive says by how much, in levels and in rise', () {
    final d = _detail();
    final rise =
        d.space.totalRisers * (d.space.riseFromRisers / d.space.totalRisers);
    final text = _sheet(base: 16334, top: 16334 + rise + 120);
    expect(text.contains('DOES NOT REACH'), isTrue);
    expect(text.contains('SHORT'), isTrue);
    // Both numbers the plate is comparing are on the line: the base level, the
    // rise the levels ask for, and the level it arrives at.
    expect(text.contains('16.334 m'), isTrue);
    expect(text.contains('3.120 m'), isTrue);
  });

  test(
    'with no levels given it prints the note it was handed, not a guess',
    () {
      final text = _sheet();
      expect(text.contains('typical floor'), isTrue);
      expect(text.contains('DOES NOT REACH'), isFalse);
    },
  );
}
