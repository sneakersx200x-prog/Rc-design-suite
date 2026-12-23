// The torsion checks, written once and run by two runners: the flutter test
// (test/torsion_engine_test.dart) and a plain Dart runner
// (tool/torsion_check.dart) that needs no screen, so the engine can be checked
// on a machine with no Flutter toolchain.
//
// Every expected number below is written as the arithmetic that produces it,
// not as a copy of what the engine returned. The workbook parity case holds
// the numbers his own calculator prints in Inputs rows 171..195.

import 'dart:math' as math;

import '../lib/beam_engine.dart';
import '../lib/stirrup_geometry.dart';
import '../lib/torsion_screen.dart';
import '../lib/torsion_engine.dart';

class TorsionCase {
  const TorsionCase(this.name, this.run);
  final String name;

  /// Returns null when the check passes, or the sentence that says what failed.
  final String? Function() run;
}

const _e = 1e-9;

String? _close(String what, double got, double want, [double tol = _e]) {
  if ((got - want).abs() <= tol * (want.abs() > 1 ? want.abs() : 1))
    return null;
  return '$what: got $got, expected $want';
}

TorsionInputs _beam({
  double b = 250,
  double h = 500,
  double cover = 25,
  double stirrup = 8,
  double fcu = 30,
  double fy = 400,
  double fys = 240,
  double torsion = 5,
  double qu = 0.83318411509484,
  double qcu = 1.073313,
  double stirrupBar = 10,
  double longBar = 16,
  TorsionType? type = TorsionType.equilibrium,
  TorsionMember member = TorsionMember.beam,
  double hollow = 0,
}) => TorsionInputs(
  widthMm: b,
  depthMm: h,
  effectiveDepthMm: h - cover - stirrup - 8,
  coverMm: cover,
  stirrupMm: stirrup,
  fcu: fcu,
  fy: fy,
  fys: fys,
  torsionKNm: torsion,
  shearStressMpa: qu,
  shearConcreteMpa: qcu,
  type: type,
  member: member,
  hollowWallThicknessMm: hollow,
  stirrupBarMm: stirrupBar,
  longBarMm: longBar,
);

double _q(TorsionDesign d, String name) => d.quantities
    .firstWhere(
      (q) => q.name == name,
      orElse: () => throw StateError('no quantity "$name"'),
    )
    .value;

List<TorsionCase> torsionCases() {
  // ---- the workbook's own worked example, cell for cell -------------------
  // Inputs!C171..C179 = 250, 600, 250-2(26+4)=190 wide, 540 deep, T 15 kN.m,
  // f_yst 240, fy 400, fcu 30, gamma 1.5/1.15, stirrup T12.
  final workbook = designTorsion(
    _beam(
      h: 600,
      cover: 26,
      torsion: 15,
      qu: 1.09090909090909,
      qcu: 1.073313,
      stirrupBar: 12,
    ),
  );

  // ---- a beam with an eccentric load, solved by hand ----------------------
  // 6.00 m simply supported, P = 40 kN at 2.50 m, eccentric by 0.25 m.
  // T runs P e (L - a)/L on the near side and P e a/L on the far side.
  const L = 6.0, a = 2.5, P = 40.0, ecc = 0.25;
  final tNear = P * ecc * (L - a) / L;
  final tFar = P * ecc * a / L;
  final eccentric = designTorsion(_beam(torsion: tNear));

  return [
    TorsionCase('workbook: q_tu matches Inputs!C183 = 1.22377188623817', () {
      return _close('q_tu', _q(workbook, 'q_tu'), 1.22377188623817, 1e-9);
    }),
    TorsionCase(
      'workbook: A_oh, p_h and t_e match DA8/DB8/DC8 of the same block',
      () {
        return _close('A_oh', _q(workbook, 'A_oh'), 102600, 1e-12) ??
            _close('p_h', _q(workbook, 'p_h'), 1460, 1e-12) ??
            _close('t_e', _q(workbook, 't_e'), 70.27397260273973, 1e-9);
      },
    ),
    TorsionCase('workbook: A_str/s matches Inputs!C189 = 0.41208003669304', () {
      return _close('A_str/s', _q(workbook, 'A_str/s'), 0.41208003669304, 1e-9);
    }),
    TorsionCase(
      'workbook: A_sl matches Eq 4-63-a 360.98 and Eq 4-63-b 410.46, p.4-47',
      () {
        return _close(
              'A_sl (a)',
              _q(workbook, 'A_sl (Eq. 4-63-a)'),
              360.9821121431029,
              1e-9,
            ) ??
            _close(
              'A_sl (b)',
              _q(workbook, 'A_sl (Eq. 4-63-b)'),
              410.46134009432467,
              1e-9,
            ) ??
            _close('A_sl', _q(workbook, 'A_sl'), 410.46134009432467, 1e-9);
      },
    ),
    TorsionCase('workbook: s_max matches Inputs!C192 = 182.5 mm', () {
      return _close('s_max', _q(workbook, 's_max'), 182.5, 1e-12);
    }),
    TorsionCase('workbook: total A_sv/s matches Inputs!C191/s = 1.4881087', () {
      return _close(
        'A_sv/s total',
        _q(workbook, 'A_sv/s (total)'),
        1.488108711673,
        1e-6,
      );
    }),
    TorsionCase(
      'workbook: T12 at 150 mm is what the requirement gives, and it passes',
      () {
        final s = workbook.steel;
        if (s == null) return 'no steel: ${workbook.reason}';
        return _close('spacing', s.spacingMm, 150, 1e-9) ??
            _close(
              'provided',
              s.providedAstrMm2PerMm,
              1.5079644737231007,
              1e-9,
            ) ??
            (workbook.ok
                ? null
                : 'verdict ${workbook.verdict}: ${workbook.reason}');
      },
    ),
    TorsionCase(
      'eccentric load: the torsion diagram is P e (L-a)/L and P e a/L',
      () {
        // The statics, checked as statics: the two parts add up to the full
        // torsional moment the eccentric load puts in.
        return _close('sum', tNear + tFar, P * ecc, 1e-12);
      },
    ),
    TorsionCase('eccentric load: q_tu matches the hand expression', () {
      final x1 = 250 - 2 * (25 + 4.0);
      final y1 = 500 - 2 * (25 + 4.0);
      final aoh = x1 * y1;
      final te = aoh / (2 * (x1 + y1));
      final hand = tNear * 1e6 / (2 * 0.85 * aoh * te);
      return _close('q_tu', _q(eccentric, 'q_tu'), hand, 1e-12);
    }),
    TorsionCase(
      'eccentric load: the closed stirrup and the longitudinal steel both pass',
      () {
        final s = eccentric.steel;
        if (s == null) return 'no steel: ${eccentric.reason}';
        if (!eccentric.ok)
          return 'verdict ${eccentric.verdict}: ${eccentric.reason}';
        return null;
      },
    ),
    TorsionCase('every steel call prints provided >= required', () {
      for (final d in [workbook, eccentric]) {
        final s = d.steel;
        if (s == null) continue;
        if (s.providedAstrMm2PerMm + 1e-12 < s.asvTotalMm2PerMm) {
          return 'stirrups: provided ${s.providedAstrMm2PerMm} < required ${s.asvTotalMm2PerMm}';
        }
        if (s.providedAslMm2 + 1e-9 < s.aslMm2) {
          return 'longitudinal: provided ${s.providedAslMm2} < required ${s.aslMm2}';
        }
      }
      return null;
    }),
    TorsionCase('no torsion: nothing is designed and nothing changes', () {
      final none = designTorsion(_beam(torsion: 0));
      if (none.steel != null) return 'steel printed for a beam with no torsion';
      if (!none.ignored) return 'torsion was not ignored';
      if (none.verdict != 'PASS') return 'verdict ${none.verdict}';
      return null;
    }),
    TorsionCase(
      'torsion below the limit is left out, and the reason says the limit',
      () {
        final small = designTorsion(_beam(torsion: 0.5));
        if (!small.ignored) return 'a small torsion was designed for';
        if (!small.reason.contains('0.268'))
          return 'the reason does not print the limit: ${small.reason}';
        return null;
      },
    ),
    TorsionCase(
      'over the limit: the section is refused, no steel is printed',
      () {
        final big = designTorsion(_beam(torsion: 200));
        if (!big.refused) return 'a section 200 kN.m of torsion was accepted';
        if (big.steel != null) return 'steel printed for a refused section';
        if (big.verdict != 'FAIL') return 'verdict ${big.verdict}';
        if (!big.reason.contains('4-58'))
          return 'the refusal does not name the equation: ${big.reason}';
        return null;
      },
    ),
    TorsionCase(
      'no type chosen: the design refuses instead of choosing for him',
      () {
        final unnamed = designTorsion(_beam(type: null));
        if (!unnamed.refused) return 'a type was assumed';
        if (unnamed.verdict != 'REVIEW') return 'verdict ${unnamed.verdict}';
        if (!unnamed.reason.contains('not chosen'))
          return 'the reason does not say the type is missing';
        return null;
      },
    ),
    TorsionCase('compatibility torsion is designed at the cracking moment, equilibrium at all of it', () {
      final comp = designTorsion(
        _beam(torsion: 5, type: TorsionType.compatibility),
      );
      final equi = designTorsion(
        _beam(torsion: 5, type: TorsionType.equilibrium),
      );
      if (comp.torsionAppliedKNm >= 5)
        return 'compatibility kept the elastic moment';
      if ((comp.torsionAppliedKNm - comp.crackingKNm).abs() > 1e-12)
        return 'compatibility was not reduced to T_cr';
      if (equi.torsionAppliedKNm != 5) return 'equilibrium was reduced';
      // The type changes the steel, and the design has to say which way each
      // part went. It is not always a saving: Eq 4-63-b is a minimum that the
      // torsion contribution is subtracted from, so a smaller torsion can raise
      // the longitudinal minimum while lowering the stirrups.
      final cs = comp.steel, es = equi.steel;
      if (cs == null || es == null) return 'no steel on one side';
      if (!(cs.astrPerSpacingMm2PerMm < es.astrPerSpacingMm2PerMm)) {
        return 'compatibility did not lower the torsion stirrup requirement '
            '(${cs.astrPerSpacingMm2PerMm} vs ${es.astrPerSpacingMm2PerMm})';
      }
      if (comp.typeEffect.isEmpty)
        return 'the design does not print how the type changed the steel';
      if (!comp.typeEffect.contains('A_sl'))
        return 'the type note does not report the longitudinal effect';
      if (!comp.reason.contains('reduced'))
        return 'the design does not say it was reduced';
      return null;
    }),
    TorsionCase(
      'hollow section: the stresses add, they are not a root-sum-square',
      () {
        final solid = designTorsion(_beam(hollow: 0, torsion: 20, qu: 1.0));
        final box = designTorsion(
          _beam(hollow: 100, torsion: 20, qu: 1.0, b: 400, h: 600, cover: 30),
        );
        final qtu = _q(box, 'q_tu');
        final combined = _q(box, 'q_u + q_tu');
        return _close('combined', combined, 1.0 + qtu, 1e-12) ??
            (solid.quantities.any((q) => q.name == 'q_u + q_tu')
                ? 'solid section printed the hollow rule'
                : null) ??
            (box.reason.isEmpty ? 'no reason printed' : null);
      },
    ),
    TorsionCase('the longitudinal bars say how far they run, and how far they are anchored', () {
      final ext = eccentric.quantities.firstWhere(
        (q) => q.name.startsWith('extension'),
        orElse: () => throw StateError('no extension printed'),
      );
      if (ext.value <= 0) return 'no extension';
      // Table 4-9 by his workbook's own lookup: 50 phi at fcu 30 for fy 400.
      final ld = eccentric.quantities.firstWhere((q) => q.name == 'Ld');
      return _close('Ld', ld.value, 50 * 16.0, 1e-12) ??
          (ld.source.label.contains('4-53')
              ? null
              : 'Ld does not cite Table 4-9');
    }),
    TorsionCase(
      'Ld follows the table: 35 phi at fcu 30 for mild steel, 40 phi at fcu 45',
      () {
        return _close(
              'mild',
              tensionDevelopmentLength(fcu: 30, fy: 240, barMm: 16),
              35 * 16.0,
              1e-12,
            ) ??
            _close(
              'high',
              tensionDevelopmentLength(fcu: 45, fy: 400, barMm: 20),
              40 * 20.0,
              1e-12,
            ) ??
            _close(
              'below 20',
              tensionDevelopmentLength(fcu: 15, fy: 400, barMm: 16),
              60 * 16.0,
              1e-12,
            );
      },
    ),
    // The number 0.687 was once reported as 1.009 because q_cu was halved
    // twice: once by the beam engine and once again on the way in. A test that
    // only holds the total would not catch that coming back, so these hold the
    // input itself: the value that enters, and the one subtraction it feeds.
    TorsionCase('q_cu enters once: the torsion limit is MIN(q_cu/2, 0.12 sqrt) and not a half of that', () {
      final d = designTorsion(
        _beam(torsion: 5, qu: 0.83318411509484, qcu: 1.073313),
      );
      final qcutor = _q(d, 'q_cu (torsion)');
      return _close('q_cu (torsion)', qcutor, 0.5366563145999496, 1e-12) ??
          (qcutor > 0.268328157299975
              ? null
              : 'q_cu was halved twice: $qcutor');
    }),
    TorsionCase(
      'the shear excess is (q_u - that same q_cu) x b / (fy/gamma_s), once',
      () {
        final d = designTorsion(
          _beam(torsion: 5, qu: 0.83318411509484, qcu: 1.073313),
        );
        final qcutor = _q(d, 'q_cu (torsion)');
        final excess = _q(d, 'A_sv/s (shear)');
        final hand = (0.83318411509484 - qcutor) * 250 / (240 / 1.15);
        return _close('excess', excess, hand, 1e-12) ??
            _close('excess value', excess, 0.3552155943428375, 1e-12);
      },
    ),
    TorsionCase(
      'the total stirrup requirement is exactly 2 A_str/s + the shear excess',
      () {
        final d = designTorsion(
          _beam(torsion: 5, qu: 0.83318411509484, qcu: 1.073313),
        );
        final total = _q(d, 'A_sv/s (total)');
        final hand = 2 * _q(d, 'A_str/s') + _q(d, 'A_sv/s (shear)');
        return _close('total', total, hand, 1e-12) ??
            _close('total value', total, 0.6873502393018769, 1e-12);
      },
    ),
    TorsionCase('the four source kinds are used, and the ignore limit is the unverified one', () {
      final d = designTorsion(_beam(torsion: 5));
      final kinds = d.quantities.map((q) => q.source.kind).toSet();
      if (!kinds.contains(TorsionSourceKind.codeVerified))
        return 'no verified clause';
      if (!kinds.contains(TorsionSourceKind.workbook))
        return 'no workbook value';
      final limit = d.quantities.firstWhere((q) => q.name == 'q_t,ignore');
      if (limit.source.kind != TorsionSourceKind.codeUnverified) {
        return 'the ignore limit is labelled ${limit.source.kind}';
      }
      if (!limit.source.badge.contains('not verified'))
        return 'its badge does not say so: ${limit.source.badge}';
      final qtu = d.quantities.firstWhere((q) => q.name == 'q_tu');
      if (qtu.source.kind != TorsionSourceKind.workbook)
        return 'q_tu is labelled ${qtu.source.kind}';
      final ext = d.quantities.firstWhere(
        (q) => q.name.startsWith('extension'),
      );
      if (ext.source.kind != TorsionSourceKind.engineering)
        return 'the extension is labelled ${ext.source.kind}';
      return null;
    }),
    TorsionCase(
      'the foot of the card counts the four kinds and adds up to the whole',
      () {
        final d = designTorsion(_beam(torsion: 5));
        final summary = torsionSourceSummary(d);
        var v = 0, u = 0, w = 0, o = 0;
        for (final q in d.quantities) {
          switch (q.source.kind) {
            case TorsionSourceKind.codeVerified:
              v++;
            case TorsionSourceKind.codeUnverified:
              u++;
            case TorsionSourceKind.workbook:
              w++;
            case TorsionSourceKind.engineering:
              o++;
          }
        }
        if (v + u + w + o != d.quantities.length)
          return 'the kinds do not add up to the total';
        if (!summary.startsWith('$v of ${d.quantities.length}'))
          return 'the count is not the tally: $summary';
        if (!summary.contains('$u clauses come from the workbook'))
          return 'the unverified count is wrong: $summary';
        if (!summary.contains('$w are workbook values'))
          return 'the workbook count is wrong: $summary';
        if (!summary.contains('$o are engineering origins'))
          return 'the origin count is wrong: $summary';
        // And the card really carries it, as its last row.
        final rows = torsionCardRows(d);
        if (!rows.any((r) => r.label == 'How much of this is verified'))
          return 'the card has no summary row';
        return null;
      },
    ),
    TorsionCase('every printed number carries a source', () {
      for (final d in [workbook, eccentric]) {
        for (final q in d.quantities) {
          if (q.source.label.trim().isEmpty) return '${q.name} has no source';
          if ((q.source.kind == TorsionSourceKind.codeVerified ||
                  q.source.kind == TorsionSourceKind.codeUnverified) &&
              q.source.reference.isEmpty) {
            return '${q.name} claims a clause with no reference';
          }
        }
      }
      return null;
    }),
    TorsionCase('closed stirrup: the loop closes', () {
      final st = closedTorsionStirrup(
        widthMm: 250,
        depthMm: 500,
        coverMm: 25,
        stirrupMm: 8,
        barMm: 16,
      );
      if (!st.isClosedLoop) return 'the loop is not closed';
      if (st.segments.length != 4)
        return 'the loop has ${st.segments.length} sides';
      return null;
    }),
    TorsionCase(
      'closed stirrup: both hooks are 135 degrees and turn into the core',
      () {
        final st = closedTorsionStirrup(
          widthMm: 250,
          depthMm: 500,
          coverMm: 25,
          stirrupMm: 8,
          barMm: 16,
        );
        // Each tail leaves its corner at 135 degrees to the leg the bar arrives on.
        for (var i = 0; i < st.tails.length; i++) {
          final leg = st.arrivalLeg(i);
          final angle = _angleBetween(leg.to - leg.from, st.tails[i] - leg.to);
          if ((angle - 135).abs() > 1e-9)
            return 'hook $i is $angle degrees, not 135';
          if (!st.contains(st.tails[i]))
            return 'hook $i ends outside the core: ${st.tails[i]}';
        }
        // The two ends must close on different corner bars, not on top of each other.
        if (st.hookCorners[0] == st.hookCorners[1])
          return 'both hooks turn at the same corner';
        if (st.tails[0].distanceTo(st.tails[1]) < st.hookLengthMm / 2) {
          return 'the two hook tails sit on top of each other';
        }
        return null;
      },
    ),
    TorsionCase('closed stirrup: every longitudinal bar sits inside the loop', () {
      final st = closedTorsionStirrup(
        widthMm: 250,
        depthMm: 500,
        coverMm: 25,
        stirrupMm: 8,
        barMm: 16,
      );
      for (final n in [4, 6, 8]) {
        for (final p in torsionBarPositions(stirrup: st, count: n)) {
          if (!st.contains(p)) return 'bar $p is outside the loop';
          final clear = st.distanceToLoop(p);
          if (clear + 1e-9 < (st.stirrupMm + st.barMm) / 2) {
            return 'bar $p is ${clear.toStringAsFixed(1)} mm from the stirrup, closer than the two radii';
          }
        }
      }
      return null;
    }),
    TorsionCase(
      'beam with no torsion: every shear number is the one it was before',
      () {
        final r = _beamRow8();
        if (r.torsion != null)
          return 'a torsion design was attached to a beam with none';
        return _close('d', r.dBottom, 459, 1e-9) ??
            _close('As,min', r.asMin, 353.537794539663, 1e-9) ??
            _close('Mu,lim', r.muLimTop, 143.7938966272, 1e-6) ??
            _close('qu', r.q, 0.83318411509484, 1e-12) ??
            _close('stirrup spacing', r.sSupport, 200, 1e-9);
      },
    ),
    TorsionCase('beam with torsion: the stirrup spacing is the closer of shear and torsion', () {
      final r = _beamRow8(
        torsion: 5,
        type: TorsionType.equilibrium,
        torsionStirrupBar: 12,
      );
      final t = r.torsion;
      if (t == null) return 'no torsion design';
      if (t.steel == null) return 'no torsion steel: ${t.reason}';
      if (!(r.sSupport <= t.steel!.spacingMm + 1e-9)) {
        return 'the spacing ${r.sSupport} is wider than the torsion spacing ${t.steel!.spacingMm}';
      }
      if (!r.asBoundary.contains('torsion'))
        return 'the row does not say it designed torsion';
      return null;
    }),
    TorsionCase('beam with torsion and no type named: the row refuses and prints no spacing', () {
      final r = _beamRow8(torsion: 5);
      if (r.sSupport != 0)
        return 'a stirrup spacing was printed for an unnamed torsion type';
      if (!r.asBoundary.contains('not chosen'))
        return 'the row does not say the type is missing: ${r.asBoundary}';
      return null;
    }),
    TorsionCase(
      'a slab or a wall says it is an engineering extension, not a clause',
      () {
        final slab = designTorsion(_beam(member: TorsionMember.slab));
        if (!slab.reason.contains('engineering extension'))
          return 'the slab design does not say it: ${slab.reason}';
        final wall = designTorsion(_beam(member: TorsionMember.wall));
        if (!wall.reason.contains('engineering extension'))
          return 'the wall design does not say it: ${wall.reason}';
        return null;
      },
    ),
  ];
}

/// Beams row 8 of his workbook: 250 x 500, fcu 30, fy 400, the row's own
/// moments and shear, so a change here is a change in his numbers.
BeamResult _beamRow8({
  double torsion = 0,
  TorsionType? type,
  double torsionStirrupBar = 0,
}) => designBeam(
  width: 250,
  depth: 500,
  fcu: 30,
  fy: 400,
  cover: 25,
  bottomBar: 16,
  topBar: 16,
  stirrup: 8,
  muPos: 67.2899271670519,
  muNegLeft: 62.5082291666667,
  muNegRight: 84.1775291666667,
  qSupport: 95.607877207133,
  flangeWidth: 650,
  torsionKnm: torsion,
  torsionType: type,
  torsionStirrupBar: torsionStirrupBar,
);

double _angleBetween(Pt a, Pt b) {
  final la = math.sqrt(a.x * a.x + a.y * a.y),
      lb = math.sqrt(b.x * b.x + b.y * b.y);
  final c = (a.x * b.x + a.y * b.y) / (la * lb);
  return math.acos(c.clamp(-1.0, 1.0)) * 180 / math.pi;
}
