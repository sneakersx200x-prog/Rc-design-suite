import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The citation register is only worth having if a row cannot be added without
// saying what kind of thing it is, where it was read, and what the engine does
// with it. That last column is the one that would have caught the beam defect:
// 6-8-2-2-3 existed on a page and was attached to the wrong rule.

void main() {
  final file = File('doc/CITATIONS-SEISMIC.md');
  final text = file.existsSync() ? file.readAsStringSync() : '';

  test('the register exists and names the edition it was read from', () {
    expect(file.existsSync(), isTrue, reason: 'doc/CITATIONS-SEISMIC.md');
    expect(
      text,
      contains(
        '322001330e316b4caf0adf09b9f7bf982b8e13e37f5956961f548957b4a8ec84',
      ),
    );
    expect(text, contains('2025'));
  });

  test('every entry row carries code, kind, page and what the engine does', () {
    final rows = text.split('\n').where((l) => l.startsWith('| `')).toList();
    expect(rows.length, greaterThan(10), reason: 'the register has entries');
    for (final row in rows) {
      final cells = row.split('|').map((c) => c.trim()).toList();
      // Leading and trailing pipes make the first and last cells empty.
      final body = cells.sublist(1, cells.length - 1);
      expect(
        body.length,
        greaterThanOrEqualTo(5),
        reason:
            'row needs code, kind, page, status and what the engine does: $row',
      );
      final kind = body[1];
      expect(
        kind.contains('بند') ||
            kind.contains('معادلة') ||
            kind.contains('شكل') ||
            kind.contains('معامل'),
        isTrue,
        reason: 'a row must say what kind of thing it is: $row',
      );
      final page = body[2];
      expect(
        page.isNotEmpty,
        isTrue,
        reason: 'a row must say where it was read: $row',
      );
      final whatTheEngineDoes = body.last;
      expect(
        whatTheEngineDoes.length,
        greaterThan(10),
        reason: 'a row must say what the engine does with it: $row',
      );
    }
  });

  test('the open gaps are named, not closed by a number', () {
    expect(text, contains('إزاحة العمود'));
    expect(text, contains('قطر كانة الربط'));
    expect(text, contains('A_sm/A_s'));
  });
}
