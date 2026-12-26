import '../slab_engine.dart';
import '../l10n.dart';
import '../slab_two_way.dart';
import 'report_doc.dart';

/// The slab's own page, built out of the same numbers the screen shows: the
/// engine's chain, row by row, with the verification each row carries, and the
/// design's own results above it.
ReportDoc slabReportDoc({
  required String projectName,
  required SlabInputs inputs,
  required TwoWayDesign d,
  String member = 'Two-way solid slab',
}) {
  final rows = inputs.results;
  final worst = rows.any((r) => r.state == Verification.invalid)
      ? Verification.invalid
      : rows.any((r) => r.state == Verification.review)
      ? Verification.review
      // No permission to skip the deflection calculation and no deflection
      // result: a sheet that is otherwise clean is still REVIEW, because one
      // thing on it could not be established.
      : !d.thicknessPath.skipDeflectionAvailable
      ? Verification.review
      : rows.any((r) => r.state == Verification.arithmeticOnly)
      ? Verification.arithmeticOnly
      : Verification.codeVerified;

  return ReportDoc(
    projectName: projectName,
    title: member,
    subtitle: 'ECP 203-2025 · two-way solid slab · one panel',
    meta: [
      ReportRow(
        label: 'Panel',
        value:
            '${d.shortSpan.toStringAsFixed(2)} × ${d.longSpan.toStringAsFixed(2)}',
        unit: 'm',
      ),
      ReportRow(label: 'L/S', value: d.ratio.toStringAsFixed(3)),
      ReportRow(label: 'Case', value: '${d.caseNumber}'),
      ReportRow(
        label: 'f_cu',
        value: inputs.fcu.toStringAsFixed(0),
        unit: 'N/mm²',
      ),
      ReportRow(
        label: 'f_y',
        value: inputs.fy.toStringAsFixed(0),
        unit: 'N/mm²',
      ),
      ReportRow(
        label: 'Cover',
        value: inputs.cover.toStringAsFixed(0),
        unit: 'mm',
      ),
      ReportRow(
        label: 'Bar',
        value: inputs.barDiameter.toStringAsFixed(0),
        unit: 'mm',
      ),
    ],
    sections: [
      ReportSection('GEOMETRY AND LOAD', [
        ReportRow(
          label: 'Thickness required',
          value: d.thicknessRequired.toStringAsFixed(1),
          unit: 'mm',
          source: d.thicknessPath.basis,
          tag: d.thicknessOk ? 'CODE-VERIFIED' : 'FAIL',
        ),
        ReportRow(
          label: 'Thickness adopted',
          value: d.thickness.toStringAsFixed(0),
          unit: 'mm',
          source: 'the model',
        ),
        // q_u is the design shear stress at the critical section, not a load:
        // the engine divides the factored load by the effective depth, and the
        // row beside it compares q_cu 0.16 sqrt(fcu/gamma_c) against it in
        // N/mm2. Printed as a load in kN/m2 it read 0.29 against a model at
        // 15.5 kN/m2, which looks like a mistake on a sheet a man signs.
        ReportRow(
          label: 'Shear stress q_u',
          value: d.qu.toStringAsFixed(3),
          unit: 'N/mm²',
          source: 'Loads screen, 1.4 D + 1.6 L',
        ),
        ReportRow(
          label: 'Concrete shear stress q_cu',
          value: d.qcu.toStringAsFixed(3),
          unit: 'N/mm²',
          source: 'Eq 4-46',
        ),
      ]),
      ReportSection('MOMENTS', [
        ReportRow(
          label: 'M+ short, code route',
          value: d.mPosShortCode.toStringAsFixed(2),
          unit: unitOf('kN·m'),
          source: 'Eq 4-82 / Eq 6-8',
          tag: 'CODE-VERIFIED',
        ),
        ReportRow(
          label: 'M+ short, table route',
          value: d.mPosShortTable.toStringAsFixed(2),
          unit: unitOf('kN·m'),
          source: 'the plate table his workbook designs from',
          tag: 'ARITHMETIC ONLY',
        ),
        ReportRow(
          label: 'M+ short, design',
          value: d.mPosShort.toStringAsFixed(2),
          unit: unitOf('kN·m'),
          source: 'the larger of the two routes',
        ),
        ReportRow(
          label: 'M+ long, design',
          value: d.mPosLong.toStringAsFixed(2),
          unit: unitOf('kN·m'),
          source: 'the larger of the two routes',
        ),
        ReportRow(
          label: 'M− short / long',
          value:
              '${d.mNegShort.toStringAsFixed(2)} / ${d.mNegLong.toStringAsFixed(2)}',
          unit: unitOf('kN·m'),
          source: 'the table route alone',
        ),
      ]),
      ReportSection('STEEL, mm²/m', [
        ReportRow(
          label: 'Sagging, short',
          value: d.asPosShort.toStringAsFixed(0),
        ),
        ReportRow(
          label: 'Hogging, short',
          value: d.asNegShort.toStringAsFixed(0),
        ),
        ReportRow(
          label: 'Sagging, long',
          value: d.asPosLong.toStringAsFixed(0),
        ),
        ReportRow(
          label: 'Hogging, long',
          value: d.asNegLong.toStringAsFixed(0),
        ),
        ReportRow(
          label: 'Minimum',
          value: d.asMinPerMetreMm2.toStringAsFixed(0),
          source: 'the sheet\'s minimum-steel MAX',
        ),
      ]),
    ],
    verdictWord: worst.label,
    verdictNote: [
      'Thickness ${d.thicknessOk ? 'meets' : 'does not meet'} the required ${d.thicknessRequired.toStringAsFixed(1)} mm; '
          'flexure ${d.flexureOk ? 'passes' : 'fails'}, shear ${d.shearOk ? 'passes' : 'fails'}. '
          // The span/depth ratio is the code's floor and Eq 4-82 its permission
          // to skip the deflection calculation. Where a condition of the
          // equation fails there is no permission and the engine holds no
          // deflection result, so the sentence says that instead of claiming a
          // pass on a rule that is not a calculation.
          '${d.thicknessPath.skipDeflectionAvailable ? 'Deflection is covered by Eq 4-82, its five conditions standing.' : 'Deflection was not separately computed: the thickness is set by the span/depth ratio of cl. ${d.thicknessPath.clauseRef} and no deflection calculation stands behind it.'}',
      // A review sentence that already ends in a full stop, joined under one
      // more, read "its own.." on the page.
      if (d.reviews.isNotEmpty)
        'Stated, not assumed: ${d.reviews.map(_filled).join('; ')}.',
    ].join(' '),
    drawingNote:
        'The panel in section at the thickness and cover it was designed to. '
        'The bars are drawn at the diameter chosen, at the spacing the design states.',
  );
}

/// A review line with its values in it, in the engine's own English. The doc is
/// the text report, which has no language of its own yet; the sheet is the
/// surface that translates, and it reads the same key.
String _filled(ReviewLine r) {
  var s = r.key;
  for (var i = 0; i < r.values.length; i++) {
    s = s.replaceAll('{$i}', r.values[i]);
  }
  return s;
}
