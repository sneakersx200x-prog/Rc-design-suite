@Tags(['diagnostic'])
library;

// ignore_for_file: avoid_print

// The disagreement count across the five screens, against his file: what the
// file stored for each cell a screen shows, and what the same cell's own
// formula computes. Printed here, in the build log; the screens say it in one
// line under the value.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/eval/evaluator.dart';
import 'package:astruct/eval/graph.dart';
import 'package:astruct/eval/value.dart';

import 'support/xlsx_workbook.dart';

String _text(V v) {
  if (v.k == VK.num) {
    final n = v.n!;
    return n == n.roundToDouble() ? n.toStringAsFixed(0) : n.toStringAsFixed(2);
  }
  if (v.k == VK.str) return v.s ?? '';
  return '';
}

bool _same(V a, V b) {
  if (a.k == VK.num && b.k == VK.num) {
    final d = (a.n! - b.n!).abs();
    return d <= (a.n!.abs() * 1e-6 + 1e-6);
  }
  return _text(a) == _text(b);
}

void main() {
  test('five screens: stored against the same cell calculated', () async {
    final file = await XlsxWorkbook.load('/downloads/build334-de7afeb5.xlsx');
    final shadow = Workbook(file.sheets, file.names);

    var total = 0, differ = 0, same = 0, missing = 0;

    Future<void> check(
      String sheetName,
      List<String> refs,
      String label,
    ) async {
      final stored = file.sheet(sheetName);
      final ev = Evaluator(shadow, sheetName);
      for (final ref in refs) {
        total++;
        final s = stored[ref]?.cached ?? const V.empty();
        if (s.k == VK.empty) {
          missing++;
          print('$label $ref not stored');
          continue;
        }
        V c;
        try {
          c = ev.cell(sheetName, ref);
        } catch (e) {
          print('$label $ref cannot be calculated: $e');
          continue;
        }
        if (_same(s, c)) {
          same++;
        } else {
          differ++;
          print('$label $ref stored="${_text(s)}" calculated="${_text(c)}"');
        }
      }
    }

    await check('الكمرات Beams', [
      for (final c in ['AT', 'BA', 'BF', 'BP', 'BU', 'CF', 'EG']) '${c}10',
    ], 'Beams');
    await check('البلاطات Slabs', [
      for (final c in ['F', 'G', 'H', 'L', 'AL', 'AQ', 'AR', 'AS', 'AT', 'BL'])
        '${c}24',
    ], 'Slabs');
    await check('كاب خوازيق Pile Cap', const [
      'C4',
      'C7',
      'C8',
      'C9',
      'C24',
    ], 'PileCap');

    // The columns and footings blocks are found by name in their sheets.
    String rowNamed(Map<String, Cell> cells, String col, String name) {
      for (final e in cells.entries) {
        final m = RegExp('^$col(\\d+)\$').firstMatch(e.key);
        if (m != null && (e.value.cached.s ?? '') == name) return m.group(1)!;
      }
      return '';
    }

    final colCells = file.sheet('الأعمدة Columns');
    final colRow = rowNamed(colCells, 'H', 'C1-G2');
    print('Columns row $colRow');
    if (colRow.isNotEmpty) {
      await check('الأعمدة Columns', [
        for (final c in ['H', 'I', 'J', 'K', 'L', 'M', 'N', 'Y']) '$c$colRow',
      ], 'Columns');
    }

    final footCells = file.sheet('القواعد Footings');
    final footRow = rowNamed(footCells, 'C', 'F5');
    print('Footings row $footRow');
    if (footRow.isNotEmpty) {
      await check('القواعد Footings', [
        for (final c in ['C', 'E', 'F', 'G', 'M', 'R', 'S']) '$c$footRow',
      ], 'Footings');
    }

    print(
      'five screens: cells=$total same=$same differ=$differ not-stored=$missing',
    );

    // The pile cap chain, step by step, so the cell that collapses is named.
    final pc = file.sheet('كاب خوازيق Pile Cap');
    final ev = Evaluator(shadow, 'كاب خوازيق Pile Cap');
    for (final ref in [
      'C24',
      'B28',
      'D28',
      'F28',
      'G28',
      'C64',
      'C65',
      'L28',
      'C66',
      'H28',
    ]) {
      final st = pc[ref]?.cached;
      String calc;
      try {
        calc = _text(ev.cell('كاب خوازيق Pile Cap', ref));
      } catch (e) {
        calc = 'THREW $e';
      }
      print(
        'pilecap $ref stored=${st == null ? "none" : _text(st)} calc=$calc',
      );
    }
  });
}
