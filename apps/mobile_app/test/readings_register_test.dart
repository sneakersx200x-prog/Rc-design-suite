import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The readings register's compliance table is a set of claims about the code,
// and people build rows on it: a row saying «not applied» is what sent the
// wall's 6-8-3-3 rows the wrong way for an hour, because the engine applied it
// and the table said it did not.
//
// So every row now names the file or the function it rests on, and this walks
// the table and checks the locators against the code. It catches a file that
// was renamed, a symbol that was moved out, a line number past the end of its
// file, and a row that names nothing at all. It cannot catch a symbol that
// moved INSIDE a file - that needs a reader - and it does not claim to.
void main() {
  final register = File('../../docs/references/ecp203-readings.md');
  final lib = Directory('lib');

  /// Every dart source under lib/, keyed by file name, with its lines.
  Map<String, List<String>> sources() {
    final out = <String, List<String>>{};
    for (final f in lib.listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      out[f.uri.pathSegments.last] = f.readAsLinesSync();
    }
    return out;
  }

  /// The compliance rows: four cells, and a status in the middle.
  List<(String clause, String status, String detail)> rows() {
    const statuses = {'مطبّق', 'جزء', 'مش مطبّق'};
    final out = <(String, String, String)>[];
    for (final line in register.readAsLinesSync()) {
      if (!line.trimLeft().startsWith('|')) continue;
      final cells = line
          .split('|')
          .map((c) => c.trim())
          .where((c) => c.isNotEmpty)
          .toList();
      if (cells.length != 4) continue;
      if (!statuses.contains(cells[2])) continue;
      out.add((cells[0], cells[2], cells[3]));
    }
    return out;
  }

  test('the register still has its compliance table', () {
    expect(register.existsSync(), isTrue, reason: register.path);
    expect(rows(), isNotEmpty);
  });

  test('every row names the code it rests on, or says it cannot', () {
    // A row that names nothing is a claim with no address. A row that says its
    // locator is uncertain is not the same thing: it tells the reader to check
    // rather than to trust, and that is the honest state while nobody has tied
    // the clause to a function.
    for (final (clause, _, detail) in rows()) {
      final names = RegExp(r'`([^`]+)`').allMatches(detail);
      final saysUnsure = detail.contains('الموضع مش متأكد');
      expect(
        names.isNotEmpty || saysUnsure,
        isTrue,
        reason: '$clause: names no file or function, and does not say why',
      );
    }
  });

  test('every file a row names exists, and every line is inside it', () {
    final files = sources();
    for (final (clause, _, detail) in rows()) {
      if (detail.contains('الموضع مش متأكد')) continue;
      for (final m in RegExp(
        r'`([A-Za-z0-9_]+\.dart)(?::(\d+))?`',
      ).allMatches(detail)) {
        final name = m.group(1)!;
        final line = m.group(2);
        expect(
          files.containsKey(name),
          isTrue,
          reason: '$clause names $name, which is not in lib/',
        );
        if (line != null) {
          final n = int.parse(line);
          expect(
            n <= files[name]!.length,
            isTrue,
            reason:
                '$clause names $name:$n, past the end of the file '
                '(${files[name]!.length} lines)',
          );
          expect(
            files[name]![n - 1].trim(),
            isNotEmpty,
            reason: '$clause names $name:$n, which is a blank line',
          );
        }
      }
    }
  });

  test('every symbol a row names is still in the code', () {
    final files = sources();
    for (final (clause, _, detail) in rows()) {
      if (detail.contains('الموضع مش متأكد')) continue;
      for (final m in RegExp(
        r'`([a-z][A-Za-z0-9]*[A-Z][A-Za-z0-9]*)`',
      ).allMatches(detail)) {
        final symbol = m.group(1)!;
        final found = files.values.any(
          (lines) => lines.any((l) => l.contains(symbol)),
        );
        expect(
          found,
          isTrue,
          reason: '$clause names $symbol, which appears in no file under lib/',
        );
      }
    }
  });
}
