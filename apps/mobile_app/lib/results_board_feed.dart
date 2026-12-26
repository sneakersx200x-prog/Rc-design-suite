// The board's rows, taken from the engines that computed them.
//
// The board draws a row; it does not decide what a row says. Every row here is
// one engine's own check, mapped to the board's shape: the engine keeps the
// verdict, the number and the reason it could not compute one, and this file
// only translates. A board that recomputed a ratio would be the second place a
// verdict is decided, and the two disagree the first time one is edited.
//
// One family at a time, because the engines do not share a check type. The
// pattern is the same for each: `boardRowsFromX` returns one row per check the
// engine produced, and an empty list means the engine produced none - which the
// board must print as a row that says so, never as a silent gap.

import 'aggregate_engine.dart';
import 'clear_spacing.dart';
import 'design/results_board.dart';
import 'frame_joint_checks.dart';
import 'levels.dart';
import 'ribbed_slab.dart';
import 'seismic_engine.dart';
import 'slab_deflection.dart';
import 'stair_detailing.dart';
import 'load_chain.dart';
import 'pile_cap_engine.dart';

/// One aggregate check, as a board row.
///
/// The aggregate limits are ceilings: the bar is the provided size over the
/// limit it must stay under, and the row says "of allowed" rather than "of
/// available" so the number under the bar is not read as capacity left.
BoardCheck boardRowFromAggregate(AggregateCheck check) {
  final limit = check.limitMm;
  final state = switch (check.state) {
    CheckState.pass => BoardState.ok,
    CheckState.fail => BoardState.fail,
    // A review with an input missing has no verdict at all: the number the
    // check is about was never computed, and printing REVIEW would say the
    // print was read and the result is doubtful. The reason names the input.
    CheckState.review =>
      check.missingInput ? BoardState.notComputed : BoardState.review,
  };
  return BoardCheck(
    label: check.title,
    value: '${check.actualMm.toStringAsFixed(1)} mm',
    maxLimit: limit == null ? null : '${limit.toStringAsFixed(1)} mm',
    utilisation: limit == null || limit <= 0 ? null : check.actualMm / limit,
    rule: BoardRule.ceiling,
    providedValue: check.actualMm,
    requiredValue: limit,
    state: state,
    reason: check.state == CheckState.review ? check.reason : null,
    note: 'cl ${check.clause} · p ${check.page}',
  );
}

/// The aggregate family's rows, in the engine's own order.
List<BoardCheck> boardRowsFromAggregate(Iterable<AggregateCheck> checks) => [
  for (final c in checks) boardRowFromAggregate(c),
];

/// One pile-cap check, as a board row.
///
/// The cap engine already carries the four verdicts a board row needs, so this
/// is a rename and nothing else. `notApplicable` keeps its own state: a check
/// the element does not need is not a check that failed to compute, and the
/// screen must not send him looking for a number that was never wanted.
BoardCheck boardRowFromCap(CapCheck check) {
  final state = switch (check.verdict) {
    CapVerdict.withinLimit => BoardState.ok,
    CapVerdict.overLimit => BoardState.fail,
    CapVerdict.notComputed => BoardState.notComputed,
    CapVerdict.notApplicable => BoardState.notApplicable,
  };
  final demand = check.demand;
  final capacity = check.capacity;
  return BoardCheck(
    label: check.name,
    value: demand == null ? null : '${demand.toStringAsFixed(1)} ${check.unit}',
    minLimit: capacity == null
        ? null
        : '${capacity.toStringAsFixed(1)} ${check.unit}',
    utilisation: check.ratio,
    rule: BoardRule.floor,
    providedValue: demand,
    requiredValue: capacity,
    state: state,
    // A row with no verdict says why, whether the reason is a missing input or
    // an element this check does not apply to.
    reason: state == BoardState.ok ? null : check.note,
  );
}

List<BoardCheck> boardRowsFromCap(Iterable<CapCheck> checks) => [
  for (final c in checks) boardRowFromCap(c),
];

/// One clear-spacing row, as a board row.
///
/// The spacing rule is a floor: the gap must reach the required distance. A
/// requirement still under review has no required distance to reach, so the row
/// is notComputed with the engine's own note rather than a pass on a limit
/// nobody computed.
BoardCheck boardRowFromClearSpacing(ClearSpacingCheck check, {String? label}) {
  final req = check.requirement;
  return BoardCheck(
    label: label ?? 'clear spacing',
    value: '${mmText(check.clearMm)} mm',
    minLimit: req.review ? null : '${mmText(req.requiredMm)} mm',
    utilisation: req.review || req.requiredMm <= 0
        ? null
        : req.requiredMm / check.clearMm,
    rule: BoardRule.floor,
    providedValue: check.clearMm,
    requiredValue: req.review ? null : req.requiredMm,
    state: req.review
        ? BoardState.notComputed
        : (check.pass ? BoardState.ok : BoardState.fail),
    reason: req.review ? req.note : null,
  );
}

List<BoardCheck> boardRowsFromClearSpacing(
  Iterable<ClearSpacingCheck> checks, {
  String Function(ClearSpacingCheck)? label,
}) => [
  for (final c in checks) boardRowFromClearSpacing(c, label: label?.call(c)),
];

/// One level check, as a board row.
///
/// `LevelCheck.ok` is null when the comparison cannot be made yet, which is
/// neither a pass nor a failure: the row is notComputed and the check's own
/// detail says what it is waiting for. It is never REVIEW, because REVIEW says
/// something was computed and is doubtful.
BoardCheck boardRowFromLevel(LevelCheck check) => BoardCheck(
  label: check.name,
  state: switch (check.ok) {
    true => BoardState.ok,
    false => BoardState.fail,
    null => BoardState.notComputed,
  },
  reason: check.ok == null ? check.detail : null,
  note: check.ok == null ? null : check.detail,
);

List<BoardCheck> boardRowsFromLevels(Iterable<LevelCheck> checks) => [
  for (final c in checks) boardRowFromLevel(c),
];

/// One chain balance, as a board row.
///
/// The chain's check is not a limit but a balance: what goes into an element
/// has to come out of it. There is no bar to draw, because there is no ratio -
/// the row carries the two sides and the difference, and its state is the
/// chain's own answer within the chain's own tolerance.
BoardCheck boardRowFromChain(ChainCheck check) => BoardCheck(
  label: 'balance ${check.elementId}',
  value:
      '${check.inKN.toStringAsFixed(3)} in / ${check.outKN.toStringAsFixed(3)} out',
  state: check.ok ? BoardState.ok : BoardState.fail,
  reason: check.ok ? null : check.note,
  note: check.ok ? check.note : null,
);

List<BoardCheck> boardRowsFromChain(Iterable<ChainCheck> checks) => [
  for (final c in checks) boardRowFromChain(c),
];

/// One column-dimension check, as a board row.
///
/// The engine compares a least dimension against a required one, so the rule is
/// a floor and the bar is the required share of what the column has.
BoardCheck boardRowFromColumnDimension(ColumnDimensionCheck check) =>
    BoardCheck(
      label: 'column ${check.line} least dimension',
      value: '${mmText(check.leastMm)} mm',
      minLimit: '${mmText(check.requiredMm)} mm',
      utilisation: check.requiredMm <= 0
          ? null
          : check.requiredMm / check.leastMm,
      rule: BoardRule.floor,
      providedValue: check.leastMm,
      requiredValue: check.requiredMm,
      state: check.pass ? BoardState.ok : BoardState.fail,
    );

List<BoardCheck> boardRowsFromColumnDimensions(
  Iterable<ColumnDimensionCheck> checks,
) => [for (final c in checks) boardRowFromColumnDimension(c)];

/// One deflection check, as a board row.
///
/// A deflection is a ceiling: the computed movement must not exceed the limit,
/// and the limit is the span over its divisor - the same number the row prints,
/// taken from the engine rather than divided again here.
BoardCheck boardRowFromDeflection(DeflectionCheck check) => BoardCheck(
  label: 'deflection (${check.limit.name})',
  value: '${check.deltaMm.toStringAsFixed(2)} mm',
  maxLimit: '${check.allowedMm.toStringAsFixed(2)} mm',
  utilisation: check.allowedMm <= 0 ? null : check.deltaMm / check.allowedMm,
  rule: BoardRule.ceiling,
  providedValue: check.deltaMm,
  requiredValue: check.allowedMm,
  state: check.ok ? BoardState.ok : BoardState.fail,
  note: 'eq ${check.limit.eq}',
);

List<BoardCheck> boardRowsFromDeflections(Iterable<DeflectionCheck> checks) => [
  for (final c in checks) boardRowFromDeflection(c),
];

/// One stair check, as a board row.
///
/// The stair's checks hand the board the two cells the tab prints, as words:
/// the rule that made them already formatted both sides, and a bar drawn by
/// re-parsing those strings would be a second computation of a number the
/// engine decided. So the row carries the two cells and no ratio.
BoardCheck boardRowFromStair(StairCheck check) {
  final state = check.notApplicable
      ? BoardState.notApplicable
      : (check.unverified
            ? BoardState.review
            : (check.passes ? BoardState.ok : BoardState.fail));
  return BoardCheck(
    label: check.name,
    value: check.value.isEmpty ? null : check.value,
    minLimit: check.atMost || check.limit.isEmpty ? null : check.limit,
    maxLimit: check.atMost && check.limit.isNotEmpty ? check.limit : null,
    rule: check.atMost ? BoardRule.ceiling : BoardRule.floor,
    state: state,
    reason: state == BoardState.ok ? null : check.detail,
    note: check.source.isEmpty ? null : check.source,
  );
}

List<BoardCheck> boardRowsFromStairs(Iterable<StairCheck> checks) => [
  for (final c in checks) boardRowFromStair(c),
];

/// One frame-joint comparison, as a board row.
///
/// The clause distinguishes five outcomes and the board keeps them apart:
/// passed, failed, advisory (the clause prefers it - a recommendation not met
/// is not a failed design), notAsked (the clause does not ask this of this
/// member, which is not a pass), and notComputed with the note naming the
/// missing input.
BoardCheck boardRowFromFrameJoint(
  FrameJointCheck check, {
  bool arabic = false,
}) {
  final state = switch (check.state) {
    FrameJointCheckState.passed => BoardState.ok,
    FrameJointCheckState.failed => BoardState.fail,
    FrameJointCheckState.advisory => BoardState.review,
    FrameJointCheckState.notAsked => BoardState.notApplicable,
    FrameJointCheckState.notComputed => BoardState.notComputed,
  };
  final value = check.value;
  final limit = check.limit;
  final unit = check.unit.isEmpty ? '' : ' ${check.unit}';
  String? fmt(double? v) =>
      v == null ? null : '${v.toStringAsFixed(check.decimals)}$unit';
  return BoardCheck(
    label: check.textIn(arabic: arabic),
    value: fmt(value),
    minLimit: check.atMost ? null : fmt(limit),
    maxLimit: check.atMost ? fmt(limit) : null,
    utilisation: value == null || limit == null || limit <= 0
        ? null
        : (check.atMost ? value / limit : limit / value),
    rule: check.atMost ? BoardRule.ceiling : BoardRule.floor,
    providedValue: value,
    requiredValue: limit,
    state: state,
    reason: state == BoardState.ok ? null : check.noteIn(arabic: arabic),
    note: 'cl ${check.clause} · ${check.page}',
  );
}

List<BoardCheck> boardRowsFromFrameJoints(
  Iterable<FrameJointCheck> checks, {
  bool arabic = false,
}) => [for (final c in checks) boardRowFromFrameJoint(c, arabic: arabic)];

/// The ribbed panel's span, as a board row.
///
/// The check has no pass flag of its own: it says whether the entered spans can
/// exist at all (`impossible`) or contradict the grid (`inconsistent`). Either
/// one is a failure of the input, not of the design, and the engine's caveat is
/// the reason the row carries.
BoardCheck boardRowFromRibbedSpan(RibbedSpanCheck check) {
  final bad = check.impossible || check.inconsistent;
  return BoardCheck(
    label: 'ribbed panel span',
    value: '${check.effectiveSpanM.toStringAsFixed(2)} m',
    state: bad ? BoardState.fail : BoardState.ok,
    reason: bad ? check.caveat : null,
    note: bad ? null : check.governedBy,
  );
}

List<BoardCheck> boardRowsFromRibbedSpans(Iterable<RibbedSpanCheck> checks) => [
  for (final c in checks) boardRowFromRibbedSpan(c),
];

/// One seismic check, as a board row.
///
/// `atLeast` is the engine saying which side the limit sits on: a factor that
/// must not fall below it (overturning, sliding) is a floor, a drift that must
/// not exceed it is a ceiling.
BoardCheck boardRowFromSeismic(SeismicCheck check) => BoardCheck(
  label: check.text,
  value: '${check.value.toStringAsFixed(3)}',
  minLimit: check.atLeast ? '${check.limit.toStringAsFixed(3)}' : null,
  maxLimit: check.atLeast ? null : '${check.limit.toStringAsFixed(3)}',
  utilisation: check.limit <= 0
      ? null
      : (check.atLeast ? check.limit / check.value : check.value / check.limit),
  rule: check.atLeast ? BoardRule.floor : BoardRule.ceiling,
  providedValue: check.value,
  requiredValue: check.limit,
  state: check.pass ? BoardState.ok : BoardState.fail,
  note: 'cl ${check.clause} · ${check.page}',
);

List<BoardCheck> boardRowsFromSeismic(Iterable<SeismicCheck> checks) => [
  for (final c in checks) boardRowFromSeismic(c),
];

/// The two global stability checks, as two board rows.
///
/// The factors are floors: they must not fall below the required value. A
/// required factor that is not stated leaves the row notComputed, never a pass
/// on a limit nobody set.
List<BoardCheck> boardRowsFromStability(StabilityCheck check) => [
  BoardCheck(
    label: 'overturning factor',
    value: check.overturningFactor.toStringAsFixed(3),
    minLimit: check.requiredOverturning?.toStringAsFixed(3),
    utilisation:
        check.requiredOverturning == null || check.requiredOverturning! <= 0
        ? null
        : check.requiredOverturning! / check.overturningFactor,
    rule: BoardRule.floor,
    providedValue: check.overturningFactor,
    requiredValue: check.requiredOverturning,
    state: switch (check.overturningPass) {
      true => BoardState.ok,
      false => BoardState.fail,
      null => BoardState.notComputed,
    },
    reason: check.overturningPass == null
        ? 'the required overturning factor is not stated'
        : null,
  ),
  BoardCheck(
    label: 'sliding factor',
    value: check.slidingFactor.toStringAsFixed(3),
    minLimit: check.requiredSliding?.toStringAsFixed(3),
    utilisation: check.requiredSliding == null || check.requiredSliding! <= 0
        ? null
        : check.requiredSliding! / check.slidingFactor,
    rule: BoardRule.floor,
    providedValue: check.slidingFactor,
    requiredValue: check.requiredSliding,
    state: switch (check.slidingPass) {
      true => BoardState.ok,
      false => BoardState.fail,
      null => BoardState.notComputed,
    },
    reason: check.slidingPass == null
        ? 'the required sliding factor is not stated'
        : null,
  ),
];
