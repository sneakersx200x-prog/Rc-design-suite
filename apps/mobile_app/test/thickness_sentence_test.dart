import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/report/thickness_sentence.dart';

// The case the schedules owner caught: d required 379 mm, adopted 714 mm, and
// the 714 came from the dowel anchorage. The old sentence claimed a depth check
// fixed it.
void main() {
  test('an anchorage-governed thickness says so and prints the demands', () {
    final s = thicknessSentence(
      adoptedMm: 714,
      governing: 'anchorage',
      punchMm: 305,
      shearMm: 259,
      flexureMm: 198,
      anchorageMm: 714,
    );
    expect(s, contains('714 mm'));
    expect(s, contains('dowel anchorage'));
    expect(s, contains('not by a depth check'));
    expect(s, contains('305'));
    expect(s, contains('259'));
    expect(s, contains('198'));
    expect(s, contains('40 bar diameters'));
    expect(s, contains('4-2-5-1-ج'));
    expect(s, contains('40 bar diameters are cl.'));
    expect(s, contains('assumptions'));
  });

  test('a depth-governed thickness names the check that won', () {
    final s = thicknessSentence(
      adoptedMm: 600,
      governing: 'punching',
      punchMm: 520,
      shearMm: 259,
      flexureMm: 198,
      anchorageMm: 430,
    );
    expect(s, contains('punching depth'));
    expect(s, contains('600 mm'));
  });

  test('a floor-governed thickness does not pretend a check set it', () {
    final s = thicknessSentence(
      adoptedMm: 300,
      governing: 'minimum',
      punchMm: 180,
      shearMm: 150,
      flexureMm: 120,
      anchorageMm: 260,
    );
    expect(s, contains('floor'));
    expect(s, contains('not a depth check'));
  });

  test('an unknown governing key is said plainly, not guessed', () {
    final s = thicknessSentence(
      adoptedMm: 400,
      governing: 'something else',
      punchMm: 180,
      shearMm: 150,
      flexureMm: 120,
      anchorageMm: 260,
    );
    expect(s, contains('no named requirement'));
  });
}
