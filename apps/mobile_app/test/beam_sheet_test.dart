// The beam screen's values against the workbook's own row.
//
// Row 8 of the Beams sheet is the first beam, and its cached values are what
// the screen must show before anyone touches an input. This is the check that
// the screen reads the sheet rather than a hand-copied formula.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/eval/beam_sheet.dart';
import 'package:astruct/eval/evaluator.dart';
import 'package:astruct/eval/graph.dart';

void main() {
  final graphPath =
      Platform.environment['WORKBOOK_GRAPH'] ??
      '../../tools/graph/build334.graph.tsv.gz';
  final expectedPath =
      Platform.environment['WORKBOOK_EXPECTED'] ??
      '../../tools/graph/build334.expected.json.gz';

  test('beam row 10 reads what the workbook caches', () async {
    if (!File(graphPath).existsSync()) {
      markTestSkipped('graph not present at $graphPath');
      return;
    }
    final wb = await Workbook.load(graphPath);
    final ev = Evaluator(wb, beamSheetName);
    final sheet = BeamSheet(ev);
    final row = sheet.rowFromWorkbook(10);
    expect(row.width, 250.0);
    expect(row.depth, 500.0);
    expect(row.muPos, closeTo(67.2899271670519, 1e-9));
    expect(row.muNegLeft, closeTo(84.1775291666667, 1e-9));

    final result = sheet.design(row);
    final expected = jsonDecode(
      utf8.decode(gzip.decode(File(expectedPath).readAsBytesSync())),
    ) as Map<String, dynamic>;
    final cached =
        ((expected['sheets'] as Map<String, dynamic>)[beamSheetName] ??
                <String, dynamic>{})
            as Map<String, dynamic>;
    for (final c in [
      'AN',
      'AO',
      'AS',
      'AZ',
      'BL',
      'BM',
      'BP',
      'BU',
      'BV',
      'CF',
    ]) {
      final raw = cached['${c}10'];
      final want = raw is int ? raw.toDouble() : (raw as double);
      final got = result.number(c);
      expect(got, isNotNull, reason: '${c}10 did not compute');
      expect(
        got,
        closeTo(want, 1e-6 * (want.abs() < 1 ? 1 : want.abs())),
        reason: '${c}10',
      );
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
