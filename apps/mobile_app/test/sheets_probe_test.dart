@Tags(['diagnostic'])
library;

// ignore_for_file: avoid_print
//
// Reads his workbook from /downloads to print a header row into the build log.
// Not a guard: it is skipped by the default run, which has no copy of his file.
import 'package:flutter_test/flutter_test.dart';

import 'support/xlsx_workbook.dart';

void main() {
  test('pile cap layout', () async {
    final wb = await XlsxWorkbook.load(
      '/downloads/build334-de7afeb5.xlsx',
      only: {'كاب خوازيق Pile Cap'},
    );
    final s = wb.sheet('كاب خوازيق Pile Cap');
    for (var r = 1; r <= 30; r++) {
      final keys = s.keys
          .where((k) => RegExp('^[A-Z]{1,2}$r\$').hasMatch(k))
          .toList();
      final out = <String>[];
      for (final k in keys) {
        final v = s[k]!.cached;
        final t = (v.s ?? v.n?.toString() ?? '');
        if (t.isNotEmpty && t.length < 34) out.add('$k=$t');
      }
      if (out.isNotEmpty) print('R$r :: ${out.take(22).join('  ')}');
    }
  });
}
