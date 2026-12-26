import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/aggregate_engine.dart';
import 'package:astruct/clear_spacing.dart';
import 'package:astruct/frame_joint_checks.dart';
import 'package:astruct/levels.dart';
import 'package:astruct/ribbed_slab.dart';
import 'package:astruct/seismic_engine.dart';
import 'package:astruct/load_chain.dart';
import 'package:astruct/pile_cap_engine.dart';
import 'package:astruct/slab_deflection.dart';
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/design/results_board.dart';
import 'package:astruct/results_board_feed.dart';

AggregateCheck _check({
  required CheckState state,
  double? limitMm = 20,
  bool missingInput = false,
}) => AggregateCheck(
  id: 'agg-1',
  title: 'nominal maximum aggregate size',
  actualMm: 20,
  limitMm: limitMm,
  clause: '4-2-1-1',
  page: '24',
  state: state,
  reason: 'the cover is not entered, so the limit is not computed',
  missingInput: missingInput,
);

void main() {
  test('a passed check keeps the engine verdict and draws its ceiling', () {
    final row = boardRowFromAggregate(_check(state: CheckState.pass));
    expect(row.state, BoardState.ok);
    expect(row.rule, BoardRule.ceiling);
    // The bar is the provided size over the limit it must stay under.
    expect(row.utilisation, closeTo(1.0, 1e-9));
    expect(row.maxLimit, '20.0 mm');
    expect(row.reason, isNull);
  });

  test('a review with an input missing is not computed, and says which input', () {
    final row = boardRowFromAggregate(
      _check(state: CheckState.review, limitMm: null, missingInput: true),
    );
    // REVIEW would say the print was read and the answer is doubtful. There is
    // no answer: nothing was computed.
    expect(row.state, BoardState.notComputed);
    expect(row.utilisation, isNull);
    expect(row.maxLimit, isNull);
    expect(row.reason, contains('cover'));
  });

  test('a review with the input present stays a review, with its reason', () {
    final row = boardRowFromAggregate(
      _check(state: CheckState.review, missingInput: false),
    );
    expect(row.state, BoardState.review);
    expect(row.reason, isNotNull);
  });

  test('the family is one row per check the engine produced', () {
    final rows = boardRowsFromAggregate([
      _check(state: CheckState.pass),
      _check(state: CheckState.fail),
    ]);
    expect(rows.length, 2);
    expect(rows.map((r) => r.state), [BoardState.ok, BoardState.fail]);
  });

  test('a cap check keeps its four verdicts, and not-applicable is not a gap', () {
    BoardCheck row(CapVerdict v) => boardRowFromCap(
      CapCheck(
        name: 'punching shear',
        verdict: v,
        demand: 1200,
        capacity: 1500,
        unit: 'kN',
        note: v == CapVerdict.notComputed
            ? 'the pile load is not computed'
            : null,
      ),
    );
    expect(row(CapVerdict.withinLimit).state, BoardState.ok);
    expect(row(CapVerdict.overLimit).state, BoardState.fail);
    // A check the element does not need is not a check that failed to compute.
    expect(row(CapVerdict.notApplicable).state, BoardState.notApplicable);
    expect(row(CapVerdict.notComputed).state, BoardState.notComputed);
    expect(row(CapVerdict.notComputed).reason, contains('pile load'));
    // A capacity is a floor: the demand has to reach it, and the bar is the
    // share of it the demand takes.
    expect(row(CapVerdict.withinLimit).rule, BoardRule.floor);
    expect(row(CapVerdict.withinLimit).utilisation, closeTo(0.8, 1e-9));
  });

  test(
    'clear spacing is a floor, and a reviewed requirement is not computed',
    () {
      const ok = ClearSpacingCheck(clearMm: 30, barMm: 16, aggregateMm: 20);
      final row = boardRowFromClearSpacing(ok, label: 'top bars');
      expect(row.label, 'top bars');
      expect(row.rule, BoardRule.floor);
      expect(row.state, ok.pass ? BoardState.ok : BoardState.fail);
      // The bar is the required gap over the one the steel leaves.
      if (!ok.requirement.review) {
        expect(row.utilisation, closeTo(ok.requirement.requiredMm / 30, 1e-9));
      }
    },
  );

  test('a level check that cannot be made is not computed, not a review', () {
    BoardCheck row(bool? ok) => boardRowFromLevel(
      LevelCheck(
        name: 'ground floor level',
        ok: ok,
        detail: 'the datum is not entered',
      ),
    );
    expect(row(true).state, BoardState.ok);
    expect(row(false).state, BoardState.fail);
    expect(row(null).state, BoardState.notComputed);
    expect(row(null).reason, contains('datum'));
  });

  test(
    'a chain balance carries both sides, and fails outside the tolerance',
    () {
      final ok = boardRowFromChain(
        const ChainCheck(
          elementId: 'C5',
          inKN: 496.513,
          outKN: 496.513,
          note: 'the column',
        ),
      );
      expect(ok.state, BoardState.ok);
      expect(ok.value, contains('in'));
      final leak = boardRowFromChain(
        const ChainCheck(
          elementId: 'C5',
          inKN: 496.5,
          outKN: 400.0,
          note: '96.5 kN unaccounted',
        ),
      );
      expect(leak.state, BoardState.fail);
      expect(leak.reason, contains('unaccounted'));
      // No ratio, no bar: a balance is two sides, not a share of a limit.
      expect(leak.utilisation, isNull);
    },
  );

  test('a column dimension is a floor, and its bar is the required share', () {
    final row = boardRowFromColumnDimension(
      const ColumnDimensionCheck(
        leastMm: 500,
        requiredMm: 300,
        pass: true,
        line: 'C1',
      ),
    );
    expect(row.state, BoardState.ok);
    expect(row.rule, BoardRule.floor);
    expect(row.utilisation, closeTo(0.6, 1e-9));
    expect(row.label, contains('C1'));
  });

  test('a deflection is a ceiling, and its limit comes from the engine', () {
    final check = DeflectionCheck(
      deltaMm: 10.5,
      limit: const DeflectionLimit('total', 250, '4-74'),
      spanMm: 4725,
    );
    final row = boardRowFromDeflection(check);
    expect(row.rule, BoardRule.ceiling);
    // The limit printed is the engine's own span over its divisor, not a second
    // division here.
    expect(row.maxLimit, '${check.allowedMm.toStringAsFixed(2)} mm');
    expect(row.utilisation, closeTo(10.5 / check.allowedMm, 1e-9));
    expect(row.state, check.ok ? BoardState.ok : BoardState.fail);
    expect(row.note, contains('4-74'));
  });

  test('a stair check keeps the engine\'s two cells and draws no bar', () {
    final row = boardRowFromStair(
      const StairCheck(
        name: 'waist thickness',
        passes: true,
        detail: 'ok',
        source: 'cl 6-1-2',
        value: '140',
        limit: '120',
        atMost: false,
      ),
    );
    expect(row.state, BoardState.ok);
    expect(row.value, '140');
    expect(row.minLimit, '120');
    // The engine formatted both cells; a bar from re-parsing them would be a
    // second computation of a number it already decided.
    expect(row.utilisation, isNull);
    final na = boardRowFromStair(
      const StairCheck(
        name: 'landing beam',
        passes: true,
        detail: 'no landing beam on this flight',
        source: '',
        notApplicable: true,
      ),
    );
    expect(na.state, BoardState.notApplicable);
  });

  test(
    'the joint keeps five outcomes apart, and advisory is not a failure',
    () {
      BoardCheck row(FrameJointCheckState st) => boardRowFromFrameJoint(
        FrameJointCheck(
          key: 'j1',
          item: 'a',
          text: 'the hoop spacing',
          state: st,
          note: 'the column bar diameter is not entered',
          value: 100,
          limit: 150,
          unit: 'mm',
          atMost: true,
        ),
      );
      expect(row(FrameJointCheckState.passed).state, BoardState.ok);
      expect(row(FrameJointCheckState.failed).state, BoardState.fail);
      // The clause prefers it. A recommendation not met is not a failed design.
      expect(row(FrameJointCheckState.advisory).state, BoardState.review);
      // Not asked of this member is not a pass.
      expect(
        row(FrameJointCheckState.notAsked).state,
        BoardState.notApplicable,
      );
      final nc = row(FrameJointCheckState.notComputed);
      expect(nc.state, BoardState.notComputed);
      expect(nc.reason, contains('bar diameter'));
      // A spacing is a ceiling.
      expect(row(FrameJointCheckState.passed).rule, BoardRule.ceiling);
    },
  );

  test('a ribbed span that cannot be built fails, and says why', () {
    final bad = boardRowFromRibbedSpan(
      const RibbedSpanCheck(
        clearSpanM: 6.2,
        ccSpanM: 6.0,
        effectiveSpanM: 6.0,
        governedBy: 'cl 6-2-1-1-1',
        impossible: true,
        inconsistent: false,
      ),
    );
    expect(bad.state, BoardState.fail);
    expect(bad.reason, contains('cannot be built'));
    final ok = boardRowFromRibbedSpan(
      const RibbedSpanCheck(
        clearSpanM: 5.0,
        ccSpanM: 5.25,
        effectiveSpanM: 5.13,
        governedBy: 'clear span plus bearing',
        impossible: false,
        inconsistent: false,
      ),
    );
    expect(ok.state, BoardState.ok);
  });

  test('a seismic factor is a floor and a drift is a ceiling', () {
    const factor = SeismicCheck(
      key: 'k1',
      text: 'overturning factor',
      clause: '8-8-2-4',
      page: 'p.151',
      value: 1.62,
      limit: 1.50,
      atLeast: true,
    );
    final f = boardRowFromSeismic(factor);
    expect(f.rule, BoardRule.floor);
    expect(f.state, BoardState.ok);
    expect(f.utilisation, closeTo(1.50 / 1.62, 1e-9));
    const drift = SeismicCheck(
      key: 'k2',
      text: 'drift',
      clause: '8-8-2-4',
      page: 'p.151',
      value: 0.012,
      limit: 0.010,
    );
    final d = boardRowFromSeismic(drift);
    expect(d.rule, BoardRule.ceiling);
    expect(d.state, BoardState.fail);
  });

  test('a stability factor with no required value is not computed', () {
    final rows = boardRowsFromStability(
      const StabilityCheck(
        overturningKNm: 1200,
        resistingKNm: 2000,
        overturningFactor: 1.667,
        requiredOverturning: null,
        slidingKN: 400,
        frictionKN: 900,
        slidingFactor: 2.25,
        requiredSliding: 1.5,
      ),
    );
    expect(rows.length, 2);
    expect(rows[0].state, BoardState.notComputed);
    expect(rows[0].reason, contains('required'));
    expect(rows[1].state, BoardState.ok);
  });
}
