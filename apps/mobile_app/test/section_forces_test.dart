// The section-forces card prints a closed form beside the engine's numbers, so
// the closed form has to agree with the engine at every section. This test is
// the reason the card can claim "the engine gives the same number".
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/influence/beam_model.dart';
import 'package:astruct/influence/beam_solver.dart';
import 'package:astruct/influence/section_forces.dart';

BeamModel _beam(List<BeamLoad> loads, {double L = 6.0}) => BeamModel(
  spans: [L],
  supports: const [SupportKind.pin, SupportKind.roller],
  loads: loads,
);

void main() {
  final models = <String, BeamModel>{
    'point only': _beam([const BeamLoad.point(2.0, 12.0)]),
    'uniform full span': _beam([const BeamLoad.uniform(0.0, 6.0, 4.0)]),
    'uniform partial': _beam([const BeamLoad.uniform(1.5, 3.5, 5.0)]),
    'trapezoid partial': _beam([
      const BeamLoad.distributed(1.0, 4.0, 2.0, 8.0),
    ]),
    'triangle rising': _beam([const BeamLoad.distributed(2.0, 5.0, 0.0, 6.0)]),
    'triangle falling': _beam([const BeamLoad.distributed(1.0, 4.0, 7.0, 0.0)]),
    'point + uniform': _beam([
      const BeamLoad.point(2.5, 10.0),
      const BeamLoad.uniform(1.5, 3.5, 5.0),
    ]),
    'two points': _beam([
      const BeamLoad.point(1.0, 8.0),
      const BeamLoad.point(4.5, 6.0),
    ]),
    'overhang load outside the span': BeamModel(
      spans: const [6.0],
      supports: const [SupportKind.pin, SupportKind.roller],
      loads: const [BeamLoad.point(6.0, 9.0)],
    ),
  };

  for (final e in models.entries) {
    test('closed form matches the engine: ${e.key}', () {
      final model = e.value;
      final s = solveBeam(model);
      expect(s.ok, isTrue, reason: s.error ?? '');
      // every 0.25 m, plus the exact load boundaries. x = 0 is left out of the
      // shear check: the engine reads the free body strictly left of the
      // section, so at the very support it reports 0 by convention.
      final stations = <double>[
        for (var i = 1; i <= 24; i++) i * 0.25,
        1.0,
        1.5,
        2.0,
        2.5,
        3.5,
        4.0,
        4.5,
        5.0,
        6.0,
      ]..sort();
      expect(
        sectionForcesAt(model, 0.0)!.m,
        closeTo(0.0, 1e-9),
        reason: 'M(0) = 0',
      );
      for (final x in stations) {
        final cf = sectionForcesAt(model, x);
        expect(cf, isNotNull, reason: 'x=$x');
        expect(cf!.v, closeTo(s.shearAt(x), 1e-9), reason: 'V($x)');
        expect(cf.m, closeTo(s.momentAt(x), 1e-9), reason: 'M($x)');
        expect(cf.reaction, closeTo(s.reactions[0], 1e-9), reason: 'R_A($x)');
      }
    });
  }

  test('refuses a beam that is not a simple span', () {
    // a cantilever: one support at the left end
    final cantilever = BeamModel(
      spans: const [4.0],
      supports: const [SupportKind.fixed, null],
      loads: const [BeamLoad.point(2.0, 5.0)],
    );
    expect(sectionForcesAt(cantilever, 2.0), isNull);
  });

  test('refuses a beam with an applied couple', () {
    final withCouple = _beam([
      const BeamLoad.point(2.0, 5.0),
      const BeamLoad.couple(3.0, 8.0),
    ]);
    expect(sectionForcesAt(withCouple, 2.0), isNull);
  });

  test('the printed substitution adds up to the printed result', () {
    final model = _beam([
      const BeamLoad.point(2.5, 10.0),
      const BeamLoad.uniform(1.5, 3.5, 5.0),
    ]);
    final cf = sectionForcesAt(model, 3.0)!;
    // V = 11.67 − 10.00 − 5.00×1.50 = −5.83
    expect(cf.shearParts, ['− 10.00', '− 5.00×1.50']);
    expect(cf.v, closeTo(11.666666666666666 - 10 - 7.5, 1e-9));
    // M = 11.67×3.00 − 10.00×(3.00 − 2.50) − 7.50×(3.00 − 2.25)
    expect(cf.m, closeTo(11.666666666666666 * 3.0 - 5.0 - 7.5 * 0.75, 1e-9));
  });
}
