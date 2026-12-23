// What the torsion card prints, as text, in one place.
//
// The widget renders these rows and the comparison report prints the same
// rows, so the screen and the report cannot drift apart. Nothing here computes
// a number: every value comes from the design in lib/torsion_engine.dart.
//
// Two things the card says out loud, because they change how his sheet's
// numbers should be read:
//   - his workbook has no longitudinal torsion steel in the Beams sheet at all
//     (column DN compares the stirrup minimum b/(6 f_yst) under a longitudinal
//     name), so A_sl here has no counterpart to match;
//   - a hollow section adds the two stresses arithmetically (Eq. 4-59), a solid
//     one combines them as a root-sum-square (Eq. 4-58).

import 'torsion_engine.dart';

class TorsionRow {
  const TorsionRow(
    this.label,
    this.value, {
    this.source = '',
    this.note = '',
    this.kind,
    this.badge = '',
  });

  final String label, value, source, note;

  /// Which of the four kinds the number is: a verified clause, a clause from
  /// the workbook not yet checked, a workbook value, or an engineering origin.
  /// The screen colours and marks the row by it.
  final TorsionSourceKind? kind;
  final String badge;
}

/// One line for the foot of the card: how much of what it printed is actually
/// verified. The single most useful number on the card, because it says whether
/// the design is standing on the code, on his workbook, or on this app's own
/// judgement.
String torsionSourceSummary(TorsionDesign d) {
  var verified = 0, unverified = 0, workbook = 0, origin = 0;
  for (final q in d.quantities) {
    switch (q.source.kind) {
      case TorsionSourceKind.codeVerified:
        verified++;
      case TorsionSourceKind.codeUnverified:
        unverified++;
      case TorsionSourceKind.workbook:
        workbook++;
      case TorsionSourceKind.engineering:
        origin++;
    }
  }
  final total = d.quantities.length;
  return '$verified of $total numbers are clauses read off the print · '
      '$unverified clauses come from the workbook and are not checked · '
      '$workbook are workbook values · $origin are engineering origins';
}

/// The rows of the torsion card for one design.
List<TorsionRow> torsionCardRows(
  TorsionDesign d, {
  bool hollow = false,
  double widthMm = 0,
  double depthMm = 0,
}) {
  final rows = <TorsionRow>[];
  final steel = d.steel;

  rows.add(
    TorsionRow(
      'Torsion',
      d.ignored
          ? '${d.torsionAppliedKNm.toStringAsFixed(2)} kN.m, left out'
          : '${d.torsionAppliedKNm.toStringAsFixed(2)} kN.m designed'
                '${d.torsionAppliedKNm != d.torsionDesignKNm ? ' of ${d.torsionDesignKNm.toStringAsFixed(2)}' : ''}',
      note: d.ignored ? d.reason : '',
    ),
  );

  for (final q in d.quantities) {
    if (q.name == 'x1' || q.name == 'y1' || q.name == 'A_oh' || q.name == 'p_h')
      continue;
    rows.add(
      TorsionRow(
        q.name,
        '${q.valueText} ${q.unit}',
        source: q.source.label,
        note: q.note,
        kind: q.source.kind,
        badge: q.source.badge,
      ),
    );
  }

  rows.add(TorsionRow('Verdict', '${d.verdict} — ${d.reason}'));
  if (d.typeEffect.isNotEmpty)
    rows.add(TorsionRow('The type changed the design', d.typeEffect));

  if (steel != null) {
    rows.add(
      TorsionRow(
        'Stirrups, closed',
        'T${steel.stirrupBarMm.toStringAsFixed(0)} closed at ${steel.spacingMm.toStringAsFixed(0)} mm, '
            'two legs: ${steel.providedAstrMm2PerMm.toStringAsFixed(3)} mm2/mm against '
            '${steel.asvTotalMm2PerMm.toStringAsFixed(3)} required',
        source: 'Eq. 4-61, Eq. 4-62',
        kind: TorsionSourceKind.codeVerified,
        badge: '● code, verified',
        note:
            'the loop is closed with 135 degree hooks turned into the core, and it encloses the '
            'longitudinal bars; a shear stirrup with a longer note is not this',
      ),
    );
    rows.add(
      TorsionRow(
        'A_sl, longitudinal torsion steel',
        '${steel.providedAslMm2.toStringAsFixed(0)} mm2 as '
            '${steel.longBarCount.toStringAsFixed(0)} T${steel.longBarMm.toStringAsFixed(0)} around the perimeter, '
            'against ${steel.aslMm2.toStringAsFixed(0)} required',
        source: 'Eq. 4-63-a and Eq. 4-63-b, p. 4-47',
        kind: TorsionSourceKind.codeVerified,
        badge: '● code, verified',
        note:
            'a separate item, added to the bending steel: his workbook computes no longitudinal torsion '
            'steel in the Beams sheet, so this row has nothing to match there and is not a difference in his numbers',
      ),
    );
  }

  if (hollow) {
    rows.add(
      const TorsionRow(
        'Hollow section',
        'the two stresses add arithmetically, q_u + q_tu, not as a root-sum-square',
        source: 'Eq. 4-59',
        kind: TorsionSourceKind.codeVerified,
        badge: '● code, verified',
        note:
            'a solid section of the same size would be checked as root(q_u^2 + q_tu^2), Eq. 4-58, and would pass '
            'more easily at the same numbers',
      ),
    );
  }

  // The last row: how much of the above is verified. One number for the whole
  // card, so the engineer can see at a glance what the design is standing on.
  rows.add(
    TorsionRow(
      'How much of this is verified',
      torsionSourceSummary(d),
      note:
          'counted over the numbers above, by their source kind: a clause read off the print, a clause '
          'from the workbook not yet checked, a workbook value, or an engineering origin',
    ),
  );

  return rows;
}
