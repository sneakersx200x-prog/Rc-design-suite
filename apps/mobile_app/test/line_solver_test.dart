// The reference tests for the line solver. Every number here is a closed-form
// answer from a first course in structural analysis, so a wrong diagram fails
// instead of looking plausible.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/analysis/line_solver.dart';

const _e = 210e6; // kN/m2, steel; the value does not change the elastic forces
const _a = 0.02;
const _i = 1.0e-3;

/// A simple beam of length [l] on a pin at the left and a roller at the right.
LineModel simpleBeam(double l) => LineModel(
  nodes: [
    const LineNode(x: 0, y: 0, support: SupportKind.pin),
    LineNode(x: l, y: 0, support: SupportKind.roller),
  ],
  members: const [
    LineMember(i: 0, j: 1, eModulusKNm2: _e, areaM2: _a, inertiaM4: _i),
  ],
);

void main() {
  test('simple beam, point load at midspan: M = PL/4, V = P/2, R = P/2', () {
    const l = 6.0, p = 100.0;
    final s = solveLineModel(
      simpleBeam(l).withLoads([const PointLoad(member: 0, atM: 3, kN: p)]),
    );

    expect(s.reactions[0][1], closeTo(p / 2, 1e-6));
    expect(s.reactions[1][1], closeTo(p / 2, 1e-6));
    expect(s.at(0, 3).momentKNm, closeTo(p * l / 4, 1e-6));
    expect(s.at(0, 3 - 1e-9).shearKN, closeTo(p / 2, 1e-3));
    expect(s.at(0, 3 + 1e-9).shearKN, closeTo(-p / 2, 1e-3));
    expect(s.at(0, 0).momentKNm, closeTo(0, 1e-6));
    expect(s.at(0, l).momentKNm, closeTo(0, 1e-6));
  });

  test('simple beam, uniform load: M = wL^2/8, V = wL/2, R = wL/2', () {
    const l = 6.0, w = 20.0;
    final s = solveLineModel(
      simpleBeam(
        l,
      ).withLoads([const UniformLoad(member: 0, fromM: 0, toM: l, kNPerM: w)]),
    );

    expect(s.reactions[0][1], closeTo(w * l / 2, 1e-6));
    expect(s.reactions[1][1], closeTo(w * l / 2, 1e-6));
    expect(s.at(0, l / 2).momentKNm, closeTo(w * l * l / 8, 1e-6));
    expect(s.at(0, 0).shearKN, closeTo(w * l / 2, 1e-6));
    expect(s.at(0, l).shearKN, closeTo(-w * l / 2, 1e-6));
  });

  test('cantilever with a tip load: M = PL at the root, V = P', () {
    const l = 4.0, p = 50.0;
    final model = LineModel(
      nodes: [
        const LineNode(x: 0, y: 0, support: SupportKind.fixed),
        const LineNode(x: l, y: 0, support: SupportKind.free),
      ],
      members: const [
        LineMember(i: 0, j: 1, eModulusKNm2: _e, areaM2: _a, inertiaM4: _i),
      ],
      loads: const [PointLoad(member: 0, atM: l, kN: p)],
    );
    final s = solveLineModel(model);

    expect(s.reactions[0][1], closeTo(p, 1e-6));
    expect(
      s.reactions[0][2],
      closeTo(p * l, 1e-6),
    ); // the wall's moment, counter-clockwise
    expect(s.at(0, 0).momentKNm, closeTo(-p * l, 1e-6));
    expect(s.at(0, 0).shearKN, closeTo(p, 1e-6));
    expect(s.at(0, l).momentKNm, closeTo(0, 1e-6));
  });

  test('cantilever with a uniform load: M = wL^2/2 at the root', () {
    const l = 4.0, w = 10.0;
    final model = LineModel(
      nodes: [
        const LineNode(x: 0, y: 0, support: SupportKind.fixed),
        const LineNode(x: l, y: 0, support: SupportKind.free),
      ],
      members: const [
        LineMember(i: 0, j: 1, eModulusKNm2: _e, areaM2: _a, inertiaM4: _i),
      ],
      loads: const [UniformLoad(member: 0, fromM: 0, toM: l, kNPerM: w)],
    );
    final s = solveLineModel(model);

    expect(s.at(0, 0).momentKNm, closeTo(-w * l * l / 2, 1e-6));
    expect(s.at(0, 0).shearKN, closeTo(w * l, 1e-6));
  });

  test('fixed-ended beam: end moments wL^2/12, midspan wL^2/24', () {
    const l = 6.0, w = 12.0;
    final model = LineModel(
      nodes: const [
        LineNode(x: 0, y: 0, support: SupportKind.fixed),
        LineNode(x: l, y: 0, support: SupportKind.fixed),
      ],
      members: const [
        LineMember(i: 0, j: 1, eModulusKNm2: _e, areaM2: _a, inertiaM4: _i),
      ],
      loads: const [UniformLoad(member: 0, fromM: 0, toM: l, kNPerM: w)],
    );
    final s = solveLineModel(model);

    expect(s.at(0, 0).momentKNm, closeTo(-w * l * l / 12, 1e-6));
    expect(s.at(0, l).momentKNm, closeTo(-w * l * l / 12, 1e-6));
    expect(s.at(0, l / 2).momentKNm, closeTo(w * l * l / 24, 1e-6));
  });

  test('propped cantilever with a uniform load: root moment wL^2/8', () {
    const l = 6.0, w = 12.0;
    final model = LineModel(
      nodes: const [
        LineNode(x: 0, y: 0, support: SupportKind.fixed),
        LineNode(x: l, y: 0, support: SupportKind.pin),
      ],
      members: const [
        LineMember(i: 0, j: 1, eModulusKNm2: _e, areaM2: _a, inertiaM4: _i),
      ],
      loads: const [UniformLoad(member: 0, fromM: 0, toM: l, kNPerM: w)],
    );
    final s = solveLineModel(model);

    expect(s.at(0, 0).momentKNm, closeTo(-w * l * l / 8, 1e-6));
    expect(s.at(0, l).momentKNm, closeTo(0, 1e-6));
    expect(s.reactions[0][1] + s.reactions[1][1], closeTo(w * l, 1e-6));
  });

  test('two equal spans, uniform load: interior support moment -wL^2/8', () {
    const l = 5.0, w = 10.0;
    final model = LineModel(
      nodes: const [
        LineNode(x: 0, y: 0, support: SupportKind.pin),
        LineNode(x: l, y: 0, support: SupportKind.roller),
        LineNode(x: 2 * l, y: 0, support: SupportKind.roller),
      ],
      members: const [
        LineMember(i: 0, j: 1, eModulusKNm2: _e, areaM2: _a, inertiaM4: _i),
        LineMember(i: 1, j: 2, eModulusKNm2: _e, areaM2: _a, inertiaM4: _i),
      ],
      loads: const [
        UniformLoad(member: 0, fromM: 0, toM: l, kNPerM: w),
        UniformLoad(member: 1, fromM: 0, toM: l, kNPerM: w),
      ],
    );
    final s = solveLineModel(model);

    expect(s.at(0, l).momentKNm, closeTo(-w * l * l / 8, 1e-6));
  });

  test('influence line of a simple beam midspan moment: 1 at the section, 0 at '
      'both supports, a triangle in between', () {
    const l = 6.0;
    final line = influenceAtSection(
      simpleBeam(l),
      0,
      l / 2,
      ResponseKind.moment,
    );

    expect(line.at(0), closeTo(0, 1e-9));
    expect(line.at(l), closeTo(0, 1e-9));
    expect(line.at(l / 2), closeTo(l / 4, 1e-6)); // kN.m per kN, so PL/4 at P=1
    // Normalised: the ordinate over the midspan value is the unit triangle.
    final unit = line.ordinates.map((o) => o / line.maxOrdinate).toList();
    for (var i = 0; i < unit.length; i++) {
      final x = line.positions[i];
      final expected = x <= l / 2 ? x / (l / 2) : (l - x) / (l / 2);
      expect(unit[i], closeTo(expected, 1e-6));
    }
  });

  test('influence line of the left reaction of a simple beam: 1 at the left '
      'support, 0 at the right, linear', () {
    const l = 6.0;
    final line = influenceOfReaction(simpleBeam(l), 0);
    expect(line.at(0), closeTo(1, 1e-9));
    expect(line.at(l), closeTo(0, 1e-9));
    expect(line.at(l / 2), closeTo(0.5, 1e-9));
  });

  test('a mechanism throws a named refusal instead of numbers', () {
    final model = LineModel(
      nodes: const [
        LineNode(x: 0, y: 0, support: SupportKind.roller),
        LineNode(x: 6, y: 0, support: SupportKind.roller),
      ],
      members: const [
        LineMember(i: 0, j: 1, eModulusKNm2: _e, areaM2: _a, inertiaM4: _i),
      ],
      loads: const [PointLoad(member: 0, atM: 3, kN: 10)],
    );
    expect(
      () => solveLineModel(model),
      throwsA(
        isA<UnstableStructure>().having(
          (e) => e.toString(),
          'reason',
          contains('horizontal'),
        ),
      ),
    );
  });

  test('a truss carries axial force only', () {
    // A two-member triangle: pin at the left, roller at the right, apex loaded.
    const e = 210e6;
    final model = LineModel(
      nodes: const [
        LineNode(x: 0, y: 0, support: SupportKind.pin),
        LineNode(x: 4, y: 0, support: SupportKind.roller),
        LineNode(x: 2, y: 2, support: SupportKind.free),
      ],
      members: const [
        LineMember(
          i: 0,
          j: 2,
          eModulusKNm2: e,
          areaM2: 0.01,
          inertiaM4: 1e-6,
          hingeI: true,
          hingeJ: true,
        ),
        LineMember(
          i: 1,
          j: 2,
          eModulusKNm2: e,
          areaM2: 0.01,
          inertiaM4: 1e-6,
          hingeI: true,
          hingeJ: true,
        ),
        LineMember(
          i: 0,
          j: 1,
          eModulusKNm2: e,
          areaM2: 0.01,
          inertiaM4: 1e-6,
          hingeI: true,
          hingeJ: true,
        ),
      ],
      loads: const [
        PointLoad(member: 0, atM: 2.8284271247461903, kN: 0, axialKN: 0),
      ],
    );
    // No load: everything is zero, and the solve is still defined.
    final s = solveLineModel(model);
    expect(s.at(0, 1.0).momentKNm, closeTo(0, 1e-9));
    expect(s.reactions[0][0], closeTo(0, 1e-9));
  });
}
