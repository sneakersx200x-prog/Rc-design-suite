@Tags(['diagnostic'])
library;
// ignore_for_file: avoid_print

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/eval/value.dart';
import 'package:astruct/eval/xlsx_workbook.dart';

void main() {
  test('string cells around C25', () async {
    const sheet = 'الكمرات Beams';
    final file = await XlsxWorkbook.load('/downloads/build357-c521a358.xlsx');
    final cells = file.sheet(sheet);
    for (final ref in ['EG10', 'T10', 'M10', 'AN10']) {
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
