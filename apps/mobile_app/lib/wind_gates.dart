// The checks that decide whether a table may be used at all, and the ones that
// decide which column of it is read.
//
// The difference is the whole of this file. d*sqrt(q) > 1/6 is one condition
// printed twice in the chapter, and it does two opposite jobs: in table (7-7),
// round the perimeter of a chimney, it decides whether the table applies, and a
// failure means the table is not valid and the calculation stops. In table
// (7-11), on a lattice frame, it decides which of two columns is read, and a
// failure means the lower column and the calculation carries on.
//
// One check, two declared behaviours. A program that writes one check with one
// behaviour either refuses a case the code allows or reads a table outside its
// own condition, and both are silent.
//
// A gate here is never a warning beside a number. It either stops the number
// from existing or changes which number exists.

import 'dart:math' as math;

import 'wind_tables.dart';

/// One check, its outcome, and what its outcome does.
class WindGate {
  const WindGate({
    required this.code,
    required this.what,
    required this.passed,
    required this.why,
    this.notComputed = false,
    this.clause = '',
    this.page = '',
    this.effect = '',
    this.blocks = true,
  });

  /// A stable name, so a test can assert which gate fired.
  final String code;

  /// The condition, in the code's terms.
  final String what;

  final bool passed;

  /// True when the gate had nothing to compare: h/d was not entered, so there
  /// is no ratio to hold against the table. A gate with nothing to compare is
  /// not a gate that failed - the caller paints it as a missing check and says
  /// which number it is waiting for.
  final bool notComputed;

  /// What the code says about the condition.
  final String why;

  final String clause;
  final String page;

  /// What a failure stops, or what it changes.
  final String effect;

  /// True when a failure stops the calculation. False when a failure changes
  /// which column is read and the calculation continues - which is the
  /// difference this file exists for.
  final bool blocks;

  /// True when this gate stops the work.
  bool get stops => !passed && blocks;

  String get line {
    final where = [
      if (clause.isNotEmpty) 'cl. $clause',
      if (page.isNotEmpty) 'p. $page',
    ].join(', ');
    final head = where.isEmpty ? what : '$what ($where)';
    if (passed) return 'PASS  $head';
    final tail = effect.isEmpty ? '' : '  Stops: $effect';
    return 'FAIL  $code: $head. $why$tail';
  }

  /// The same gate as a refusal, for the caller that only wants the blocking
  /// ones.
  WindGate asStop() => WindGate(
    code: code,
    what: what,
    passed: passed,
    why: why,
    clause: clause,
    page: page,
    effect: effect,
  );
}

// ---------------------------------------------------------------------------
// d * sqrt(q) > 1/6.
// ---------------------------------------------------------------------------

/// The condition of tables (7-7) and (7-11): d in metres, q in kN/m2, and the
/// product against 1/6.
///
/// One function answers it. Each table then says what it does with the answer,
/// through [validityGate] or [columnSelector], and neither table can borrow the
/// other's behaviour by accident because the behaviour is named at the call.
class DSqrtQCheck {
  const DSqrtQCheck({
    required this.dM,
    required this.qKnm2,
    required this.product,
  });

  factory DSqrtQCheck.of({required double dM, required double qKnm2}) =>
      DSqrtQCheck(dM: dM, qKnm2: qKnm2, product: dM * math.sqrt(qKnm2));

  /// The printed limit, 1/6.
  static const double limit = 1 / 6;

  final double dM;
  final double qKnm2;

  /// d times the square root of q.
  final double product;

  bool get overLimit => product > limit + 1e-12;

  String get text =>
      'd sqrt(q) = ${dM.toStringAsFixed(3)} x sqrt(${qKnm2.toStringAsFixed(3)}) '
      '= ${product.toStringAsFixed(4)} against 1/6 = '
      '${limit.toStringAsFixed(4)}';

  /// The chimney's reading of the condition: a validity gate. A failure means
  /// table (7-7) is outside its own condition and the calculation stops.
  WindGate validityGate() => WindGate(
    code: overLimit ? 'DSQRTQ_OVER_LIMIT' : 'DSQRTQ_BELOW_LIMIT',
    what: text,
    passed: overLimit,
    why:
        'table (7-7) holds only while d sqrt(q) is over 1/6, with d the '
        'diameter in metres and q the basic pressure in kN/m2; below it the '
        'table is not valid, and this is a gate and not a warning',
    clause: 'table (7-7)',
    page: '7-98',
    effect: 'the perimeter coefficients, and the net round the chimney',
  );

  /// The lattice frame's reading of the same condition: a column selector. A
  /// failure is not a stop, it reads the second column, whose values are up to
  /// 33 percent lower, and the result says which column it used.
  WindGate columnSelector() => WindGate(
    code: overLimit ? 'DSQRTQ_OVER_LIMIT' : 'DSQRTQ_BELOW_LIMIT',
    what: text,
    passed: overLimit,
    why:
        'table (7-11) prints two columns for a circular frame, one for '
        'd sqrt(q) over 1/6 and one for a value not over it. The same '
        'condition as the chimney table and the opposite job: here a failure '
        'selects the lower column and the design carries on',
    clause: 'table (7-11)',
    page: '7-103',
    effect:
        'the column read: the lower one, whose values are up to 33 percent '
        'under the upper one',
    blocks: false,
  );
}

// ---------------------------------------------------------------------------
// The gates the special cases add.
// ---------------------------------------------------------------------------

/// The chimney's height over its diameter against the top of the table.
WindGate chimneyHdGate(double hd) => WindGate(
  code: hd <= 0
      ? 'CHIMNEY_HD_NOT_ENTERED'
      : hd > chimneyHdTop + 1e-9
      ? 'CHIMNEY_HD_ABOVE_TABLE'
      : 'CHIMNEY_HD_IN_TABLE',
  what: hd <= 0
      ? 'h/d is not entered, so there is no ratio to hold against the table'
      : 'h/d = ${hd.toStringAsFixed(2)} against the printed 1, 7 and 25',
  notComputed: hd <= 0,
  passed: hd <= chimneyHdTop + 1e-9 && hd > 0,
  why:
      'tables (7-6) and (7-7) print three h/d columns and stop at 25. Above it '
      'the code prints no coefficient, and the app stops with it rather than '
      'carrying the last column upward',
  clause: 'table (7-6)',
  page: '7-97',
  effect: 'C_f and C_e for the chimney',
);

/// The vault's rise over span against the bottom of the table.
WindGate vaultRatioGate(double ratio) => WindGate(
  code: ratio > vaultRatioTop + 1e-9
      ? 'VAULT_RATIO_ABOVE_TABLE'
      : 'VAULT_RATIO_IN_TABLE',
  what:
      'rise/span = ${ratio.toStringAsFixed(3)} against the printed 0.1 to 0.6',
  passed:
      ratio >= vaultRows.first.ratio - 1e-9 && ratio <= vaultRatioTop + 1e-9,
  why:
      'table (7-8) prints rows from 0.1 to 0.6 and stops. A ratio outside them '
      'has no coefficient in the code',
  clause: 'table (7-8)',
  page: '7-99',
  effect: 'C_e for the vault',
);

/// The lattice frame's solidity ratio against the rows the table prints.
WindGate frameEGate(double e) {
  final printed = printedXs([
    for (var i = 0; i < frameE.length; i++) TableRow(frameE[i], 0),
  ]);
  final onRow = printed.any((x) => (x - e).abs() <= 1e-9);
  final inGap = e > 0.5 + 1e-9 && e < 0.7 - 1e-9;
  return WindGate(
    code: inGap
        ? 'FRAME_E_IN_THE_GAP'
        : (onRow ? 'FRAME_E_PRINTED' : 'FRAME_E_NOT_PRINTED'),
    what: 'e = ${e.toStringAsFixed(3)}',
    passed: onRow,
    why: inGap
        ? 'table (7-11) prints no row at e = 0.60: its rows jump from 0.50 to '
              '0.70. A coefficient read between them would be a row the code '
              'does not print, so the ratio is refused rather than filled in'
        : 'table (7-11) prints e at 0.00, 0.10, 0.20, 0.30, 0.40, 0.50, 0.70 '
              'and 1.00, and reads a row rather than a curve',
    clause: 'table (7-11)',
    page: '7-103',
    effect: 'C_f for the frame',
  );
}

/// The lattice tower's solidity ratio against the rows the table prints.
WindGate towerEGate(double e) {
  final onRow = towerE.any((x) => (x - e).abs() <= 1e-9);
  return WindGate(
    code: onRow ? 'TOWER_E_PRINTED' : 'TOWER_E_NOT_PRINTED',
    what: 'e = ${e.toStringAsFixed(3)}',
    passed: onRow,
    why:
        'table (7-10) is read row by row. Its curve falls from 4.00 to 1.85 '
        'and rises back to 2.00, so a value read between two rows would be a '
        'value the page does not print, and a straight line through the rows '
        'reads 3.00 at e = 0.5 where the page prints 2.05',
    clause: 'table (7-10)',
    page: '7-102',
    effect: 'C_f for the tower',
  );
}

/// A fence's d/h against the points the figure prints.
WindGate fenceDhGate(double dOverH) {
  if (dOverH < 1 - 1e-9) {
    return WindGate(
      code: 'FENCE_DH_BELOW_TABLE',
      what: 'd/h = ${dOverH.toStringAsFixed(3)}',
      passed: false,
      why:
          'figure (7-7) prints d/h = 1, d/h = 10 and d/h over 10. A value '
          'under 1 has no printed coefficient',
      clause: 'figure (7-7)',
      page: '7-96',
      effect: 'C_f for the fence',
    );
  }
  if (dOverH > 10 || (dOverH - 10).abs() <= 1e-9) {
    return WindGate(
      code: 'FENCE_DH_PRINTED',
      what:
          'd/h = ${dOverH.toStringAsFixed(3)}, the printed point or the '
          'bucket above it',
      passed: true,
      why: 'the figure prints d/h = 10 and a separate value for over 10',
      clause: 'figure (7-7)',
      page: '7-96',
    );
  }
  return WindGate(
    code: 'FENCE_DH_INTERPOLATED',
    what: 'd/h = ${dOverH.toStringAsFixed(3)}, between the printed 1 and 10',
    passed: true,
    why:
        'the figure prints three points and no rule between them. This reading '
        'interpolates between 1 and 10 and says so; the alternative the chapter '
        'allows is to refuse the value, and a declared reading is the one the '
        'screen shows',
    clause: 'figure (7-7)',
    page: '7-96',
    effect:
        'nothing: the coefficient is read between the two printed points '
        'and the reading says which two',
    blocks: false,
  );
}

/// A canopy's slope against the top of the table.
WindGate canopySlopeGate(double slopeDeg) => WindGate(
  code: slopeDeg > canopySlopeTopDeg + 1e-9
      ? 'CANOPY_SLOPE_ABOVE_TABLE'
      : 'CANOPY_SLOPE_IN_TABLE',
  what:
      'slope = ${slopeDeg.toStringAsFixed(1)} degrees against the printed '
      '0-10, 20 and 30',
  passed: slopeDeg >= 0 && slopeDeg <= canopySlopeTopDeg + 1e-9,
  why: 'table (7-9) stops at 30 degrees and prints no coefficient above it',
  clause: 'table (7-9)',
  page: '7-101',
  effect: 'C_f for the canopy',
);

// ---------------------------------------------------------------------------
// The integrity check that runs with every build.
//
// Tables (7-10) and (7-11) meet at e = 1.00 on every shape and every column,
// at exactly 2.00. That is the cheapest possible check on a table of eleven
// rows: a row read into the wrong column, a column reversed, or a digit typed
// wrong breaks the meeting point. It is run before a coefficient is returned,
// not only in a test, so a table edited later cannot be used without it.
// ---------------------------------------------------------------------------

/// The failures of the two tower and frame tables, empty when they are read
/// right.
List<String> windTableIntegrity() {
  final out = <String>[];
  for (final shape in WindTowerShape.values) {
    final columns = towerCfByShape[shape]!;
    if (columns.length != towerE.length) {
      out.add(
        'table (7-10), ${shape.label}: ${columns.length} rows against '
        '${towerE.length} printed ratios',
      );
      continue;
    }
    final atOne = columns.last;
    if ((atOne - 2.00).abs() > 1e-9) {
      out.add(
        'table (7-10), ${shape.label}: C_f at e = 1.00 reads '
        '${atOne.toStringAsFixed(2)} and every shape meets at 2.00',
      );
    }
  }
  for (final entry in {
    'flat': frameFlat,
    'circular over 1/6': frameCircularOver,
    'circular not over 1/6': frameCircularUnder,
  }.entries) {
    final columns = entry.value;
    if (columns.length != frameE.length) {
      out.add(
        'table (7-11), ${entry.key}: ${columns.length} rows against '
        '${frameE.length} printed ratios',
      );
      continue;
    }
    final atOne = columns.last;
    if ((atOne - 2.00).abs() > 1e-9) {
      out.add(
        'table (7-11), ${entry.key}: C_f at e = 1.00 reads '
        '${atOne.toStringAsFixed(2)} and every column meets at 2.00',
      );
    }
  }
  return out;
}

/// The integrity failure as a gate, so a special case that cannot pass it
/// produces no coefficient.
WindGate integrityGate() {
  final failures = windTableIntegrity();
  return WindGate(
    code: failures.isEmpty ? 'TABLE_INTEGRITY' : 'TABLE_INTEGRITY_FAILED',
    what: failures.isEmpty
        ? 'tables (7-10) and (7-11) meet at e = 1.00 with C_f = 2.00'
        : failures.join('; '),
    passed: failures.isEmpty,
    why:
        'every shape and every column of the two tables meets at e = 1.00 with '
        '2.00. A table that misses it was read or transcribed wrong, and the '
        'cheapest place to catch that is here',
    clause: 'tables (7-10), (7-11)',
    page: '7-102, 7-103',
    effect: 'every tower and frame coefficient',
  );
}
