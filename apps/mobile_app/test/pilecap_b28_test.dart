@Tags(['diagnostic'])
library;
// ignore_for_file: avoid_print

// One cell, taken apart: Pile Cap B28, which his file stores as 780 and the
// app's evaluator reads as 0. Each part of its formula is evaluated on its own
// in a scratch cell that sits in the same row, so ROW() answers what it
// answers inside B28.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/eval/evaluator.dart';
import 'package:astruct/eval/graph.dart';
import 'package:astruct/eval/parser.dart';
import 'package:astruct/eval/value.dart';
import 'package:astruct/eval/xlsx_workbook.dart';

void main() {
  test('B28, one part at a time', () async {
    const sheet = 'كاب خوازيق Pile Cap';
    final file = await XlsxWorkbook.load('/downloads/build334-de7afeb5.xlsx');
    final shadow = Workbook(file.sheets, file.names);
    final cells = shadow.sheet(sheet);
    final ev = Evaluator(shadow, sheet);

    String t(V v) => v.k == VK.num
        ? 'num ${v.n}'
        : v.k == VK.str
            ? 'str "${v.s}"'
            : v.k == VK.err
                ? "err ${v.err}"
                : v.k.toString();

    print('stored B28 = ${t(file.sheet(sheet)['B28']!.cached)}');
    print('stored C25 = ${t(file.sheet(sheet)['C25']!.cached)}');
    print('stored C7  = ${t(file.sheet(sheet)['C7']!.cached)}');

    final probes = <String, String>{
      'ROW': 'ROW()',
      'MATCH': r'MATCH($C25,$B$252:$B$260,0)',
      'INDEX-row-col': r'INDEX($C$252:$Z$260,MATCH($C25,$B$252:$B$260,0),2*(ROW()-28)+1)',
      'INDEX-fixed': r'INDEX($C$252:$Z$260,3,1)',
      'INDEX-1arg-range': r'INDEX($C$252:$C$260,3)',
      'full': r'IFERROR(INDEX($C$252:$Z$260,MATCH($C25,$B$252:$B$260,0),2*(ROW()-28)+1)*$C7,"")',
      'product': r'INDEX($C$252:$Z$260,3,1)*$C7',
    };
    var n = 0;
    for (final e in probes.entries) {
      final ref = 'ZZ${28 + n}';
      // Same row 28 for the first probe only; the rest need row 28 too, so all
      // probes sit in row 28's band and ROW() is fixed by the cell's own row.
      n++;
      cells[ref] = Cell(e.value, const V.empty());
      try {
        final v = ev.cell(sheet, ref);
        print('${e.key.padRight(16)} $ref -> ${t(v)}');
      } catch (err) {
        print('${e.key.padRight(16)} $ref -> THREW $err');
      }
      cells.remove(ref);
    }

    // The same probes again, all in row 28's own column band, so ROW() = 28.
    for (final e in probes.entries) {
      final ref = 'ZY28';
      cells[ref] = Cell(e.value, const V.empty());
      try {
        print('row28 ${e.key.padRight(16)} -> ${t(ev.cell(sheet, ref))}');
      } catch (err) {
        print('row28 ${e.key.padRight(16)} -> THREW $err');
      }
      cells.remove(ref);
    }
    print(parseFormula('ROW()').runtimeType);
  });
}
