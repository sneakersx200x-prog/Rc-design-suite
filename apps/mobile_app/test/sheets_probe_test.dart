import 'package:flutter_test/flutter_test.dart';
import 'package:monsha/eval/xlsx_workbook.dart';

void main() {
  test('rows of the other three sheets', () async {
    final wb = await XlsxWorkbook.load('/downloads/build334-de7afeb5.xlsx');
    for (final sheet in ['كاب خوازيق Pile Cap', 'القواعد Footings', 'الأعمدة Columns']) {
      final s = wb.sheet(sheet);
      print('=== $sheet (${s.length} cells)');
      for (final r in [9, 10, 11, 23, 24, 25]) {
        final keys = s.keys.where((k) => RegExp('^[A-Z]{1,2}$r\$').hasMatch(k)).toList();
        final out = <String>[];
        for (final k in keys) {
          final v = s[k]!.cached;
          final t = (v.s ?? v.n?.toString() ?? '');
          if (t.isNotEmpty && t.length < 40) out.add('$k=$t');
        }
        if (out.isNotEmpty) print('R$r :: ${out.take(26).join('  ')}');
      }
    }
  });
}
