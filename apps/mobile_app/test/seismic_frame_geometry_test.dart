import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/seismic_frame_geometry.dart';

// cl 6-8-2-1-1, printed p.6-81: the beam width may not exceed the **lesser of**
// (column width + beam depth) and (twice the column width). The two limits are
// bullets under «الأقل من», which is what the join on the page says.

void main() {
  test('the lesser of the two governs, and it is named', () {
    // 400 column, 600 deep beam: sum = 1000, twice = 800 -> 800 governs.
    final r = seismicFrameWidth(
      beamWidthMm: 700,
      beamDepthMm: 600,
      columnWidthMm: 400,
      alongX: true,
    );
    expect(r.limitMm, 800);
    expect(r.governingTerm, contains('ضعف'));
    expect(r.ok, isTrue);
  });

  test('the sum governs on a deep beam', () {
    // 300 column, 900 deep beam: sum = 1200, twice = 600 -> 600 governs.
    final r = seismicFrameWidth(
      beamWidthMm: 550,
      beamDepthMm: 900,
      columnWidthMm: 300,
      alongX: true,
    );
    expect(r.limitMm, 600);
    expect(r.ok, isTrue);

    // 400 column, 1200 deep beam: sum = 1600, twice = 800 -> 800 governs.
    final r2 = seismicFrameWidth(
      beamWidthMm: 700,
      beamDepthMm: 1200,
      columnWidthMm: 400,
      alongX: false,
    );
    expect(r2.limitMm, 800);
  });

  test('a beam wider than the limit is refused, not warned', () {
    final r = seismicFrameWidth(
      beamWidthMm: 900,
      beamDepthMm: 600,
      columnWidthMm: 400,
      alongX: true,
    );
    expect(r.ok, isFalse);
    expect(r.note, contains('6-8-2-1-1'));
    expect(r.note, contains('برّه'));
  });

  test('the row says which column dimension it used', () {
    final r = seismicFrameWidth(
      beamWidthMm: 500,
      beamDepthMm: 600,
      columnWidthMm: 400,
      alongX: true,
    );
    expect(r.note, contains('العمودي على محور الكمرة'));
    expect(r.note, contains('محور X'));
  });

  test('a missing dimension gives no limit at all', () {
    final r = seismicFrameWidth(
      beamWidthMm: 500,
      beamDepthMm: 0,
      columnWidthMm: 400,
      alongX: true,
    );
    expect(r.limitMm, 0);
    expect(r.note, contains('not held'));
  });

  test('condition (أ) is recorded as not checkable, never as a pass', () {
    expect(seismicFrameOffsetNotRepresented, contains('6-8-2-1-1'));
    expect(seismicFrameOffsetNotRepresented, contains('مش بالفحص'));
    expect(seismicFrameOffsetNotRepresented, isNot(contains('مقبول')));
  });
}
