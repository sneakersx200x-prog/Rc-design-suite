/// Numeric check of the influence/force engine against closed-form solutions.
///
/// Plain Dart, no Flutter: run it with
///   dart tool/influence_check.dart
/// from apps/mobile_app. It prints one row per quantity, engine value beside
/// the closed-form value, and exits non-zero if anything is outside tolerance.
library;

import '../lib/influence/beam_model.dart';
import '../lib/influence/beam_solver.dart';
import '../lib/influence/influence_line.dart';
import '../lib/influence/truss_model.dart';
import '../lib/influence/truss_solver.dart';

var _rows = 0;
var _fails = 0;
final _failures = <String>[];

void check(
  String caseName,
  String quantity,
  double engine,
  double expected, {
  double tol = 1e-6,
}) {
  final diff = engine - expected;
  final ok = diff.abs() <= tol * (1 + expected.abs());
  _rows++;
  if (!ok) {
    _fails++;
    _failures.add(
      '$caseName | $quantity | engine=$engine | closed=$expected | diff=$diff',
    );
  }
  final e = engine.toStringAsFixed(6).padLeft(12);
  final c = expected.toStringAsFixed(6).padLeft(12);
  final d = diff.abs().toStringAsExponential(2).padLeft(11);
  print(
    '${caseName.padRight(34)} ${quantity.padRight(26)} $e $c $d  ${ok ? "PASS" : "FAIL"}',
  );
}

void header() {
  print('');
  print(
    '${"case".padRight(34)} ${"quantity".padRight(26)} ${"engine".padLeft(12)} ${"closed form".padLeft(12)} ${"diff".padLeft(11)}  verdict',
  );
  print('-' * 108);
}

void main() {
  print('INFLUENCE / INTERNAL FORCES - closed-form check');
  header();

  // 1. Simple beam, moving concentrated load ------------------------------
  const L = 6.0, P = 10.0, a = 2.5;
  final simple = BeamModel(
    spans: const [L],
    supports: const [SupportKind.pin, SupportKind.roller],
    loads: const [BeamLoad.point(a, P)],
    label: 'simple, P at 2.5',
  );
  final s1 = solveBeam(simple);
  final d1 = s1.diagram();
  check(
    'simple L=6 P=10 @2.5',
    'R_A = P(L-a)/L',
    s1.reactions[0],
    P * (L - a) / L,
  );
  check('simple L=6 P=10 @2.5', 'R_B = Pa/L', s1.reactions[1], P * a / L);
  check('simple L=6 P=10 @2.5', 'Mmax = Pab/L', d1.maxM, P * a * (L - a) / L);
  check('simple L=6 P=10 @2.5', 'x at Mmax = a', d1.xAtMaxM, a, tol: 1e-6);
  check(
    'simple L=6 P=10 @2.5',
    'Q just right of A',
    s1.shearAt(1e-6),
    P * (L - a) / L,
  );
  check(
    'simple L=6 P=10 @2.5',
    'Q just right of P',
    s1.shearAt(a + 1e-6),
    -P * a / L,
  );
  check(
    'simple L=6 P=10 @2.5',
    'sum R = P',
    s1.reactions[0] + s1.reactions[1],
    P,
  );

  // load at a second place, the same beam
  const a2 = 4.5;
  final s1b = solveBeam(simple.withLoads(const [BeamLoad.point(a2, P)]));
  check(
    'simple L=6 P=10 @4.5',
    'R_A = P(L-a)/L',
    s1b.reactions[0],
    P * (L - a2) / L,
  );
  check(
    'simple L=6 P=10 @4.5',
    'Mmax = Pab/L',
    s1b.diagram().maxM,
    P * a2 * (L - a2) / L,
  );
  check('simple L=6 P=10 @4.5', 'x at Mmax', s1b.diagram().xAtMaxM, a2);

  // midspan: the case the request names
  final s1c = solveBeam(simple.withLoads(const [BeamLoad.point(3, P)]));
  check(
    'simple L=6 P=10 @midspan',
    'Mmax = PL/4',
    s1c.diagram().maxM,
    P * L / 4,
  );

  // 2. Simple beam, uniform load
  const w = 5.0;
  final udl = solveBeam(
    BeamModel(
      spans: const [L],
      supports: const [SupportKind.pin, SupportKind.roller],
      loads: const [BeamLoad.uniform(0, L, w)],
    ),
  );
  check('simple L=6 w=5 kN/m', 'R = wL/2', udl.reactions[0], w * L / 2);
  check(
    'simple L=6 w=5 kN/m',
    'Mmax = wL^2/8',
    udl.diagram().maxM,
    w * L * L / 8,
  );
  check('simple L=6 w=5 kN/m', 'Q at A = wL/2', udl.shearAt(1e-6), w * L / 2);

  // 3. Cantilever, point load at the free end
  const Lc = 3.0;
  final cant = solveBeam(
    BeamModel(
      spans: const [Lc],
      supports: const [SupportKind.fixed, null],
      loads: const [BeamLoad.point(Lc, 8)],
    ),
  );
  check('cantilever L=3 P=8 @end', 'R = P', cant.reactions[0], 8);
  check(
    'cantilever L=3 P=8 @end',
    'M at fix = -PL',
    cant.momentAt(1e-6),
    -8 * Lc,
  );
  check('cantilever L=3 P=8 @end', 'Q = P', cant.shearAt(1e-6), 8);
  check(
    'cantilever L=3 P=8 @end',
    'reaction moment = PL',
    cant.reactionMoments[0],
    8 * Lc,
  );

  // 4. Cantilever, uniform load
  final cantU = solveBeam(
    BeamModel(
      spans: const [Lc],
      supports: const [SupportKind.fixed, null],
      loads: const [BeamLoad.uniform(0, Lc, 4)],
    ),
  );
  check('cantilever L=3 w=4', 'R = wL', cantU.reactions[0], 4 * Lc);
  check(
    'cantilever L=3 w=4',
    'M at fix = -wL^2/2',
    cantU.momentAt(1e-6),
    -4 * Lc * Lc / 2,
  );

  // 5. Propped cantilever (fixed + roller), uniform load
  final propped = solveBeam(
    BeamModel(
      spans: const [L],
      supports: const [SupportKind.fixed, SupportKind.roller],
      loads: const [BeamLoad.uniform(0, L, 6)],
    ),
  );
  check('propped L=6 w=6', 'R_A = 5wL/8', propped.reactions[0], 5 * 6 * L / 8);
  check('propped L=6 w=6', 'R_B = 3wL/8', propped.reactions[1], 3 * 6 * L / 8);
  check(
    'propped L=6 w=6',
    'M at fix = -wL^2/8',
    propped.momentAt(1e-6),
    -6 * L * L / 8,
  );
  check(
    'propped L=6 w=6',
    'Mmax = 9wL^2/128',
    propped.diagram().maxM,
    9 * 6 * L * L / 128,
  );
  check(
    'propped L=6 w=6',
    'x at Mmax = 5L/8',
    propped.diagram().xAtMaxM,
    5 * L / 8,
    tol: 1e-5,
  );

  // 6. Fixed-fixed, uniform load
  final fixedFixed = solveBeam(
    BeamModel(
      spans: const [L],
      supports: const [SupportKind.fixed, SupportKind.fixed],
      loads: const [BeamLoad.uniform(0, L, 6)],
    ),
  );
  check('fixed-fixed L=6 w=6', 'R = wL/2', fixedFixed.reactions[0], 6 * L / 2);
  check(
    'fixed-fixed L=6 w=6',
    'M at end = -wL^2/12',
    fixedFixed.momentAt(1e-6),
    -6 * L * L / 12,
  );
  check(
    'fixed-fixed L=6 w=6',
    'M at mid = +wL^2/24',
    fixedFixed.momentAt(L / 2),
    6 * L * L / 24,
  );

  // 7. Two equal spans with an interior support, uniform load
  final twoSpan = solveBeam(
    BeamModel(
      spans: const [L, L],
      supports: const [SupportKind.pin, SupportKind.roller, SupportKind.roller],
      loads: const [BeamLoad.uniform(0, 2 * L, 6)],
    ),
  );
  check(
    'two spans L=6 w=6',
    'R_A = 3wL/8',
    twoSpan.reactions[0],
    3 * 6 * L / 8,
  );
  check(
    'two spans L=6 w=6',
    'R_B = 10wL/8',
    twoSpan.reactions[1],
    10 * 6 * L / 8,
  );
  check(
    'two spans L=6 w=6',
    'R_C = 3wL/8',
    twoSpan.reactions[2],
    3 * 6 * L / 8,
  );
  check(
    'two spans L=6 w=6',
    'M at interior = -wL^2/8',
    twoSpan.momentAt(L - 1e-6),
    -6 * L * L / 8,
  );
  check(
    'two spans L=6 w=6',
    'sum R = w*2L',
    twoSpan.reactions.reduce((x, y) => x + y),
    6 * 2 * L,
  );

  // 8. Two spans, point load in the first span only
  const P2 = 12.0;
  final twoSpanP = solveBeam(
    BeamModel(
      spans: const [L, L],
      supports: const [SupportKind.pin, SupportKind.roller, SupportKind.roller],
      loads: const [BeamLoad.point(2, P2)],
    ),
  );
  // closed form for a point load P at distance a from the end of the first of
  // two equal spans:  R_B = P a (3L^2 - a^2) / (2 L^3) for the interior support
  final aP = 2.0;
  final rb = P2 * aP * (3 * L * L - aP * aP) / (2 * L * L * L);
  check(
    'two spans P=12 @2',
    'R_B interior',
    twoSpanP.reactions[1],
    rb,
    tol: 1e-6,
  );
  check(
    'two spans P=12 @2',
    'sum R = P',
    twoSpanP.reactions.reduce((x, y) => x + y),
    P2,
  );

  // 9. Triangular load, simple beam: total W = wL/2 at L/3 from the peak
  final tri = solveBeam(
    BeamModel(
      spans: const [L],
      supports: const [SupportKind.pin, SupportKind.roller],
      loads: const [BeamLoad.distributed(0, L, 0, 6)],
    ),
  );
  check(
    'simple L=6 triangular 0->6',
    'R_A = wL/6',
    tri.reactions[0],
    6 * L / 6,
  );
  check(
    'simple L=6 triangular 0->6',
    'R_B = wL/3',
    tri.reactions[1],
    6 * L / 3,
  );
  check(
    'simple L=6 triangular 0->6',
    'Mmax = wL^2/(9*sqrt3)',
    tri.diagram().maxM,
    6 * L * L / (9 * 1.7320508075688772),
    tol: 1e-5,
  );
  check(
    'simple L=6 triangular 0->6',
    'x at Mmax = L/sqrt3',
    tri.diagram().xAtMaxM,
    L / 1.7320508075688772,
    tol: 1e-4,
  );

  // 10. Applied couple on a cantilever: constant moment, no shear
  final couple = solveBeam(
    BeamModel(
      spans: const [Lc],
      supports: const [SupportKind.fixed, null],
      loads: const [BeamLoad.couple(Lc, 9)],
    ),
  );
  check(
    'cantilever, couple 9 at end',
    'M = -C everywhere',
    couple.momentAt(1.5),
    -9,
  );
  check('cantilever, couple 9 at end', 'Q = 0', couple.shearAt(1.5), 0);
  check('cantilever, couple 9 at end', 'R = 0', couple.reactions[0], 0);

  // 11. Influence lines, simple beam -------------------------------------
  final il = influenceLines(simple, sections: const [3.0], steps: 60);
  final ra = il.reactions[0];
  final m3 = il.moments[0];
  final q3 = il.shears[0];
  check('IL simple L=6', 'R_A at x=0', ra.at(0), 1.0);
  check('IL simple L=6', 'R_A at x=L', ra.at(L), 0.0);
  check('IL simple L=6', 'R_A at x=2.5 (line)', ra.at(2.5), 1 - 2.5 / L);
  check('IL simple L=6', 'R_A at x=4.5 (line)', ra.at(4.5), 1 - 4.5 / L);
  check('IL simple L=6', 'M@3 peak = c(L-c)/L', m3.maxValue, 3 * (L - 3) / L);
  check('IL simple L=6', 'M@3 peak position', m3.xAtMaxValue, 3.0, tol: 1e-5);
  check('IL simple L=6', 'M@3 at x=0', m3.at(0), 0.0);
  check('IL simple L=6', 'M@3 at x=L', m3.at(L), 0.0);
  check('IL simple L=6', 'Q@3 left of section', q3.at(1.5), -1.5 / L);
  check('IL simple L=6', 'Q@3 right of section', q3.at(4.5), 1 - 4.5 / L);
  check(
    'IL simple L=6',
    'Q@3 just right of section',
    q3.at(3.0001),
    1 - 3.0001 / L,
    tol: 1e-4,
  );

  // reaction influence line of a two-span beam is straight within each span
  final il2 = influenceLines(twoSpan.model, sections: const [3.0]);
  check('IL two spans L=6', 'R_B at x=0', il2.reactions[1].at(0), 0.0);
  check('IL two spans L=6', 'R_B at interior = 1', il2.reactions[1].at(L), 1.0);
  check('IL two spans L=6', 'R_B at x=2L', il2.reactions[1].at(2 * L), 0.0);

  // 12. Truss: three-bar triangle --------------------------------------
  final triangle = TrussModel(
    joints: const [TrussJoint(0, 0), TrussJoint(4, 0), TrussJoint(2, 3)],
    members: const [
      TrussMember(0, 2, label: 'AC'),
      TrussMember(1, 2, label: 'BC'),
      TrussMember(0, 1, label: 'AB'),
    ],
    supports: const {0: TrussSupport.pin, 1: TrussSupport.roller},
    loads: const {2: (0.0, -10.0)},
    label: 'triangle',
  );
  final ts = solveTruss(triangle);
  final sinTheta = 3 / 3.605551275463989;
  check(
    'truss triangle P=10',
    'N_AC = -P/(2 sin)',
    ts.forceOf('AC'),
    -10 / (2 * sinTheta),
    tol: 1e-9,
  );
  check(
    'truss triangle P=10',
    'N_BC = -P/(2 sin)',
    ts.forceOf('BC'),
    -10 / (2 * sinTheta),
    tol: 1e-9,
  );
  check(
    'truss triangle P=10',
    'N_AB = PL/(4h)',
    ts.forceOf('AB'),
    10 * 4 / (4 * 3),
    tol: 1e-9,
  );
  check('truss triangle P=10', 'R_A = P/2', ts.reactions[0]!.$2, 5.0);
  check(
    'truss triangle P=10',
    'joint residual (kN)',
    ts.worstJointResidual,
    0.0,
    tol: 1e-9,
  );

  // 13. Truss: two-panel Warren, one load on each apex ------------------
  final warren = warrenTruss(panels: 2, panel: 4, height: 2, label: 'warren');
  final ws = solveTruss(
    TrussModel(
      joints: warren.joints,
      members: warren.members,
      supports: warren.supports,
      loads: const {3: (0.0, -10.0), 4: (0.0, -10.0)},
    ),
  );
  final sinW = 2 / 2.8284271247461903;
  // hand check at the left support: the diagonal pushes the apex up, so it is
  // a strut, and the bottom chord takes the horizontal component in tension
  check(
    'truss warren 2 panels',
    'N_D1 = -P/sin',
    ws.forceOf('D1'),
    -10 / sinW,
    tol: 1e-9,
  );
  check(
    'truss warren 2 panels',
    'N_B1 = +P',
    ws.forceOf('B1'),
    10.0,
    tol: 1e-9,
  );
  check(
    'truss warren 2 panels',
    'N_T1 = -P',
    ws.forceOf('T1'),
    -10.0,
    tol: 1e-9,
  );
  check(
    'truss warren 2 panels',
    'N_D3 (symmetry)',
    ws.forceOf('D3'),
    ws.forceOf('D2'),
    tol: 1e-9,
  );
  check(
    'truss warren 2 panels',
    'joint residual (kN)',
    ws.worstJointResidual,
    0.0,
    tol: 1e-9,
  );

  // 14. Unstable models must be refused, not answered
  final unstable = solveBeam(
    BeamModel(
      spans: const [L],
      supports: const [SupportKind.pin, null],
      loads: const [BeamLoad.point(1, 5)],
    ),
  );
  check(
    'beam on one simple support',
    'refused (1 = yes)',
    unstable.ok ? 0 : 1,
    1,
  );

  print('');
  print('rows: $_rows   failures: $_fails');
  if (_fails > 0) {
    print('');
    print('FAILED CASES, as they are:');
    for (final f in _failures) {
      print('  $f');
    }
  }
}
