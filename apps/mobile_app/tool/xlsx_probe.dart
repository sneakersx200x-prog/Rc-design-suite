// ignore_for_file: avoid_print
import 'dart:io';

import '../test/support/xlsx_workbook.dart';

Future<void> main() async {
  final path =
      Platform.environment['XLSX'] ?? '/downloads/build334-de7afeb5.xlsx';
  final t0 = DateTime.now();
  final wb = await XlsxWorkbook.load(path);
  final t1 = DateTime.now();
  final beams = wb.sheet('الكمرات Beams');
  print(
    'open all sheets: ${t1.difference(t0).inMilliseconds} ms, sheets=${wb.sheets.length}, names=${wb.names.length}',
  );
  for (final ref in [
    'T10',
    'AA10',
    'M10',
    'AH10',
    'AF10',
    'AG10',
    'AI10',
    'AJ10',
  ]) {
    final c = beams[ref];
    print('$ref ${c?.formula == null ? "-" : c!.formula} => ${c?.cached}');
  }
  final t2 = DateTime.now();
  final one = await XlsxWorkbook.load(path, only: {'الكمرات Beams'});
  final t3 = DateTime.now();
  print(
    'open one sheet: ${t3.difference(t2).inMilliseconds} ms, sheets=${one.sheets.length}',
  );
}
