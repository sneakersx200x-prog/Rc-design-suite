@Tags(['diagnostic'])
library;

// ignore_for_file: avoid_print
// Every beam row in his sheet, the app's own evaluation against the value his
// file stored for the same cell. The count and the first disagreement are what
// the report quotes.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/eval/beam_sheet.dart';
import 'package:astruct/eval/evaluator.dart';
import 'package:astruct/eval/graph.dart';
import 'package:astruct/eval/value.dart';

import 'support/xlsx_workbook.dart';

void main() {
  test('every beam row: app against his stored values', () async {
    final file = await XlsxWorkbook.load(
      '/downloads/build334-de7afeb5.xlsx',
      only: {beamSheetName},
    );
    final asset = await Workbook.load(
      '/workspace/rc_design_suite/tools/graph/build334.graph.tsv.gz',
    );
    final stored = file.sheet(beamSheetName);
    final ev = Evaluator(asset, beamSheetName);

    // A row is a beam when his sheet gives it an id in column A or a span.
    final rows = <int>[];
    for (var r = 8; r <= 200; r++) {
      final span = stored['M$r']?.cached;
      if (span != null && span.k == VK.num && span.n! > 0) rows.add(r);
    }

    var cells = 0, agree = 0, differ = 0, missing = 0;
    String? first;
    final rowsWithDisagreement = <int>{};
    for (final r in rows) {
      for (final c in BeamSheet.outputColumns) {
        final ref = '$c$r';
        final s = stored[ref]?.cached ?? const V.empty();
        if (s.k == VK.empty) {
          missing++;
          continue;
        }
        V mine;
        try {
          mine = ev.cell(beamSheetName, ref);
        } catch (_) {
          differ++;
          rowsWithDisagreement.add(r);
          first ??=
              '$ref could not be computed; his file stores ${s.k == VK.num ? s.n : s.s}';
          continue;
        }
        cells++;
        var same = false;
        if (s.k == VK.num && mine.k == VK.num) {
          same = (s.n! - mine.n!).abs() <= (s.n!.abs() * 1e-6 + 1e-6);
        } else {
          same = (s.s ?? '') == (mine.s ?? '');
        }
        if (same) {
          agree++;
        } else {
          print(
            'DIFF $ref his=${s.k == VK.num ? s.n : (s.s ?? '')} app=${mine.k == VK.num ? mine.n : (mine.s ?? '')}',
          );
          differ++;
          rowsWithDisagreement.add(r);
          first ??=
              '$ref: his file ${s.k == VK.num ? s.n : s.s}  app ${mine.k == VK.num ? mine.n : mine.s}';
        }
      }
    }
    print(
      'beams: rows=${rows.length} cells=$cells agree=$agree differ=$differ not-stored=$missing',
    );
    print(
      'rows with a disagreement: ${rowsWithDisagreement.length} -> ${rowsWithDisagreement.toList()..sort()}',
    );
    print('first disagreement: $first');
  });
}
