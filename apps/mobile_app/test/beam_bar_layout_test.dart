import 'package:astruct/bar_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

// The call worked out once, with its rows.
//
// A count without its rows is a count that may not be buildable: ten 12 mm bars
// in a 250 mm web is 184 mm of clear width and one row holds five, so the call
// is two rows or a larger diameter, and the sheet has to say which.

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

  test('a row holds four 12 mm or three 16 mm bars in 184 mm', () {
    // This test used to say five and five, on a flat 25 mm clear between bars.
    // The clause has no flat 25 mm: cl 7-3-3-1 asks for max(bar diameter, 1.5 x
    // the nominal maximum aggregate), which at a 20 mm aggregate is 30 mm for
    // both Ø12 and Ø16. Only the Ø16 count moves: 184 mm holds four Ø16
    // ((4-1)x30 + 4x16 = 154) and not the five the flat 25 mm allowed
    // ((5-1)x25 + 5x16 = 180, which is 4 mm short of the bar the fifth needs).
    // Ø12 still holds five at 30 mm ((5-1)x30 + 5x12 = 180), so the count that
    // was wrong is the one where the aggregate, not the bar, sets the spacing.
    const agg = 20.0;
    expect(barsPerRow(clearMm: 184, diameterMm: 12, nominalMaxAggMm: agg), 5);
    expect(barsPerRow(clearMm: 184, diameterMm: 16, nominalMaxAggMm: agg), 4);
    expect(barsPerRow(clearMm: 184, diameterMm: 22, nominalMaxAggMm: agg), 4);
    // At Ø8 and Ø10 the count is the same on this web: the 4 mm does not move a
    // bar. The width still comes from the link, which is why the link is
    // settled first - a thicker link does move it, and the row follows.
    expect(barsPerRow(clearMm: 180, diameterMm: 12, nominalMaxAggMm: agg), 5);
    expect(barsPerRow(clearMm: 180, diameterMm: 16, nominalMaxAggMm: agg), 4);
    expect(barsPerRow(clearMm: 134, diameterMm: 16, nominalMaxAggMm: agg), 3);
    // A row that cannot be counted is not a row: with no aggregate there is no
    // clear spacing, and zero is the honest answer rather than a 25 mm guess.
    expect(barsPerRow(clearMm: 184, diameterMm: 16, nominalMaxAggMm: 0), 0);
  });

  test('the sheet diameters first: 515 mm² is three Ø16, not seven Ø10', () {
    final bottom = beamBarLayout(
      nominalMaxAggMm: 20,
      requiredMm2: 515,
      widthMm: width,
      coverMm: cover,
      sheetMm: hisBeamBottomMm,
    );
    expect(bottom.counted, isTrue);
    expect(bottom.count, 3);
    expect(bottom.diameterMm, 16);
    // Four Ø16 stand in 184 mm at the clause's 30 mm, not five: the fifth
    // needs 4x30 + 5x16 = 200 mm.
    expect(bottom.perRow, 4);
    expect(bottom.rows, 1);
    expect(bottom.escalated, isNull, reason: 'the sheet diameter was used');
    expect(bottom.label, '3Ø16');
  });

  test('720 mm² of top steel is seven Ø12 in two rows', () {
    final top = beamBarLayout(
      nominalMaxAggMm: 20,
      requiredMm2: 720,
      widthMm: width,
      coverMm: cover,
      sheetMm: hisBeamTopMm,
    );
    expect(top.count, 7);
    expect(top.diameterMm, 12);
    expect(top.perRow, 5);
    expect(top.rows, 2);
    expect(top.escalated, isNull);
  });

  test('a call that does not fit two rows goes up a diameter and says why', () {
    // 1400 mm² in Ø12 is 13 bars: three rows of five, and a beam carries two.
    final escalated = beamBarLayout(
      nominalMaxAggMm: 20,
      requiredMm2: 1400,
      widthMm: width,
      coverMm: cover,
      sheetMm: hisBeamTopMm,
    );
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
      nominalMaxAggMm: 20,
      requiredMm2: 5000,
      widthMm: width,
      coverMm: cover,
      sheetMm: hisBeamTopMm,
    );
    expect(impossible.counted, isFalse);
    expect(impossible.label, 'NOT BUILT YET');
    expect(impossible.cannotCount, contains('can be laid out'));
  });
}
