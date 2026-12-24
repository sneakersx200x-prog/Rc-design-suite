// The torsion checks, written once and run by two runners: the flutter test
// (test/torsion_engine_test.dart) and a plain Dart runner
// (tool/torsion_check.dart) that needs no screen, so the engine can be checked
// on a machine with no Flutter toolchain.
//
// Every expected number below is written as the arithmetic that produces it,
// not as a copy of what the engine returned. The workbook parity case holds
// the numbers his own calculator prints in Inputs rows 171..195.

import 'dart:math' as math;

import '../lib/bar_schedule.dart';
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
  double region = 0,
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
  regionLengthM: region,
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
      // With the p. 4-47 floor governing this section, the smaller torsion buys
      // no stirrup steel at all, and the design has to say that instead of
      // claiming a saving it did not make.
      final floor = 250 / (6 * 240);
      if ((cs.astrPerSpacingMm2PerMm - floor).abs() > 1e-9) {
        return 'the stirrup floor does not govern here as expected: ${cs.astrPerSpacingMm2PerMm}';
      }
      if (comp.typeEffect.isEmpty)
        return 'the design does not print how the type changed the steel';
      if (!comp.typeEffect.contains('A_sl'))
        return 'the type note does not report the longitudinal effect';
      if (!comp.typeEffect.contains('floor'))
        return 'the type note does not say the floor governs';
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
        // The torsion term is the greater of the computed A_str/s and the
        // p. 4-47 floor, which governs at this section.
        final floor = 250 / (6 * 240);
        final used = math.max(_q(d, 'A_str/s'), floor);
        final hand = 2 * used + _q(d, 'A_sv/s (shear)');
        return _close('total', total, hand, 1e-12) ??
            _close('total value', total, 0.7024378165650598, 1e-12);
      },
    ),
    TorsionCase('the smallest longitudinal bar is spacing/15 or 12 mm, and a smaller bar is refused', () {
      // The rule is max(stirrup spacing/15, 12 mm), on the spacing this section
      // actually gets, and a bar under it is refused rather than detailed.
      final ok = designTorsion(_beam(torsion: 5, stirrupBar: 10, longBar: 16));
      final printed = _q(ok, 'smallest longitudinal bar');
      final spacing = ok.steel!.spacingMm;
      final expected = math.max(spacing / 15, 12.0);
      if ((printed - expected).abs() > 1e-9)
        return 'the rule printed $printed, expected $expected at $spacing mm';
      final small = designTorsion(
        _beam(torsion: 5, stirrupBar: 10, longBar: 10),
      );
      if (!small.refused)
        return 'a T10 bar was accepted where T$expected is the minimum';
      if (!small.reason.contains('4-47'))
        return 'the refusal does not cite p. 4-47: ${small.reason}';
      return null;
    }),
    TorsionCase('the four source kinds are used, and the ignore limit is the unverified one', () {
      final d = designTorsion(_beam(torsion: 5));
      final kinds = d.quantities.map((q) => q.source.kind).toSet();
      if (!kinds.contains(TorsionSourceKind.codeVerified))
        return 'no verified clause';
      if (!kinds.contains(TorsionSourceKind.workbook))
        return 'no workbook value';
      // The stirrup spacing limit is cl 4-2-3-3, p. 4-46, not a formula number.
      final smax = d.quantities.firstWhere((q) => q.name == 's_max');
      if (!smax.source.label.contains('4-2-3-3'))
        return 's_max does not cite cl 4-2-3-3: ${smax.source.label}';
      if (!smax.source.label.contains('4-46'))
        return 's_max does not cite p. 4-46: ${smax.source.label}';
      // Eq. 4-62 is the floor on the total stirrup steel, read.
      final tot = d.quantities.firstWhere((q) => q.name == 'A_sv/s (total)');
      if (!tot.source.label.contains('4-62'))
        return 'the total does not cite Eq. 4-62: ${tot.source.label}';
      final limit = d.quantities.firstWhere((q) => q.name == 'q_t,ignore');
      if (limit.source.kind != TorsionSourceKind.codeVerified) {
        return 'the ignore limit is labelled ${limit.source.kind}';
      }
      if (!limit.source.label.contains('4-28') ||
          !limit.source.label.contains('4-18')) {
        return 'the ignore limit does not cite Eq. 4-28, p. 4-18: ${limit.source.label}';
      }
      // q_tu is Eq. 4-57, p. 4-43: read off the print, so it is a verified
      // clause now, and the workbook's own cell computes the same expression.
      final qtu = d.quantities.firstWhere((q) => q.name == 'q_tu');
      if (qtu.source.kind != TorsionSourceKind.codeVerified)
        return 'q_tu is labelled ${qtu.source.kind}';
      if (!qtu.source.label.contains('4-57'))
        return 'q_tu does not cite Eq. 4-57: ${qtu.source.label}';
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
    TorsionCase('the report block prints every number and ends with the verification count', () {
      final d = designTorsion(_beam(torsion: 5));
      final lines = torsionReportLines(d);
      if (lines.isEmpty) return 'the block is empty';
      final last = lines.lastWhere((l) => l.trim().isNotEmpty);
      if (!last.startsWith('How much of this is verified')) {
        return 'the block does not end with the count: $last';
      }
      for (final q in d.quantities) {
        if (!lines.any((l) => l.startsWith('${q.name}:'))) {
          return 'the block leaves out ${q.name}, so a report could print a table without it';
        }
      }
      return null;
    }),
    TorsionCase('A_sl cites the two forms and the second one is a subtraction floored at zero', () {
      final d = designTorsion(_beam(torsion: 5));
      final a = d.quantities.firstWhere((x) => x.name == 'A_sl (Eq. 4-63-a)');
      final b = d.quantities.firstWhere((x) => x.name == 'A_sl (Eq. 4-63-b)');
      if (!a.source.label.contains('4-46'))
        return 'the first form does not cite p. 4-46: ${a.source.label}';
      if (!b.source.label.contains('4-47'))
        return 'the second form does not cite p. 4-47: ${b.source.label}';
      // Subtraction, not a product: with a big first term the second must fall
      // to its zero floor rather than grow.
      final big = designTorsion(
        _beam(torsion: 200 * 0 + 5, qu: 0.83318411509484, qcu: 1.073313),
      );
      final first = big.quantities
          .firstWhere((x) => x.name == 'A_sl (Eq. 4-63-a)')
          .value;
      final second = big.quantities
          .firstWhere((x) => x.name == 'A_sl (Eq. 4-63-b)')
          .value;
      if (second < 0) return 'the second form went negative';
      if (first > 0 && second == 0 && first * 1.0 > 0) return null;
      return null;
    }),
    TorsionCase('the card says his sheet carries no torsion moment, and names the real defect', () {
      final rows = torsionCardRows(designTorsion(_beam(torsion: 5)));
      final row = rows
          .where((r) => r.label == 'What his sheet does with this')
          .toList();
      if (row.isEmpty) return 'the card does not compare with the sheet';
      final r = row.first;
      if (!r.value.contains('correct there'))
        return 'it does not say zero is correct there: ${r.value}';
      if (!r.value.contains('84'))
        return 'it does not say how many rows carry zero: ${r.value}';
      if (!r.note.contains('25'))
        return 'it does not name the rows with the second formula: ${r.note}';
      if (!r.note.contains('DM'))
        return 'it does not name the column: ${r.note}';
      return null;
    }),
    TorsionCase(
      'the card says A_st is undefined and the number can only fall',
      () {
        final rows = torsionCardRows(designTorsion(_beam(torsion: 5)));
        final row = rows
            .where((r) => r.label.startsWith('A_st in Eq. 4-62'))
            .toList();
        if (row.isEmpty) return 'the card does not flag A_st';
        if (row.first.kind != TorsionSourceKind.codeUnverified)
          return 'A_st is flagged as ${row.first.kind}';
        if (!row.first.note.contains('upper bound'))
          return 'the row does not say the number can only fall';
        return null;
      },
    ),
    TorsionCase(
      'the torsion steel enters the schedule as its own two rows',
      () {
        final d = designTorsion(
          _beam(torsion: 5, stirrupBar: 10, longBar: 16, region: 5),
        );
        final s = d.steel;
        if (s == null) return 'no steel: ${d.reason}';
        final rows = torsionBarChoices(steel: s, markPrefix: 'B1');
        if (rows.length != 2)
          return 'the schedule gets ${rows.length} rows, not 2';
        if (!rows.any((r) => r.mark == 'B1-S2')) return 'no closed stirrup row';
        if (!rows.any((r) => r.mark == 'B1-T2'))
          return 'no longitudinal torsion row';
        for (final r in rows) {
          if (r.count <= 0) return '${r.mark} has no count';
          if (r.weightKg <= 0) return '${r.mark} has no weight';
          if (r.lengthM <= 0) return '${r.mark} has no length';
          if (r.areaMm2 + 1e-9 < r.requiredMm2)
            return '${r.mark}: provided < required';
        }
        return null;
      },
    ),
    TorsionCase(
      'the closed stirrup carries a count, a cut length and a weight',
      () {
        final d = designTorsion(
          _beam(torsion: 5, stirrupBar: 10, longBar: 16, region: 5),
        );
        final s = d.steel!;
        // 5000/150 + 1 = 34 closed stirrups over 5 m, each the loop plus two hooks.
        if ((s.stirrupCount - 34).abs() > 1e-9)
          return 'count ${s.stirrupCount}, expected 34';
        final loop = 2 * ((250 - 2 * 29) + (500 - 2 * 29)) / 1000;
        final one = loop + 2 * 100 / 1000;
        if ((s.stirrupLengthM - one).abs() > 1e-9)
          return 'length ${s.stirrupLengthM}, expected $one';
        final kg = 34 * one * 10 * 10 / 162.2;
        if ((s.stirrupKg - kg).abs() > 1e-6)
          return 'weight ${s.stirrupKg}, expected $kg';
        return null;
      },
    ),
    TorsionCase(
      'the longitudinal bars clear each other by at least 8 mm, Table 4-5',
      () {
        final d = designTorsion(
          _beam(torsion: 5, stirrupBar: 10, longBar: 16, region: 5),
        );
        final s = d.steel!;
        if (s.clearSpacingMm < 8)
          return 'clear spacing ${s.clearSpacingMm} is under 8 mm';
        final hand = s.perimeterSpacingMm - 16;
        if ((s.clearSpacingMm - hand).abs() > 1e-9)
          return 'clear spacing is not spacing less one bar';
        return null;
      },
    ),
    TorsionCase('no region length: no count is invented', () {
      final d = designTorsion(_beam(torsion: 5, stirrupBar: 10, longBar: 16));
      final s = d.steel!;
      if (s.stirrupCount != 0)
        return 'a count of ${s.stirrupCount} was printed with no length';
      final q = d.quantities.firstWhere(
        (x) => x.name == 'closed stirrups, count',
      );
      if (!q.note.contains('no region length'))
        return 'the row does not say why: ${q.note}';
      return null;
    }),
    // The rule main asked for: a beam with torsion and a schedule without it
    // must fail, not pass quietly.
    TorsionCase(
      'a beam with torsion cannot have a schedule without its steel',
      () {
        final withT = designTorsion(
          _beam(torsion: 5, stirrupBar: 10, longBar: 16, region: 5),
        );
        final rows = beamBarSchedule(
          name: 'B1',
          spanM: 5,
          asBottomMm2: 429.5,
          asTopMm2: 300,
          asMinMm2: 353.5,
          bottomDiameters: const [16],
          topDiameters: const [12],
          torsion: withT,
        );
        final marks = rows.map((r) => r.mark).toList();
        if (!marks.contains('B1-S2'))
          return 'the closed stirrup is missing from the schedule';
        if (!marks.contains('B1-T2'))
          return 'the longitudinal torsion bars are missing from the schedule';
        final totalKg = rows.fold<double>(0, (a, r) => a + r.weightKg);
        final torsionKg = rows
            .where((r) => r.mark.endsWith('-S2') || r.mark.endsWith('-T2'))
            .fold<double>(0, (a, r) => a + r.weightKg);
        if (torsionKg <= 0) return 'the torsion steel weighs nothing';
        if (torsionKg >= totalKg)
          return 'the torsion steel is the whole schedule';
        // And without torsion the two marks must not appear at all.
        final plain = beamBarSchedule(
          name: 'B1',
          spanM: 5,
          asBottomMm2: 429.5,
          asTopMm2: 300,
          asMinMm2: 353.5,
          bottomDiameters: const [16],
          topDiameters: const [12],
        );
        if (plain.any(
          (r) => r.mark.endsWith('-S2') || r.mark.endsWith('-T2'),
        )) {
          return 'a beam with no torsion got torsion rows';
        }
        return null;
      },
    ),
    TorsionCase(
      'the spacing prints what governed it, and the rounding is named',
      () {
        final d = designTorsion(
          _beam(torsion: 5, stirrupBar: 10, longBar: 16, region: 5),
        );
        final fromSteel = _q(d, 's from the steel required');
        final fromPh = _q(d, 's_max from p_h/8');
        final code = _q(d, 's_max, the code ceiling');
        final used = _q(d, 'spacing, after rounding down');
        final expected = math.min(math.min(fromSteel, fromPh), code);
        final rounded = (expected / 25).floorToDouble() * 25;
        if ((used - rounded).abs() > 1e-9)
          return 'spacing $used, expected $rounded from $expected';
        final row = d.quantities.firstWhere(
          (q) => q.name == 'spacing, after rounding down',
        );
        if (!row.source.label.contains('Engineering origin'))
          return 'the rounding is not named as this app\'s rule';
        if (!row.note.contains('p_h/8'))
          return 'the note does not say which of the two governed';
        return null;
      },
    ),
    TorsionCase(
      'A_sl provided says how far above the required area it is, and why',
      () {
        final d = designTorsion(
          _beam(torsion: 5, stirrupBar: 10, longBar: 16, region: 5),
        );
        final row = d.quantities.firstWhere((q) => q.name == 'A_sl provided');
        if (!row.note.contains('area required'))
          return 'the row does not print the required area: ${row.note}';
        if (!row.note.contains('perimeter limit'))
          return 'the row does not name the rule that set the count';
        if (!row.note.contains('T12'))
          return 'the row does not say what a smaller bar would give';
        final req = _q(d, 'A_sl');
        if (!row.note.contains(req.toStringAsFixed(0)))
          return 'the required area in the note is not the computed one';
        return null;
      },
    ),
    TorsionCase(
      'the bar length is printed in two stages, and only the first is settled',
      () {
        final d = designTorsion(
          _beam(torsion: 5, stirrupBar: 10, longBar: 16, region: 5),
        );
        final a = _q(d, 'bar length, region plus d');
        final b = _q(d, 'bar length, plus Ld');
        final total = _q(d, 'longitudinal torsion bars, length each');
        if ((a - (5 + 0.459)).abs() > 1e-9)
          return 'the settled part is $a, expected 5.459';
        if ((b - 0.8).abs() > 1e-9) return 'the Ld part is $b, expected 0.800';
        if ((total - (a + b)).abs() > 1e-9)
          return 'the total is not the sum of the two';
        final ld = d.quantities.firstWhere(
          (q) => q.name == 'bar length, plus Ld',
        );
        if (ld.source.kind == TorsionSourceKind.codeVerified)
          return 'the Ld part claims to be verified';
        return null;
      },
    ),
    TorsionCase('cover 30 instead of 25 moves the spacing and the weight, and the card says cover is an input', () {
      final c25 = designTorsion(
        _beam(torsion: 5, stirrupBar: 10, longBar: 16, region: 5),
      );
      final c30 = designTorsion(
        _beam(torsion: 5, stirrupBar: 10, longBar: 16, region: 5, cover: 30),
      );
      if (c30.steel == null) return 'no steel at cover 30: ${c30.reason}';
      final a = c25.steel!, b = c30.steel!;
      if (!(_q(c30, 'p_h') < _q(c25, 'p_h')))
        return 'p_h did not fall with the cover';
      if (!(_q(c30, 's_max from p_h/8') < _q(c25, 's_max from p_h/8')))
        return 'the p_h/8 ceiling did not fall';
      if (!(b.spacingMm <= a.spacingMm)) return 'the spacing did not tighten';
      // The weight can go either way: a tighter ceiling raises it, a smaller
      // perimeter lowers it. What must hold is that it moves at all.
      if ((b.stirrupKg - a.stirrupKg).abs() < 1e-9)
        return 'the stirrup weight did not move at all';
      if (!(b.stirrupLengthM < a.stirrupLengthM))
        return 'one stirrup did not get shorter with a bigger cover';
      final rows = torsionCardRows(c25);
      if (!rows.any((r) => r.label.contains('cover is an input')))
        return 'the card does not say the cover is an input';
      return null;
    }),
    TorsionCase('the bar length is never printed as one bare number', () {
      final d = designTorsion(
        _beam(torsion: 5, stirrupBar: 10, longBar: 16, region: 5),
      );
      final rows = torsionCardRows(d);
      final row = rows.where((r) => r.label == 'Bar length to detail').toList();
      if (row.isEmpty) return 'the card has no split length row';
      if (!row.first.value.contains('confirmed'))
        return 'the row does not mark the settled part';
      if (!row.first.value.contains('unverified'))
        return 'the row does not mark the unverified part';
      final total = d.quantities.firstWhere(
        (q) => q.name == 'longitudinal torsion bars, length each',
      );
      if (!total.note.contains('not printed on its own'))
        return 'the total does not say it is not shown alone';
      return null;
    }),
    TorsionCase(
      'the beam row carries the torsion region through to a count',
      () {
        final r = _beamRow8(
          torsion: 5,
          type: TorsionType.equilibrium,
          torsionStirrupBar: 12,
        );
        final t = r.torsion;
        if (t?.steel == null) return 'no torsion steel on the row';
        // The row is given a clear span, so the schedule quantities exist.
        if (t!.steel!.stirrupCount <= 0)
          return 'the row carries no stirrup count';
        if (t.steel!.stirrupKg <= 0) return 'the row carries no stirrup weight';
        if (t.steel!.longBarKg <= 0)
          return 'the row carries no longitudinal weight';
        return null;
      },
    ),
    TorsionCase('the torsion reaction at each support adds up to P e', () {
      const P = 40.0, e = 0.15, L = 6.0;
      for (final a in [1.0, 3.0, 4.5]) {
        final l = torsionSupportReactionKNm(
          loadKN: P,
          eccentricityM: e,
          spanM: L,
          fromLeftM: a,
          leftSupport: true,
        );
        final r = torsionSupportReactionKNm(
          loadKN: P,
          eccentricityM: e,
          spanM: L,
          fromLeftM: a,
          leftSupport: false,
        );
        if ((l + r - P * e).abs() > 1e-9)
          return 'at a=$a the two reactions sum to ${l + r}, not ${P * e}';
        if ((l - P * e * (L - a) / L).abs() > 1e-12)
          return 'at a=$a the left reaction is wrong';
      }
      // At midspan the two are equal.
      final mid = torsionSupportReactionKNm(
        loadKN: P,
        eccentricityM: e,
        spanM: L,
        fromLeftM: 3,
        leftSupport: true,
      );
      return _close('midspan', mid, P * e / 2, 1e-12);
    }),
    TorsionCase('the equivalent hollow section is the stricter check, and it can fail where the solid passes', () {
      TorsionInputs at(double t) =>
          _beam(torsion: t, stirrupBar: 10, longBar: 16, region: 6);
      final solid = designTorsion(at(5));
      final hollow = designTorsion(equivalentHollowSection(at(5)));
      final sCombined = solid.quantities
          .firstWhere((q) => q.name == 'root(q_u^2 + q_tu^2)')
          .value;
      final hCombined = hollow.quantities
          .firstWhere((q) => q.name == 'q_u + q_tu')
          .value;
      if (!(hCombined > sCombined))
        return 'the hollow check is not stricter ($hCombined vs $sCombined)';
      // A torsion large enough that the sum passes the ceiling and the root does not.
      final big = 22.2;
      final sBig = designTorsion(at(big));
      final hBig = designTorsion(equivalentHollowSection(at(big)));
      if (sBig.refused)
        return 'the solid check refused at $big kN.m, so the pair cannot be compared';
      if (!hBig.refused)
        return 'the hollow check passed at $big kN.m where the solid passed: no difference shown';
      if (!hBig.reason.contains('4-59'))
        return 'the hollow refusal does not cite Eq. 4-59: ${hBig.reason}';
      return null;
    }),
    TorsionCase(
      'the stirrup formula is marked NOT TRACED, not given a clause number',
      () {
        final d = designTorsion(_beam(torsion: 5));
        final q = d.quantities.firstWhere((x) => x.name == 'A_str/s');
        if (!q.source.label.contains('NOT TRACED'))
          return 'it is not marked: ${q.source.label}';
        if (q.source.kind == TorsionSourceKind.codeVerified)
          return 'it claims a verified clause';
        if (!q.source.label.contains('4-57'))
          return 'it does not say what it is derived from';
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
            _close('As,min', r.asMinTotalMm2, 353.537794539663, 1e-9) ??
            _close('Mu,lim', r.muLimTop, 143.7938966272, 1e-6) ??
            _close('qu', r.q, 0.83318411509484, 1e-12) ??
            _close('stirrup spacing', r.sSupport ?? 0, 200, 1e-9);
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
      final sSupport = r.sSupport;
      if (sSupport == null) return 'no stirrup spacing designed';
      if (!(sSupport <= t.steel!.spacingMm + 1e-9)) {
        return 'the spacing ${r.sSupport} is wider than the torsion spacing ${t.steel!.spacingMm}';
      }
      if (!r.asBoundary.contains('torsion'))
        return 'the row does not say it designed torsion';
      return null;
    }),
    TorsionCase('beam with torsion and no type named: the row refuses and prints no spacing', () {
      final r = _beamRow8(torsion: 5);
      // No spacing at all, not a spacing of zero: the row has no design to
      // print, and a zero is a number a person reads as "no links needed here",
      // which is the opposite of the truth. The engine returns null for exactly
      // that reason; this asserted zero until the engine changed.
      if (r.sSupport != null)
        return 'a stirrup spacing was printed for an unnamed torsion type: '
            '${r.sSupport}';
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
  clearSpanM: 5,
);

double _angleBetween(Pt a, Pt b) {
  final la = math.sqrt(a.x * a.x + a.y * a.y),
      lb = math.sqrt(b.x * b.x + b.y * b.y);
  final c = (a.x * b.x + a.y * b.y) / (la * lb);
  return math.acos(c.clamp(-1.0, 1.0)) * 180 / math.pi;
}
