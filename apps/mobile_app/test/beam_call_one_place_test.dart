import 'dart:io';

import 'package:astruct/bar_schedules.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/dxf/beam_dxf.dart';
import 'package:astruct/dxf/dxf_document.dart';
import 'package:astruct/report/beam_pdf.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/report/doc_l10n.dart';

// One member, one call. The schedule row, the sheet and the drawing all have to
// print the same bars for the same beam. Each of the three used to work the
// count out for itself, and that is how a beam the table priced at 7Ø10 came
// out of the drawing as 3 phi 16.

/// The grades the test designs with. A project with no grades prints NO
/// MATERIALS on every row, which would make this test pass by printing nothing.
const _fcu = 30.0;
const _fy = 400.0;

/// The text in a drawing, in drawing order.
List<String> _dxfTexts(DxfDocument doc) => [
  for (final e in doc.entities)
    if (e is DxfText) e.text,
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the schedule, the sheet and the drawing print one call', () async {
    final model = BuildingModel();
    final checked = <String>[];

    for (final line in model.beamLines) {
      final design = designBeamLineWithLoads(model, line, fcu: _fcu, fy: _fy)!;
      final schedule = beamElementSchedules(
        model,
        line,
        design,
        nominalMaxAggMm: 20,
      ).first;
      final calls = drawnBeamCalls(schedule);

      // 1. The table. Its rows are where the call is decided, so a row that
      // carries no number is a failure here, not a reason to skip the line.
      expect(
        calls.bottomLabel,
        matches(RegExp(r'^\d+Ø\d+$')),
        reason: '${line.name}: the schedule has no bottom call to print',
      );
      expect(
        calls.topLabel,
        matches(RegExp(r'^\d+Ø\d+$')),
        reason: '${line.name}: the schedule has no top call to print',
      );
      final bottomRow = schedule.rows.firstWhere((r) => r.mark.endsWith('-B1'));
      expect(bottomRow.count, calls.bottomCount, reason: line.name);
      expect(bottomRow.diameterMm, calls.bottomDiaMm, reason: line.name);

      // 2. The sheet. Read the page's own text back, so a report that drew a
      // second rule's number instead of the row's is caught.
      final bytes = await BeamPdfReport(
        lang: DocLang.english,
        projectName: 'One call',
        revision: 'A',
        date: DateTime(2026, 12, 24),
        inputs: design.inputs,
        design: design.design,
        calls: calls,
        member: 'Beam ${line.name}',
        isDemo: false,
      ).build();
      final dir = Directory('/downloads');
      final path =
          '${(dir.existsSync() ? dir : Directory.systemTemp).path}'
          '/beam-one-call-${line.name}.pdf';
      File(path).writeAsBytesSync(bytes);
      final page = _pdfText(path);
      // A reader missing from the machine is not a defect in the drawing, and
      // a bare null here read as one for an hour tonight. The failure names the
      // missing binary and says what it is, so the next person does not go
      // looking through the beam engine for it.
      if (page == null) {
        fail(
          'pdftotext is not installed on this machine, so the page this test '
          'wrote could not be read. The page itself is at $path. Install '
          'poppler-utils (the workflows install it) and run this test again: '
          'nothing here says the drawing is wrong.',
        );
      }
      expect(
        page.replaceAll(RegExp(r'\s+'), ' '),
        contains(calls.bottomLabel),
        reason:
            '${line.name}: the sheet does not print the schedule bottom call',
      );
      expect(
        page,
        contains(calls.topLabel),
        reason: '${line.name}: the sheet does not print the schedule top call',
      );

      // 3. The drawing.
      final drawing = BeamDxf(
        line: line,
        design: design.design,
        inputs: design.inputs,
        calls: calls,
        projectName: 'One call',
        date: DateTime(2026, 12, 24),
        isDemo: false,
      ).build();
      final texts = _dxfTexts(drawing);
      expect(
        texts.any((t) => t.contains(calls.bottomLabel)),
        isTrue,
        reason: '${line.name}: the drawing does not print the bottom call',
      );
      expect(
        texts.any((t) => t.contains(calls.topLabel)),
        isTrue,
        reason: '${line.name}: the drawing does not print the top call',
      );

      checked.add('${line.name}: ${calls.bottomLabel} / ${calls.topLabel}');
    }

    expect(checked, isNotEmpty, reason: 'the model has no beam lines to check');
    // ignore: avoid_print
    print('one call, ${checked.length} beam lines: ${checked.join('; ')}');
  });
}

/// The page as text. The runner has no pdftotext, and a test that dies on a
/// missing tool reads as a failure of the sheet.
String? _pdfText(String path) {
  if (Process.runSync('which', ['pdftotext']).exitCode != 0) return null;
  final r = Process.runSync('pdftotext', ['-layout', path, '-']);
  if (r.exitCode != 0) fail('pdftotext could not read the page: ${r.stderr}');
  return r.stdout as String;
}
