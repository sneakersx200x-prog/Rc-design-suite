@Tags(['diagnostic'])
library;

// ignore_for_file: avoid_print

// The cross-check the parent asked for: what the app's own arithmetic computes,
// against what the workbook stored for the same cell. A disagreement is printed
// here, in the build log, and never shown on a screen in place of either value.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/eval/beam_sheet.dart';
import 'package:astruct/eval/evaluator.dart';
import 'package:astruct/eval/graph.dart';
import 'package:astruct/eval/value.dart';

import 'support/xlsx_workbook.dart';

void main() {
  test('beam row 10: computed against stored', () async {
    const sheet = 'الكمرات Beams';
    final file = await XlsxWorkbook.load('/downloads/build334-de7afeb5.xlsx');
    final asset = await Workbook.load(
      '/workspace/rc_design_suite/tools/graph/build334.graph.tsv.gz',
    );
    final stored = file.sheet(sheet);
    final ev = Evaluator(asset, sheet);

    var same = 0, differ = 0, missing = 0;
    for (final col in BeamSheet.outputColumns) {
      final ref = '${col}10';
      final s = stored[ref]?.cached ?? const V.empty();
      final c = ev.cell(sheet, ref);
      if (s.k == VK.empty) {
        missing++;
        continue;
      }
      if (s.k == VK.num && c.k == VK.num) {
        if ((s.n! - c.n!).abs() <= (s.n!.abs() * 1e-9 + 1e-9)) {
          same++;
        } else {
          differ++;
          print('DIFF $ref stored=${s.n} computed=${c.n}');
        }
      } else if ((s.s ?? '') == (c.s ?? '')) {
        same++;
      } else {
        differ++;
        print('DIFF $ref stored="${s.s}" computed="${c.s}"');
      }
    }
    print('row 10: same=$same differ=$differ not-stored=$missing');
  });
}
