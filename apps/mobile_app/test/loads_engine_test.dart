@Tags(['diagnostic'])
library;

// ignore_for_file: avoid_print
// The loads chain the app computes, against the values his sheet stores for the
// same cells. This is the verification, not a smoke test: it fails on a
// disagreement and prints both numbers.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/eval/value.dart';

import 'support/xlsx_workbook.dart';

import 'package:astruct/loads_engine.dart';

void main() {
  test('the load chain reproduces his Loads sheet', () async {
    final wb = await XlsxWorkbook.load(
      '/downloads/build334-de7afeb5.xlsx',
      only: {
        'المدخلات Inputs',
        'الأحمال Loads',
        'البلاطات Slabs',
        'جداول Tables',
      },
    );
    final inputs = workbookLoads(wb);
    expect(inputs, isNotNull, reason: 'one of the input cells is not stored');

    final mine = computeLoads(inputs!)!.byName;
    final sheet = wb.sheet('الأحمال Loads');

    var agree = 0;
    final differ = <String>[];
    for (final e in LoadsResult.cells.entries) {
      final stored = sheet[e.value]?.cached;
      final s = stored != null && stored.k == VK.num ? stored.n! : null;
      final c = mine[e.key]!;
      if (s == null) {
        differ.add('${e.key} ${e.value}: not stored');
        continue;
      }
      final same = (s - c).abs() <= (s.abs() * 1e-9 + 1e-9);
      if (same) {
        agree++;
      } else {
        differ.add(
          '${e.key} ${e.value}: his ${s.toStringAsFixed(6)} mine ${c.toStringAsFixed(6)}',
        );
      }
      print(
        '${e.key.padRight(14)} ${e.value.padRight(4)} his ${s.toStringAsFixed(6).padLeft(12)}  mine ${c.toStringAsFixed(6).padLeft(12)}  ${same ? "agree" : "DIFFER"}',
      );
    }
    print('loads chain: $agree of ${LoadsResult.cells.length} agree');
    for (final d in differ) {
      print('  $d');
    }
    expect(differ, isEmpty, reason: differ.join('; '));
  });
}
