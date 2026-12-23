@Tags(['diagnostic'])
library;

// ignore_for_file: avoid_print
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/eval/value.dart';

import 'support/xlsx_workbook.dart';

void main() {
  test('how long the file takes to read', () async {
    final sw = Stopwatch()..start();
    final all = await XlsxWorkbook.load('/downloads/build334-de7afeb5.xlsx');
    print(
      'all sheets: ${sw.elapsedMilliseconds} ms, sheets=${all.sheets.length}',
    );
    sw.reset();
    final one = await XlsxWorkbook.load(
      '/downloads/build334-de7afeb5.xlsx',
      only: {'الكمرات Beams'},
    );
    print(
      'one sheet: ${sw.elapsedMilliseconds} ms, sheets=${one.sheets.length}',
    );
    final beams = one.sheet('الكمرات Beams');
    print('EG10 = ${beams['EG10']?.cached.s}');
    print('T10 = ${beams['T10']?.cached.n}');
    final pc = all.sheet('كاب خوازيق Pile Cap');
    print('pilecap C25 = ${pc['C25']?.cached.s}');
    expect(beams['EG10']?.cached.k, VK.str);
  });
}
