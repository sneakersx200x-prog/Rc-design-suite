// What the seismic page prints, as text, in one place.
//
// The screen renders these rows and the report prints the same rows, so the
// two cannot drift: a clause that is on the screen is on the paper, a refusal
// keeps its reason in both, and a number the engine did not compute cannot
// appear on either.
//
// Every row carries the clause and the page it came from, taken from the
// engine's own step where the engine has one: the chapter is ECP 201 (2012),
// not 203, and a citation that names the wrong code is worse than none.

import 'l10n.dart';
import 'seismic_detailing.dart';
import 'seismic_engine.dart';

/// How a row's words are translated. The screen passes [tr]; the sheet passes
/// the English, because the PDF writer shapes Arabic letter by letter and a
/// line that mixes Arabic with a Latin symbol comes out of it jumbled - and a
/// clause number a reader cannot read is worse than an English word.
typedef Translate = String Function(String);

/// A sentence with slots, filled after translation.
String _fill(Translate t, String pattern, List<String> args) {
  var s = t(pattern);
  for (var i = 0; i < args.length; i++) {
    s = s.replaceAll('{$i}', args[i]);
  }
  return s;
}

/// What a row is: a number, a question still open, a refusal, a part of the
/// chapter the app does not carry, or a requirement it carries only part of.
enum SeismicRowKind { value, unset, refused, notBuilt, partial }

/// One line of the seismic page: a label, the value beside it, where the value
/// came from, and the sentence that makes it checkable.
class SeismicRow {
  const SeismicRow({
    required this.label,
    required this.value,
    this.source = '',
    this.note = '',
    this.kind = SeismicRowKind.value,
  });

  final String label;
  final String value;
  final String source;
  final String note;
  final SeismicRowKind kind;
}

/// The tag a row carries on paper. A number from the engine is CODE-VERIFIED;
/// a question nobody answered is INVALID INPUT; a refusal is FAIL, because the
/// chapter does not permit it; a part not carried is REVIEW, because it is a
/// gap the reader has to know about and not a wrong number.
String seismicTagOf(SeismicRow r) => switch (r.kind) {
  SeismicRowKind.value => 'CODE-VERIFIED',
  SeismicRowKind.unset => 'INVALID INPUT',
  SeismicRowKind.refused => 'FAIL',
  SeismicRowKind.notBuilt => 'REVIEW',
  SeismicRowKind.partial => 'REVIEW',
};

/// The same numbers as the engine's sentence, in Latin, for the sheet: the
/// PDF writer shapes Arabic letter by letter and a sentence that carries a
/// Latin symbol inside it comes out of it jumbled, so the paper gets the two
/// numbers and the relation and the screen keeps the sentence.
String seismicCheckNote(SeismicCheck c) {
  final value = c.atLeast
      ? c.value.toStringAsFixed(2)
      : '${(c.value * 1000).toStringAsFixed(2)} mm';
  final limit = c.atLeast
      ? c.limit.toStringAsFixed(2)
      : '${(c.limit * 1000).toStringAsFixed(2)} mm';
  return '${c.pass ? 'PASS' : 'FAIL'}: $value ${c.atLeast ? '>=' : '<='} $limit '
      '(${c.clause} · ${c.page})';
}

/// The checks the run made, each with its clause and its limit.
List<SeismicRow> seismicCheckRows(
  SeismicReport report, {
  Translate t = tr,
  bool latinNote = false,
}) => [
  for (final c in report.checks)
    SeismicRow(
      label: seismicCheckLabel(c.key, t: t),
      value: seismicCheckValue(c),
      source: '${c.clause} · ${c.page}',
      note: latinNote ? seismicCheckNote(c) : c.text,
      kind: c.pass ? SeismicRowKind.value : SeismicRowKind.refused,
    ),
];

/// The gates the run stopped on, as rows: the first says how many stand
/// between the reader and a base shear, and each one keeps the clause that
/// asked it and the reason in the engine's own words.
List<SeismicRow> seismicGateRows(List<SeismicGate> gates, {Translate t = tr}) =>
    [
      SeismicRow(
        label: t('The chapter stops the run'),
        value: '',
        note: _fill(
          t,
          '{0} questions or refusals stand between this page and a base shear. '
          'Nothing under them was computed, and none of it was filled in with '
          'a plausible number.',
          ['${gates.length}'],
        ),
        kind: gates.any((g) => g.codeRefusal)
            ? SeismicRowKind.refused
            : SeismicRowKind.unset,
      ),
      for (final g in gates)
        SeismicRow(
          label: g.printed,
          value: g.source,
          note: g.message,
          kind: g.codeRefusal ? SeismicRowKind.refused : SeismicRowKind.unset,
        ),
    ];

/// The whole page as rows, in the order a reader takes it: the gates when the
/// run stopped, or the chain, the storeys and the checks when it did not, and
/// then what the page does not do - every time, in both cases.
List<SeismicRow> seismicCardRows(
  SeismicReport report, {
  List<SeismicGate> gates = const [],
  Translate t = tr,
}) {
  final rows = <SeismicRow>[];
  if (gates.isNotEmpty) {
    rows.addAll(seismicGateRows(gates, t: t));
  } else {
    rows.addAll(seismicChainRows(report, t: t));
    rows.addAll(seismicStoreyRows(report, t: t));
    rows.addAll(seismicCheckRows(report, t: t));
  }
  rows.addAll(seismicLimitRows(t: t));
  return rows;
}

/// The storey table as printed lines, for the sheet: the screen draws it as a
/// table, the paper has one line per storey.
List<SeismicRow> seismicStoreyTableRows(
  SeismicReport report, {
  Translate t = tr,
}) {
  final v = report.values;
  if (v == null) return const [];
  return [
    for (final f in v.forces.reversed)
      SeismicRow(
        label: '${t('Storey')} ${f.level}',
        value: sym(
          'z ${f.zM.toStringAsFixed(1)} m · F ${f.forceKN.toStringAsFixed(2)} · '
          'V ${f.shearKN.toStringAsFixed(2)} · '
          'θ ${f.theta == null ? '—' : f.theta!.toStringAsFixed(3)}',
        ),
        source: '8-18 · p.138',
        note: '',
      ),
  ];
}

String seismicCheckLabel(String key, {Translate t = tr}) => switch (key) {
  'drift' => t('The storey drift'),
  'overturning' => t('Overturning'),
  'sliding' => t('Sliding'),
  _ => key,
};

String seismicCheckValue(SeismicCheck c) {
  // A drift is two lengths in millimetres, and the unit is written once so
  // the pair stays on one line at 360.
  final value = c.atLeast
      ? c.value.toStringAsFixed(2)
      : (c.value * 1000).toStringAsFixed(2);
  final limit = c.atLeast
      ? c.limit.toStringAsFixed(2)
      : '${(c.limit * 1000).toStringAsFixed(2)} mm';
  // One isolated run and one relation sign: "3.15 mm <= 22.50 mm" reads the
  // same in both directions, and a pair separated by a slash does not.
  return sym('$value ${c.atLeast ? '≥' : '≤'} $limit');
}

/// The chain, in the order it happens rather than the order the engine
/// appends its steps: the zone, the spectrum, the period, S_d, lambda, W, the
/// base shear, the distribution, theta and the foundation's R. Each row takes
/// its clause and page from the engine's own step, so a citation is written
/// once.
List<SeismicRow> seismicChainRows(SeismicReport report, {Translate t = tr}) {
  final v = report.values!;
  String cite(String key) {
    for (final s in report.steps) {
      if (s.key == key) return '${s.clause ?? ''} · ${s.page ?? ''}';
    }
    return '';
  }

  final rows = <SeismicRow>[
    SeismicRow(
      label: t('The zone'),
      value: sym(v.zone),
      source: cite('zone'),
      note: t('Table (8-2-b) p.119'),
    ),
    SeismicRow(
      label: t('a_g'),
      value: sym('${v.agG.toStringAsFixed(3)} g'),
      source: '8-4-1-1 · p.116',
      note: v.agFloored
          ? _fill(
              t,
              '{0}: the floor of clause 8-4-2-1-4, a_g is not below it',
              [sym('0.15 g')],
            )
          : t('Table (8-2-a) p.116'),
    ),
    SeismicRow(
      label: t('The spectrum factors'),
      // S alone in the value: the other five numbers are a table, and a
      // table set in a column this narrow wraps across three lines and
      // prints on top of the row under it. They sit in the note, which is
      // one left-to-right run so the Arabic line around them cannot reverse
      // it.
      value: sym('S ${v.factors.s.toStringAsFixed(2)}'),
      source: cite('spectrum'),
      note: sym(
        'T_C ${v.factors.tc.toStringAsFixed(2)} s · '
        'T_B ${v.factors.tb.toStringAsFixed(2)} s · '
        'T_D ${v.factors.td.toStringAsFixed(2)} s · '
        'γ_I ${v.gammaI.toStringAsFixed(2)} · '
        'ν ${v.nu.toStringAsFixed(2)} · '
        'R ${v.r.toStringAsFixed(2)}',
      ),
    ),
    SeismicRow(
      label: t('The period T₁'),
      value: sym('${v.periodS.toStringAsFixed(4)} s'),
      source: cite('t1'),
      note: v.periodIsCodeFormula
          ? t('From (B-1): C_t × H^0.75, H from the top of the foundation')
          : t('From the analysis, under the 1.2 × (B-1) cap'),
    ),
    SeismicRow(
      label: t('The design spectrum S_d(T₁)'),
      value: sym('${v.sdG.toStringAsFixed(4)} g'),
      source: cite('sd'),
      note: v.floorApplied
          ? _fill(t, 'Equation {0}, and the {1} floor governs it', [
              sym('(${v.spectrumBranch})'),
              sym('0.20 a_g γ_I'),
            ])
          : _fill(t, 'Equation {0}', [sym('(${v.spectrumBranch})')]),
    ),
    SeismicRow(
      label: t('λ, the effective mass factor'),
      value: v.lambda.toStringAsFixed(2),
      source: cite('lambda'),
      note: '',
    ),
    SeismicRow(
      label: t('The seismic weight W'),
      value: sym('${v.weightKN.toStringAsFixed(1)} kN'),
      source: cite('weight'),
      note: t('Table (8-7) p.134: D in full plus ψ_EI of L, storey by storey'),
    ),
    SeismicRow(
      label: t('The base shear F_b'),
      value: sym('${v.baseShearKN.toStringAsFixed(2)} kN'),
      source: cite('fb'),
      note: _fill(
        t,
        'Equation {0}: S_d λ W, with S_d in g and no second division by g',
        [sym('(8-16)')],
      ),
    ),
    SeismicRow(
      label: t('The storey forces'),
      value: sym(
        'ΣF_i ${v.forces.fold<double>(0, (s, f) => s + f.forceKN).toStringAsFixed(2)} kN',
      ),
      source: cite('distribution'),
      note: _fill(
        t,
        'Equation {0}: the distribution adds up to the base shear',
        [sym('(8-18)')],
      ),
    ),
    SeismicRow(
      label: t('The stability coefficient θ'),
      value: sym(v.thetaMax.toStringAsFixed(3)),
      source: cite('theta'),
      note: _fill(t, '{0} {1} · {2}{3}', [
        t('Storey'),
        sym('${v.thetaLevel}'),
        seismicBandText(v.thetaBand, t: t),
        v.amplification == null
            ? ''
            : ' · ${sym('1/(1-θ) = ${v.amplification!.toStringAsFixed(3)}')}',
      ]),
    ),
  ];
  rows.add(
    SeismicRow(
      label: t('The design base shear'),
      value: sym('${v.designBaseShearKN.toStringAsFixed(2)} kN'),
      source: '8-8-2-2 · p.151',
      note: v.amplification == null
          // Equal to F_b here, and the row says why rather than leaving two
          // identical numbers a reader has to explain to himself.
          ? t('θ ≤ 0.10, so no 1/(1-θ) applies: the design shear is F_b')
          : _fill(t, 'Every seismic force multiplied by 1/(1-θ) = {0}', [
              sym(v.amplification!.toStringAsFixed(3)),
            ]),
    ),
  );
  rows.add(
    SeismicRow(
      label: t('R for the foundation'),
      value: sym(v.foundationR.toStringAsFixed(2)),
      source: cite('foundation_r'),
      note: _fill(t, 'A pile takes {0}', [sym(v.pileR.toStringAsFixed(1))]),
    ),
  );
  if (v.altTypeSdG != null) {
    rows.add(
      SeismicRow(
        label: t('The other type at T₁'),
        value: sym('${v.altTypeSdG!.toStringAsFixed(4)} g'),
        source: '8-4-2-1-3 · p.120',
        note: t(
          'A coastal site is run on both types and the worse one governs',
        ),
      ),
    );
  }
  return rows;
}

List<SeismicRow> seismicStoreyRows(SeismicReport report, {Translate t = tr}) {
  final v = report.values!;
  final rows = <SeismicRow>[];
  final top = v.forces.last;
  // Null is "L was not entered"; a zero would be a symmetric building.
  final e = top.eccentricityM;
  if (e != null) {
    rows.add(
      SeismicRow(
        label: t('The accidental eccentricity'),
        value: sym('${e.toStringAsFixed(2)} m'),
        source: '8-15 · p.135',
        // One left-to-right run of symbols: a note that alternates Arabic
        // words with two Latin runs is a note the bidi algorithm can put
        // back to front, and this one is read by its symbols.
        note: sym(
          'e_ai = 0.05 L = ${e.toStringAsFixed(2)} m · '
          'M_ti = ${top.torsionKNm!.toStringAsFixed(2)} kN·m',
        ),
      ),
    );
  } else {
    rows.add(
      const SeismicRow(
        label: 'The accidental eccentricity',
        // A word, not a blank: an empty value beside a label reads as a number
        // that failed to print.
        value: 'NOT ENTERED',
        source: '8-15 · p.135',
        note:
            'Plan length L is not entered, so e_ai and the torsional '
            'moment of every storey are not computed.',
        kind: SeismicRowKind.unset,
      ),
    );
  }
  final drift = v.topDesignDriftM;
  rows.add(
    SeismicRow(
      label: t('The design drift d_r'),
      value: drift == null
          ? ''
          : sym('${(drift * 1000).toStringAsFixed(2)} mm'),
      source: '8-25 · p.146',
      note: drift == null
          ? t('The elastic drift is not entered')
          : sym(
              'd_r = 0.7 R d_e = ${(drift * 1000).toStringAsFixed(2)} mm · '
              'limit = ${((v.driftLimitM ?? 0) * 1000).toStringAsFixed(2)} mm',
            ),
      kind: drift == null ? SeismicRowKind.unset : SeismicRowKind.value,
    ),
  );
  return rows;
}

String seismicBandText(ThetaBand band, {Translate t = tr}) => switch (band) {
  ThetaBand.neglected => t('θ ≤ 0.10: the second-order effects are neglected'),
  ThetaBand.amplify => t(
    '0.10 ≤ θ ≤ 0.20: the forces are multiplied by 1/(1-θ)',
  ),
  ThetaBand.pDeltaAnalysis => t(
    '0.20 < θ ≤ 0.30: a P-Delta analysis is required',
  ),
  ThetaBand.notPermitted => t('θ > 0.30: not permitted'),
};

/// The lines the page prints about the parts of chapter 8 it does not
/// carry. They are on the screen and on the sheet, in the same words, because
/// a page that prints a base shear and drops what it did not check is a page
/// that reads as complete.
List<SeismicRow> seismicLimitRows({Translate t = tr}) => [
  SeismicRow(
    label: 'Seismic actions on the foundations',
    value: '',
    source: '8-8-2-6 · p.152',
    note:
        'No seismic force reaches a footing, a combined footing or '
        'a pile cap: the loads engine carries no seismic case, so '
        'those elements are designed on gravity alone. The '
        'combination exists in the engine and nothing feeds it.',
    kind: SeismicRowKind.notBuilt,
  ),
  SeismicRow(
    label: 'The vertical spectrum',
    value: '',
    source: '8-5 · p.124 · 8-7-3-5-2 · p.145',
    note:
        'The spectrum has its own table, T_C 0.15 s and a factor of 3.0 '
        'against the horizontal 0.25-0.6 and 2.5, and it is not computed '
        'here. 8-7-3-5-2 p.145 is the clause that decides whether it is '
        'applied at all: six cases, five of them properties of the element '
        '(spans of 20.0 m or more, a cantilever over 50.0 m as printed, '
        'prestressed beams, beams carrying columns, base isolation) and one '
        'the size of a_vg above 0.25g. The gate is in the engine; the '
        'spectrum behind it is still to be built.',
    kind: SeismicRowKind.notBuilt,
  ),
  SeismicRow(
    label: 'The multimodal method',
    value: '',
    source: '8-7-3-3 · p.139',
    note:
        'An irregular building is refused above, and the method '
        'the chapter sends it to is not implemented, so it gets no '
        'base shear here.',
    kind: SeismicRowKind.notBuilt,
  ),
  SeismicRow(
    label: 'The P-Delta analysis',
    value: '',
    source: '8-8-2-2 · p.151',
    note:
        'The chapter asks for a second-order analysis above theta '
        '0.20; the module has P_tot and V_tot, not the displacement.',
    kind: SeismicRowKind.notBuilt,
  ),
  SeismicRow(
    label: 'The elastic drift',
    value: '',
    source: '8-7-4 · p.146',
    note:
        'The module runs no analysis: d_e per storey is the '
        "engineer's number from his own model, and without it "
        'there is no theta and no drift check.',
    kind: SeismicRowKind.notBuilt,
  ),
  SeismicRow(
    label: 'The map of figure 8-1',
    value: '',
    source: '8-4-1 · p.118',
    note:
        'The contours are not digitised. A place table (8-2-b) '
        'does not name needs a_g typed from the map.',
    kind: SeismicRowKind.notBuilt,
  ),
  SeismicRow(
    label: 'The numbers the project already holds',
    value: '',
    source: '8-7-1 · p.134',
    // Short on purpose: a note that wraps to five lines pushes the last row
    // of the sheet into the footnote at the foot of the page.
    note:
        'Typed here, not read from the project: the model has no '
        'storey weight, and a half-built model puts a number on the '
        'page that nobody chose.',
    kind: SeismicRowKind.notBuilt,
  ),
  SeismicRow(
    label: 'The element actions',
    value: '',
    source: '6-8-2-3 · p.6-86',
    note:
        'The column moments, the joint capacity and the two '
        'directions are in the engine and on no screen yet.',
    kind: SeismicRowKind.notBuilt,
  ),
];

/// The detailing the chosen grade asks for, item by item, as the page prints
/// it: what the clause asks, what this build does about it, and the file and
/// line that computes it when something does.
///
/// Every item of the clause is on the list, including the ones nothing
/// computes. A block that shows only what it carries reads as a block that
/// carries everything, and that is the reading 6-8-2-1 punishes: the grade is
/// a statement about detailing that exists, not about the one that was asked
/// for.
List<SeismicRow> seismicDetailingRows(
  DuctilityLevel? level, {
  Translate t = tr,
}) {
  final rows = <SeismicRow>[];
  for (final c in detailingClauses(level)) {
    for (final i in c.items) {
      rows.add(
        SeismicRow(
          label: '${c.clause} (${i.item}) ${i.text}',
          value: switch (i.state) {
            DetailingState.applied => t('applied'),
            DetailingState.partial => t('partly implemented'),
            DetailingState.missing => t('not implemented'),
          },
          source: i.where.isEmpty
              ? '${c.clause} · p.${c.page}'
              : '${c.clause} · p.${c.page} · ${i.where}',
          note: i.note,
          kind: switch (i.state) {
            DetailingState.applied => SeismicRowKind.value,
            DetailingState.partial => SeismicRowKind.partial,
            DetailingState.missing => SeismicRowKind.notBuilt,
          },
        ),
      );
    }
  }
  return rows;
}

/// The line the page cannot bury: R is not the grade, it is the detailing that
/// the grade asks for. It sits above the list, with the number that was
/// actually used and the clause that set it.
SeismicRow seismicRReasonRow(
  double r,
  DuctilityLevel level, {
  Translate t = tr,
}) => SeismicRow(
  label: 'R, and why it is this number',
  value: 'R = ${r.toStringAsFixed(2)}',
  source: '6-8-2-1 · p.6-81 · table (8-8) · 201 p.155',
  note: detailingReason(level),
  kind: SeismicRowKind.value,
);
