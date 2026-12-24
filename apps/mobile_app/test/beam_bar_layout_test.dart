import 'package:astruct/bar_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

// The call worked out once, with its rows.
//
// A count without its rows is a count that may not be buildable: ten 12 mm bars
// in a 250 mm web is 184 mm of clear width, and how many stand in a row is
// decided by cl. 7-3-3-1 item ب, printed p.7-6 - max(phi, 1.5 D) clear between
// single bars - which at D = 20 mm is 30 mm, so four of them stand in a row and
// the call is two rows or a larger diameter, and the sheet has to say which.
//
// This file used to expect five, because the layout searched at a bare 25 mm
// that no clause prints. The five is kept below as arithmetic at a stated
// spacing, not as the code's limit.

void main() {
  // The demo beam's web, cover and link, as the project has them.
  const width = 250.0, cover = 25.0, link = 8.0;

  test('the clear width is the web less two covers and two link legs', () {
    final clear = beamClearWidthMm(
      widthMm: width,
      coverMm: cover,
      stirrupMm: link,
    );
    expect(clear, 184);
    // A 10 mm link leaves 4 mm less room for the bars than an 8 mm one.
    final withTen = beamClearWidthMm(
      widthMm: width,
      coverMm: cover,
      stirrupMm: 10,
    );
    expect(withTen, 180);
    expect(clear - withTen, 4);
  });

  test('at 25 mm clear a row holds five 12 mm bars: arithmetic, not the limit', () {
    expect(barsPerRow(clearMm: 184, diameterMm: 12, clearSpacingMm: 25), 5);
    expect(barsPerRow(clearMm: 184, diameterMm: 16, clearSpacingMm: 25), 5);
    expect(barsPerRow(clearMm: 184, diameterMm: 22, clearSpacingMm: 25), 4);
    // At Ø8 and Ø10 the count is the same on this web: the 4 mm does not move a
    // bar. The width still comes from the link, which is why the link is
    // settled first - a thicker link does move it, and the row follows.
    expect(barsPerRow(clearMm: 180, diameterMm: 12, clearSpacingMm: 25), 5);
    expect(barsPerRow(clearMm: 180, diameterMm: 16, clearSpacingMm: 25), 5);
    expect(barsPerRow(clearMm: 134, diameterMm: 16, clearSpacingMm: 25), 3);
  });

  test('at the 30 mm the clause asks for, the same row still holds five', () {
    // Five: 4 gaps x 30 + 5 bars x 12 = 180 <= 184. Six needs 5 x 30 + 6 x 12 =
    // 222. The row holds five at the clause's 30 mm and five at the old bare
    // 25 mm, which is why this web never showed the difference - a 300 mm web
    // does: 234 mm clear holds seven at 25 mm and six at 30.
    expect(barsPerRow(clearMm: 184, diameterMm: 12, clearSpacingMm: 30), 5);
  });

  test('the sheet diameters first: 515 mm² is three Ø16, not seven Ø10', () {
    final bottom = beamBarLayout(
      requiredMm2: 515,
      widthMm: width,
      coverMm: cover,
      sheetMm: hisBeamBottomMm,
     nominalMaxAggMm: 20, );
    expect(bottom.counted, isTrue);
    expect(bottom.count, 3);
    expect(bottom.diameterMm, 16);
    // Four, not the five this file used to expect: at D = 20 mm the clause asks
    // for 30 mm clear and 5 x 30 + 6 x 16 = 246 > 184.
    expect(bottom.perRow, 4);
    expect(bottom.requiredClearMm, 30);
    expect(bottom.actualClearMm, closeTo((184 - 3 * 16) / 2, 1e-9));
    expect(bottom.spacingOk, isTrue);
    expect(bottom.rows, 1);
    expect(bottom.escalated, isNull, reason: 'the sheet diameter was used');
    expect(bottom.label, '3Ø16');
  });

  test('720 mm² of top steel is seven Ø12 in two rows', () {
    final top = beamBarLayout(
      requiredMm2: 720,
      widthMm: width,
      coverMm: cover,
      sheetMm: hisBeamTopMm,
     nominalMaxAggMm: 20, );
    expect(top.count, 7);
    expect(top.diameterMm, 12);
    // Five to a row: 4 x 30 + 5 x 12 = 180 <= 184 mm clear.
    expect(top.perRow, 5);
    expect(top.rows, 2);
    expect(top.escalated, isNull);
  });

  // The question that started this: 7Ø12 in a 250 mm web with 25 mm cover and an
  // 8 mm link, at a 20 mm aggregate. Three numbers, and the sheet prints all
  // three: the clear width is 184 mm (the link eats 16 mm of the 200 the cover
  // leaves), a row holds four at the clause's 30 mm, and seven bars are two rows
  // of five and two. One row of seven would leave (184 - 7 x 12)/6 = 16.7 mm,
  // against the 30 mm cl. 7-3-3-1 asks for - which is why the drawing that puts
  // all seven in one row is the side that is wrong, not the engine.
  test('7Ø12 in a 250 web is two rows of five and two, at the clause spacing', () {
    final layout = beamBarLayout(
      requiredMm2: 7 * 3.141592653589793 * 12 * 12 / 4,
      widthMm: 250,
      coverMm: 25,
      sheetMm: const [12],
      nominalMaxAggMm: 20,
    );
    expect(layout.count, 7);
    expect(layout.diameterMm, 12);
    expect(layout.perRow, 5);
    expect(layout.rows, 2);
    expect(
      layout.requiredClearMm,
      30,
      reason: 'max(phi, 1.5 D) = max(12, 30) at D = 20 mm, cl. 7-3-3-1 item ب',
    );
    // The fullest row carries five, so its clear gap is (184 - 5 x 12)/4 = 31.
    expect(layout.actualClearMm, closeTo((184 - 5 * 12) / 4, 1e-9));
    expect(layout.actualClearMm, greaterThanOrEqualTo(30));
    expect(layout.spacingOk, isTrue);
    // And the one-row drawing would not pass: the row of seven is what is wrong.
    final oneRowClear = (184 - 7 * 12) / 6;
    expect(oneRowClear, closeTo(16.7, 0.05));
    expect(oneRowClear, lessThan(layout.requiredClearMm));
  });

  test(
    'the aggregate moves the row: at 10 mm it is seven, at 20 it is five',
    () {
      // max(12, 1.5 x 10) = 15 mm clear, so five stand in 184 mm; max(12, 30) = 30
      // puts four there. The aggregate is an input, and it changes the answer.
      final ten = beamBarLayout(
        requiredMm2: 7 * 3.141592653589793 * 12 * 12 / 4,
        widthMm: 250,
        coverMm: 25,
        sheetMm: const [12],
        nominalMaxAggMm: 10,
      );
      expect(ten.requiredClearMm, 15);
      expect(ten.perRow, 7);
      final twenty = beamBarLayout(
        requiredMm2: 7 * 3.141592653589793 * 12 * 12 / 4,
        widthMm: 250,
        coverMm: 25,
        sheetMm: const [12],
        nominalMaxAggMm: 20,
      );
      expect(twenty.requiredClearMm, 30);
      expect(twenty.perRow, 5);
    },
  );

  test('a call that does not fit two rows goes up a diameter and says why', () {
    // 1400 mm² in Ø12 is 13 bars: three rows of five, and a beam carries two.
    final escalated = beamBarLayout(
      requiredMm2: 1400,
      widthMm: width,
      coverMm: cover,
      sheetMm: hisBeamTopMm,
     nominalMaxAggMm: 20, );
    expect(escalated.counted, isTrue);
    expect(escalated.diameterMm, 16);
    expect(escalated.count, 7);
    expect(escalated.rows, 2);
    expect(escalated.escalated, isNotNull);
    expect(escalated.escalationNote, contains('13Ø12 needs 3 rows'));
    expect(escalated.escalationNote, contains('The call prints Ø16 instead'));
  });

  test('when nothing fits, the row says so instead of printing a number', () {
    final impossible = beamBarLayout(
      requiredMm2: 5000,
      widthMm: width,
      coverMm: cover,
      sheetMm: hisBeamTopMm,
     nominalMaxAggMm: 20, );
    expect(impossible.counted, isFalse);
    expect(impossible.label, 'NOT BUILT YET');
    expect(impossible.cannotCount, contains('can be laid out'));
  });
}
