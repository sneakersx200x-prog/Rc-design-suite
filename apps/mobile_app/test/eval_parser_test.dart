// Every formula in the workbook has to parse here, or a screen would be
// missing a number the build can compute. The graph is generated from the
// reference workbook by the build job; when it is absent the test says so
// instead of passing quietly over nothing.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/eval/parser.dart';

void main() {
  final path =
      Platform.environment['WORKBOOK_GRAPH'] ??
      '../../tools/graph/build334.graph.tsv.gz';
  final file = File(path);

  test('every workbook formula parses', () async {
    if (!file.existsSync()) {
      markTestSkipped('graph not present at $path');
      return;
    }
    var total = 0;
    final failures = <String>[];
    final lines = file
        .openRead()
        .transform(gzip.decoder)
        .transform(utf8.decoder)
        .transform(const LineSplitter());
    var inSheet = false;
    var sheetName = '';
    await for (final line in lines) {
      if (line.startsWith('#')) {
        final parts = line.split('\t');
        inSheet = parts[0] == '#sheet';
        if (inSheet && parts.length > 1) sheetName = parts[1];
        continue;
      }
      if (!inSheet) continue;
      final parts = line.split('\t');
      if (parts.length < 3 || parts[1].isEmpty) continue;
      total++;
      try {
        parseFormulaUncached(parts[1]);
      } catch (e) {
        failures.add('$sheetName!${parts[0]}: $e');
      }
    }
    expect(total, greaterThan(600000));
    expect(
      failures.length,
      0,
      reason:
          '${failures.length} formulas did not parse; first 10: ${failures.take(10).join(' | ')}',
    );
  }, timeout: const Timeout(Duration(minutes: 10)));
}
