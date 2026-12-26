import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/beam_design.dart';
import 'package:astruct/beam_line_screen.dart';
import 'package:astruct/continuous_beam.dart';
import 'package:astruct/crack_width.dart';

// The crack row divides the design's steel by one bar's area to print how many
// bars it is. A bar of no diameter has no area, and the division used to reach
// Infinity and then Infinity.round(), which throws UnsupportedError - a message
// that says nothing about the field that caused it, on a screen where every
// other refusal names its field.
//
// The same edit replaced the written-out pi with math.pi. That is a no-op for
// every count the row can print, and the first test below is what makes the
// claim checkable rather than assumed: the two constants are compared directly,
// and the count is required to be the one the old constant gave.

BeamDesign _design(BeamDesignInputs inp) {
  final result = ContinuousBeam([BeamSpan(lengthM: 6.0, wKnm: 40)]).solve();
  // A service moment, because the row refuses to count bars without one:
  // the crack check is a service check and there is nothing to check on a
  // line that has no service moment yet.
  return designBeamLine(result, inp, serviceMomentKNm: 80);
}

void main() {
  const base = BeamDesignInputs(
    fcu: 30,
    fy: 400,
    widthMm: 250,
    flangeWidthMm: 650,
    maxDepthMm: 700,
    section: ExposureSection.first,
  );

  test('a bottom bar of zero diameter is refused by name, not by Infinity', () {
    final design = _design(base);
    final zero = BeamDesignInputs(
      fcu: 30,
      fy: 400,
      widthMm: 250,
      flangeWidthMm: 650,
      maxDepthMm: 700,
      bottomBarMm: 0,
      elementLabel: 'B7',
      section: ExposureSection.first,
    );
    final row = beamCrackRow(design, zero);
    expect(row, contains('B7'));
    expect(row, contains('bottom bar diameter is zero'));
    // The refusal is a sentence about the field, and it is a REVIEW row like
    // every other refusal on this card.
    expect(row, startsWith('REVIEW'));
    // Nothing about Infinity or a raw exception type reaches the screen.
    expect(row, isNot(contains('Infinity')));
    expect(row, isNot(contains('UnsupportedError')));
  });

  test('a bar of 16 gives the count the old pi gave', () {
    final design = _design(base);
    final row = beamCrackRow(design, base);
    // The number the row prints is read back out of its own sentence, so the
    // test compares what the screen shows, not an internal field.
    final printed = RegExp(r'(\d+)\s*(?:T|phi|Φ|φ)\s*16').firstMatch(row);
    expect(printed, isNotNull, reason: 'the row did not name a bar count: $row');

    // pi written out, the way the row had it before the change.
    const writtenPi = 3.141592653589793;
    final areaBefore = writtenPi * base.bottomBarMm * base.bottomBarMm / 4;
    final areaNow = math.pi * base.bottomBarMm * base.bottomBarMm / 4;
    expect(areaNow, closeTo(areaBefore, 1e-12));
    // And the count itself is unchanged: the two areas round the same way.
    expect(
      (design.asPosMm2 / areaNow).round(),
      (design.asPosMm2 / areaBefore).round(),
    );
    expect(printed!.group(1), '${(design.asPosMm2 / areaNow).round()}');
  });
}
