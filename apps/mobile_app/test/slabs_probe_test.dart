// ignore_for_file: avoid_print
import 'package:flutter_test/flutter_test.dart';
import 'package:monsha/eval/xlsx_workbook.dart';

void main() {
  test('slabs header rows', () async {
    final wb = await XlsxWorkbook.load('/downloads/build334-de7afeb5.xlsx', only: {'البلاطات Slabs'});
    final s = wb.sheet('البلاطات Slabs');
    for (var r = 1; r <= 23; r++) {
      final keys = s.keys.where((k) => RegExp('^[A-Z]{1,2}$r\$').hasMatch(k)).toList();
      final out = <String>[];
      for (final k in keys) {
        final v = s[k]!.cached;
        final t = v.s ?? '';
        if (t.isNotEmpty) out.add('$k=$t');
      }
      if (out.isNotEmpty) print('R$r :: ${out.take(30).join('  ')}');
    }
  });
}
