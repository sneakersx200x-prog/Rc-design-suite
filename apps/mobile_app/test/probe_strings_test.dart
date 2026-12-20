@Tags(['diagnostic'])
library;
// ignore_for_file: avoid_print

import 'package:flutter_test/flutter_test.dart';
import 'package:monsha/eval/value.dart';
import 'package:monsha/eval/xlsx_workbook.dart';

void main() {
  test('string cells around C25', () async {
    const sheet = 'قاعدة مشتركة Combined Footing';
    final file = await XlsxWorkbook.load('/downloads/build334-de7afeb5.xlsx');
    final cells = file.sheet(sheet);
    for (final ref in ['C4', 'D4', 'E7', 'C7', 'B6', 'E37']) {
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
