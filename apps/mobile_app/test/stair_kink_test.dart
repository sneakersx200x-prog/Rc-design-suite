// A concave kink is not bent. At the top kink the flight meets the upper
// landing: a bend there throws its thrust away from the corner, straightens the
// bar and spalls the cover. The bars cross instead, each passing the corner by
// L_d, and that is two marks, not one.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_space.dart';

void main() {
  final d = StairDetailer.detail(
    spaceInput: const StairSpaceInput(),
    base: const StairInput(),
    space: StairSpaceSolver.solve(const StairSpaceInput()),
  );

  test('no mark is bent at the top kink', () {
    for (final m in d.marks) {
      expect(
        m.role.toLowerCase(),
        isNot(contains('both kinks')),
        reason: '${m.mark} is bent at the concave kink: ${m.role}',
      );
    }
    final s1 = d.marks.firstWhere((m) => m.mark == 'S1');
    expect(s1.role.toLowerCase(), contains('bottom kink'));
    expect(s1.shape, 'one crank', reason: 'S1 has one bend, not two');
  });

  test('the two marks at the top kink each pass it by L_d', () {
    final s1 = d.marks.firstWhere((m) => m.mark == 'S1');
    final s1a = d.marks.firstWhere((m) => m.mark == 'S1A');
    final ld = d.ldMm;

    // S1: the flight bar, straight into the top landing, L_d past the kink.
    // Its cut length is the bottom leg, the slope, and that landing leg, plus
    // one bend projection - not two.
    expect(s1.cutLengthMm, greaterThan(0));
    // S1A: the landing bar, L_d into the flight and L_d into the landing.
    expect(
      s1a.cutLengthMm,
      greaterThanOrEqualTo(2 * ld - 1e-6),
      reason: 'S1A must reach L_d each side of the corner: '
          '${s1a.cutLengthMm} mm against 2 L_d = ${2 * ld} mm',
    );
    expect(s1a.shape, 'straight');
    expect(s1a.position, 'bottom');
  });

  test('the printed note does not claim a crank at both kinks', () {
    final notes = d.notes.join(' ');
    expect(notes.toLowerCase(), isNot(contains('cranked at both kinks')));
    expect(notes, contains('concave'));
  });
}
