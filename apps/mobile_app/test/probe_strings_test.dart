@Tags(['diagnostic'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:monsha/eval/value.dart';
import 'package:monsha/eval/xlsx_workbook.dart';

void main() {
  test('string cells around C25', () async {
    const sheet = 'كاب خوازيق Pile Cap';
    final file = await XlsxWorkbook.load('/downloads/build334-de7afeb5.xlsx');
    final cells = file.sheet(sheet);
    for (final ref in ['C25', 'B25', 'B252', 'B253', 'B254', 'B255', 'B256', 'B257', 'B258', 'B259', 'B260', 'F196']) {
      final v = cells[ref]?.cached;
      print('$ref k=${v?.k} s="${v?.s}" n=${v?.n}');
    }
    // how many string cells the reader holds at all
    var strs = 0, empties = 0;
    for (final e in cells.entries) {
      if (e.value.cached.k == VK.str) strs++;
      if (e.value.cached.k == VK.empty) empties++;
    }
    print('sheet cells=${cells.length} strings=$strs empty=$empties');
  });
}
