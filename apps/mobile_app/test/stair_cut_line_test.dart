// The cut length is a number a man checks by adding the line up.
//
// The card prints the recipe - '692.5 + 2647.9 + 692.5 - bend 0.82 = 4032.1' -
// and that printed line is the evidence the sheet offers, so the line is what
// this test reads: the terms are parsed back out of the string and the printed
// total must be their sum, to 0.05 mm, and the mark's own cut length must be
// that total.
//
// The line this replaces read '630 + 2722 + 630 + 2 x 9.4 = 4001.1'. Those
// terms add to 4000.8. The total came from one computation and the parts from
// another, on the one line in the sheet built to be added up.

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_space.dart';

/// The printed terms and the printed total of a breakdown line.
({double sum, double total}) parseBreakdown(String line) {
  final halves = line.split('=');
  expect(halves.length, 2, reason: 'one "=" in "$line"');
  final total = double.parse(halves[1].trim());
  var sum = 0.0;
  var sign = 1.0;
  for (final raw in halves[0].split(' ')) {
    final token = raw.trim();
    if (token.isEmpty) continue;
    if (token == '+') {
      sign = 1.0;
      continue;
    }
    if (token == '-') {
      sign = -1.0;
      continue;
    }
    final n = double.tryParse(token);
    if (n == null) continue; // the word 'bend'
    sum += sign * n;
    sign = 1.0;
  }
  return (sum: sum, total: total);
}

StairDetail detailFor({
  double flightWidthM = 1.2,
  double fy = 420,
  StairType type = StairType.waistSlab,
}) {
  const input = StairSpaceInput(floorHeightMm: 3000, openingLengthMm: 4800);
  final space = StairSpaceSolver.solve(input);
  return StairDetailer.detail(
    spaceInput: input,
    base: StairInput(
      fy: fy,
      fcu: 30,
      coverMm: 25,
      flightWidthM: flightWidthM,
      type: type,
      toothNoseMm: type == StairType.sawTooth ? 150 : null,
      toothRiserMm: type == StairType.sawTooth ? 120 : null,
    ),
    space: space,
  );
}

void main() {
  test('every printed cut line adds up to the total it prints', () {
    final d = detailFor();
    expect(d.refused, isFalse, reason: d.refusal ?? '');
    final printed = [
      for (final m in d.marks)
        if (m.lengthBreakdown != null) m,
    ];
    expect(printed, isNotEmpty, reason: 'no mark prints its recipe');
    for (final m in printed) {
      final p = parseBreakdown(m.lengthBreakdown!);
      expect(
        (p.sum - p.total).abs(),
        lessThanOrEqualTo(0.05),
        reason:
            '${m.mark}: "${m.lengthBreakdown}" adds to '
            '${p.sum.toStringAsFixed(2)}, not ${p.total.toStringAsFixed(2)}',
      );
      // And the number the schedule cuts the bar at is the number the line
      // prints: the line is not a note beside the cut, it is the cut.
      expect(
        (m.cutLengthMm - p.total).abs(),
        lessThanOrEqualTo(0.05),
        reason:
            '${m.mark} cuts at ${m.cutLengthMm}, '
            'its line prints ${p.total}',
      );
    }
  });

  test('the main bar deducts the bend at both kinks, it does not add it', () {
    final d = detailFor();
    final s1 = d.marks.firstWhere((m) => m.mark == 'S1');
    final line = s1.lengthBreakdown!;
    // The old line added the two tangents: '+ 2 x 9.4'.
    expect(line, isNot(contains('+ 2 x')));
    expect(line, contains('- bend'));
    final p = parseBreakdown(line);
    // Three legs and one deduction: the sum is less than the legs alone.
    expect(p.total, lessThan(692.5 + 2647.9 + 692.5));
    // ignore: avoid_print
    print('S1 ${s1.cutLengthMm.toStringAsFixed(1)} mm: $line');
  });

  test('the saw-tooth main bars get the same recipe as S1', () {
    final d = detailFor(type: StairType.sawTooth);
    expect(d.refused, isFalse, reason: d.refusal ?? '');
    final t1 = d.marks.firstWhere((m) => m.mark == 'T1');
    final line = t1.lengthBreakdown!;
    expect(line, contains('- bend'));
    expect(line, isNot(contains('+ bend')));
    final p = parseBreakdown(line);
    expect((p.sum - p.total).abs(), lessThanOrEqualTo(0.05), reason: line);
    expect((t1.cutLengthMm - p.total).abs(), lessThanOrEqualTo(0.05));
    // ignore: avoid_print
    print('T1 ${t1.cutLengthMm.toStringAsFixed(1)} mm: $line');
  });

  test('the same rule holds on a wider flight and on fy 400', () {
    for (final w in [1.0, 1.1, 1.2, 1.5]) {
      for (final fy in [400.0, 420.0, 500.0]) {
        final d = detailFor(flightWidthM: w, fy: fy);
        if (d.refused) continue;
        for (final m in d.marks) {
          if (m.lengthBreakdown == null) continue;
          final p = parseBreakdown(m.lengthBreakdown!);
          expect(
            (p.sum - p.total).abs(),
            lessThanOrEqualTo(0.05),
            reason: 'width $w fy $fy ${m.mark}: "${m.lengthBreakdown}"',
          );
        }
      }
    }
  });
}
