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

/// The torsion section as plain lines, for any renderer that is not the screen:
/// a PDF report, an exported sheet, a printed page. It is the same rows the
/// card draws, so a report cannot print a number the engine did not compute,
/// and it cannot print a table without the closing line that says how much of
/// it is verified.
List<String> torsionReportLines(TorsionDesign d, {bool hollow = false}) {
  final out = <String>[];
  // The section geometry the card keeps compact but a report should show in
  // full: the stirrup centreline and what it encloses.
  for (final q in d.quantities) {
    if (q.name == 'x1' ||
        q.name == 'y1' ||
        q.name == 'A_oh' ||
        q.name == 'p_h') {
      out.add(
        '${q.name}: ${q.valueText} ${q.unit}  [${q.source.badge}: ${q.source.label}]',
      );
    }
  }
  for (final r in torsionCardRows(d, hollow: hollow)) {
    final source = r.source.isEmpty
        ? ''
        : '  [${r.badge.isEmpty ? '' : '${r.badge}: '}${r.source}]';
    final line = '${r.label}: ${r.value}$source';
    // The closing count is the last thing on the page, so its explanation goes
    // above it rather than after it.
    if (r.label == 'How much of this is verified') {
      if (r.note.isNotEmpty) out.add('    ${r.note}');
      out.add(line);
    } else {
      out.add(line);
      if (r.note.isNotEmpty) out.add('    ${r.note}');
    }
  }
  return out;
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
        source: 'Eq. 4-63-a, p. 4-46 and Eq. 4-63-b, p. 4-47',
        kind: TorsionSourceKind.codeVerified,
        badge: '● code, verified',
        note:
            'a separate item, added to the bending steel: his workbook computes no longitudinal torsion '
            'steel in the Beams sheet, so this row has nothing to match there and is not a difference in his numbers',
      ),
    );
  }

  // What his workbook does with the same section, said in the card rather than
  // in a report: it carries the perimeter-spacing input for the longitudinal
  // torsion bars and computes A_sl = 0 in the Beams sheet. That is not a
  // feature the sheet lacks, it is a beam with no longitudinal torsion steel.
  rows.add(
    const TorsionRow(
      'What his sheet does with this',
      'no beam there carries a torsion moment at all: M_tu is a hard zero in all 84 rows and the torsion '
          'block in the Loads sheet is empty, so A_sl = 0 is correct there, not a violation',
      source: 'Workbook Beams column CZ and the Loads torsion block',
      kind: TorsionSourceKind.workbook,
      badge: '○ workbook value',
      note:
          'what is missing is the input path, not the arithmetic. Column DM carries two different formulas: '
          'rows 8 to 24 gate on Eq. 4-28 and add DM/2 to the steel, rows 25 to 91 do neither, so a torsion '
          'moment entered in a row from 25 up would be computed and shown and never added to the '
          'reinforcement. That is a defect in his sheet to fix there, not a code violation',
    ),
  );

  // The detailing the code makes mandatory, read off p. 4-47, printed whether or
  // not this section happens to satisfy it.
  rows.add(
    const TorsionRow(
      'Detail, and it is not optional',
      'a longitudinal bar in every corner of the section, and no longitudinal bar smaller than a fifteenth '
          'of the stirrup spacing or 12 mm, whichever is larger',
      source: 'ECP 203-2025 p. 4-47',
      kind: TorsionSourceKind.codeVerified,
      badge: '● code, verified',
      note:
          'A_sl of zero is a violation of this clause, not a design choice: both forms of Eq. 4-63 give a '
          'minimum above zero wherever the section carries torsion',
    ),
  );

  // A number that can only fall: what A_st means in Eq. 4-62 is not settled.
  rows.add(
    const TorsionRow(
      'A_st in Eq. 4-62 is not defined yet',
      'the floor on the transverse steel is written (2 A_str + A_st) >= 0.4 s b / f_yst. If A_st is the leg of '
          'the ordinary shear stirrup, as its place in the equation suggests, then the shear stirrup helps meet '
          'that floor and the requirement here is met by the sum, not by A_str alone',
      source: 'ECP 203-2025 Eq. 4-62; the definition of A_st is not settled',
      kind: TorsionSourceKind.codeUnverified,
      badge: '◐ code, not verified',
      note:
          'so the stirrup number above is an upper bound: it can fall, and it will not rise, when the '
          'definition is settled',
    ),
  );

  // The cover is an input, and the whole torsion design moves with it: p_h, the
  // p_h/8 ceiling, the spacing, and the weight.
  rows.add(
    const TorsionRow(
      'The cover is an input, and everything here moves with it',
      'p_h, the p_h/8 spacing ceiling, the spacing itself and the weight all follow the cover entered for the '
          'beam; the 25 mm used here is the app default, not a settled value',
      source: 'input',
      kind: TorsionSourceKind.engineering,
      badge: '◇ engineering origin',
      note:
          'at cover 30 the same beam gets a smaller p_h and a closer ceiling, while each stirrup is shorter: '
          'the two effects pull opposite ways, so the weight can fall even though the spacing tightened',
    ),
  );

  if (steel != null) {
    // The length the detailer acts on, as two parts, never as one number.
    final settled = d.quantities
        .where((q) => q.name == 'bar length, region plus d')
        .firstOrNull;
    final unverified = d.quantities
        .where((q) => q.name == 'bar length, plus Ld')
        .firstOrNull;
    if (settled != null && unverified != null) {
      rows.add(
        TorsionRow(
          'Bar length to detail',
          '${settled.valueText} m confirmed  +  ${unverified.valueText} m unverified (Table 4-9)',
          source: 'the region plus d is settled; Ld is not',
          kind: TorsionSourceKind.codeUnverified,
          badge: '◐ partly unverified',
          note:
              'no single number is printed for this: the second part moves if Table 4-9 is read differently, '
              'and only the first is safe to cut',
        ),
      );
    }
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
