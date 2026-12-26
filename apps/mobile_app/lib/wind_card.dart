// What the wind page prints, as text, in one place.
//
// The screen renders these rows and the report prints the same rows, so the
// two cannot drift: a caveat that is on the screen is on the paper, and a
// number the engine did not compute cannot appear on either.
//
// Two things the page says out loud on every sheet, because a reader who does
// not know them reads the numbers wrong:
//   - a missing input is not a zero. Nothing under it was computed, and the
//     page says which input and why;
//   - chapter 7 is in kilonewtons. The 1 kgf = 10 N simplification of annex 2-4
//     belongs to another chapter and is not used anywhere here.
//
// The source text is built here rather than through the app's own SourceRef,
// because SourceRef prints "ECP 203-2025" for every clause it carries and this
// chapter is ECP 201-2012, chapter 7. A citation that names the wrong code is
// worse than no citation.

import 'wind_engine.dart';
import 'wind_gates.dart';
import 'wind_special.dart';
import 'wind_tables.dart';

/// One line of the wind page: a label, the value beside it, and where the value
/// came from.
class WindRow {
  const WindRow(
    this.label,
    this.value, {
    this.source = '',
    this.note = '',
    this.isCaveat = false,
  });

  final String label;
  final String value;
  final String source;
  final String note;

  /// True for a line that is a caveat rather than a number. The screen paints
  /// it in the review colour and the report carries it in the same section as
  /// the numbers it qualifies.
  final bool isCaveat;
}

/// The chapter this page is read from, printed on every source line.
const String windCode = 'ECP 201-2012';

/// The provenance line for a reading, with the code named.
String windSourceOf(TableReading r) =>
    '$windCode ${r.table}${r.page.isEmpty ? '' : ', p. ${r.page}'}';

/// The rows of the wind page for one building.
///
/// [special] is the case the engineer named, if any. Its rows go under the main
/// path rather than replacing it: a chimney still stands in a building's wind,
/// and q is the same q.
List<WindRow> windCardRows(WindResult result, {WindCaseResult? special}) {
  final rows = <WindRow>[];
  final path = result.path;

  if (path == null) {
    rows.add(
      WindRow(
        'Wind on the building',
        'NOT COMPUTED',
        note:
            '${result.refusals.length} input or check stopped the calculation. '
            'Nothing below this line was computed, and none of it was filled '
            'in with a plausible number.',
        isCaveat: true,
      ),
    );
    for (final r in result.refusals) {
      rows.add(
        WindRow(
          r.what,
          r.code,
          source: [
            if (r.clause.isNotEmpty) '$windCode cl. ${r.clause}',
            if (r.page.isNotEmpty) 'p. ${r.page}',
          ].join(', '),
          note: '${r.why}${r.effect.isEmpty ? '' : '  Stops: ${r.effect}'}',
          isCaveat: true,
        ),
      );
    }
    if (special != null) {
      rows.addAll(_caseRows(special));
    }
    rows.add(_unitsRow());
    return rows;
  }

  rows.add(
    WindRow(
      'Wind on the building',
      'COMPUTED',
      note:
          'every number below comes from this app, from the table named '
          'beside it',
    ),
  );
  rows.add(
    WindRow(
      'V',
      '${path.vMps.toStringAsFixed(1)} m/s',
      source: windSourceOf(path.vReading),
      note: 'the site read is ${path.vReading.row}',
    ),
  );
  rows.add(
    WindRow(
      'C_t',
      path.ct.toStringAsFixed(2),
      source: windSourceOf(path.ctReading),
      note: path.ctReading.note,
    ),
  );
  rows.add(
    WindRow(
      'C_s',
      path.cs.toStringAsFixed(3),
      source: '$windCode annex 7-A, p. 7-104',
      note: path.csBasis,
    ),
  );
  rows.add(
    WindRow(
      'q = 0.5 x 10^-3 rho V^2 C_t C_s',
      '${path.qKnm2.toStringAsFixed(3)} kN/m2',
      source: '$windCode Eq. (7-4), p. 7-85, rho = 1.25',
    ),
  );
  rows.add(
    WindRow(
      'k, external',
      path.kExternal.toStringAsFixed(3),
      source: windSourceOf(path.kExternalReading),
      note: 'read at the height of the point, 7-5-4',
    ),
  );
  rows.add(
    WindRow(
      'k, internal',
      path.kInternal.toStringAsFixed(3),
      source: windSourceOf(path.kInternalReading),
      note: path.internalHeightBasis,
    ),
  );
  rows.add(
    WindRow(
      'A, the face the wind strikes',
      '${path.exposedAreaM2.toStringAsFixed(1)} m2',
      source: 'the width across the wind times the height',
    ),
  );
  rows.add(
    WindRow(
      'Total force on the building',
      '${path.totalForceKn.toStringAsFixed(1)} kN',
      source: '$windCode Eq. (7-1) on both external faces',
      note: path.cfNote,
    ),
  );

  for (final s in path.surfaces) {
    rows.add(
      WindRow(
        s.surface.label,
        '${s.governingNet.toStringAsFixed(3)} kN/m2, ${s.governingDirection}',
        source:
            'C_e ${s.ce.text}, C_i '
            '${s.ciValues.map((v) => v.toStringAsFixed(2)).join(' and ')}, '
            '$windCode p. 7-90 and 7-91',
        note: [
          s.note,
          if (s.hasTwoSigns)
            'this case prints two signs: both are computed and the worse is '
                'printed here (${s.netValues.map((v) => v.toStringAsFixed(3)).join(', ')})',
          if (s.ceValues.length > 1)
            'the roof is taken once as suction and once as pressure and the '
                'worse governs',
        ].where((x) => x.isNotEmpty).join('  '),
      ),
    );
  }

  for (final n in path.notes) {
    rows.add(WindRow('Note', n, isCaveat: true));
  }
  if (special != null) {
    rows.addAll(_caseRows(special));
  }
  rows.add(_unitsRow());
  return rows;
}

/// The rows of a special case, under the main path.
List<WindRow> _caseRows(WindCaseResult c) {
  final rows = <WindRow>[
    WindRow(
      c.name,
      c.blocked ? 'NOT COMPUTED' : 'COMPUTED',
      isCaveat: c.blocked,
    ),
  ];
  for (final r in c.refusals) {
    rows.add(
      WindRow(
        r.what,
        r.code,
        source: [
          if (r.clause.isNotEmpty) '$windCode cl. ${r.clause}',
          if (r.page.isNotEmpty) 'p. ${r.page}',
        ].join(', '),
        note: '${r.why}${r.effect.isEmpty ? '' : '  Stops: ${r.effect}'}',
        isCaveat: true,
      ),
    );
  }
  for (final g in c.gates) {
    rows.add(
      WindRow(
        g.notComputed
            ? 'Gate not computed: h/d is not entered'
            : (g.passed ? 'Gate passed' : 'Gate failed'),
        g.code,
        source: [
          g.clause,
          if (g.page.isNotEmpty) 'p. ${g.page}',
        ].where((x) => x.isNotEmpty).join(', '),
        note: g.stops
            ? '${g.why}  Stops: ${g.effect}'
            : '${g.why}${g.effect.isEmpty ? '' : '  ${g.effect}'}',
        isCaveat: !g.passed || g.notComputed,
      ),
    );
  }
  for (final l in c.lines) {
    rows.add(
      WindRow(
        l.label,
        l.value,
        source: l.source.isEmpty ? '' : '$windCode ${l.source}',
        note: l.note,
      ),
    );
  }
  for (final n in c.notes) {
    rows.add(WindRow('Note', n, isCaveat: true));
  }
  return rows;
}

WindRow _unitsRow() => const WindRow(
  'Units',
  'kN and kN/m2',
  source: '$windCode chapter 7, p. 7-83',
  note:
      'chapter 7 is in kilonewtons throughout. The 1 kgf = 10 N simplification '
      'of annex 2-4 belongs to another chapter and is not used here, and no '
      'number on this page is in kgf',
  isCaveat: true,
);

/// The page as plain lines, for any renderer that is not the screen: a PDF
/// sheet, an exported text file, a printed page. It is the same rows the
/// screen draws, so a report cannot print a number the engine did not compute
/// and cannot lose a caveat the screen carries.
List<String> windReportLines(WindResult result, {WindCaseResult? special}) {
  final out = <String>[];
  for (final r in windCardRows(result, special: special)) {
    final source = r.source.isEmpty ? '' : '  [${r.source}]';
    out.add('${r.label}: ${r.value}$source');
    if (r.note.isNotEmpty) out.add('    ${r.note}');
  }
  // The limits travel with the numbers on every renderer, not only on the
  // screen: a report that printed the pressures and dropped the four things
  // this build does not do would read as a complete design.
  for (final r in windLimitRows()) {
    out.add('${r.label}: ${r.value}');
  }
  return out;
}

/// What the page does not do, printed under the numbers on both the screen and
/// the paper.
///
/// Each line is a limit of this build, not of the code, and a reader who does
/// not know them will read the page as complete when it is not.
List<String> windLimits() => const [
  'C_s is entered, not computed. The annex equation (a-1) is not implemented: '
      'its spectrum is printed with the exponent 0.67 and the standard form of '
      'the same spectrum carries 5/3, and the two give 2.12 and 1.03 on the '
      'same building.',
  'The pressure is computed at the building height. k changes with height, so '
      'a building designed level by level reads k at each level; this page '
      'reads it at the top and at the internal reference height and says which '
      'two.',
  'Wind on a foundation is not carried into the foundation design. Clause '
      '7-6-5 says in words that the force on a fence is taken into account '
      'there, and this app has no lateral load path into a footing.',
  'The special cases are computed one at a time and do not combine: a chimney '
      'standing on a building is a chimney and a building, and this page does '
      'not add the two.',
];

/// The rows of the limit block, so the screen and the report print the same
/// sentences.
List<WindRow> windLimitRows() => [
  for (final l in windLimits())
    WindRow('What this page does not do', l, isCaveat: true),
];

/// Every gate the run touched, for a reader who wants the checks and not only
/// the failures.
List<String> windGateLines(List<WindGate> gates) => [
  for (final g in gates) g.line,
];
