import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The capability register, walked: every public screen class in lib/ has a row
// in tool/capabilities.tsv, and every row points at a file that is still there.
//
// tool/capability_gate.py makes this check too, and it is the gate that found
// the project-data sheet uncovered. This is the same check inside the test
// suite, so it fails on the run that adds the screen and not only on the gate
// step that follows the suite: a screen written and never registered looks
// exactly like a screen in use, and nobody notices until someone reads the
// register by hand.
//
// A row covers a screen when it names the screen's file in `where`, or the
// class in a proof (`walk:BeamsScreen`). That is how the register already
// works - the module rows point at the screen their module opens - so the test
// does not ask for a second kind of row.

const String _register = 'tool/capabilities.tsv';

/// Every `class XScreen extends StatefulWidget|StatelessWidget` under lib/.
///
/// A private `_FooScreen` is not a screen anyone opens: it is a piece of one,
/// and it is deliberately not in the register.
Map<String, String> _screenClasses() {
  final found = <String, String>{};
  final pattern = RegExp(
    r'^class (\w+Screen) extends (?:StatefulWidget|StatelessWidget)',
    multiLine: true,
  );
  for (final entity in Directory('lib').listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    final rel = entity.path.replaceAll(r'\', '/');
    for (final m in pattern.allMatches(entity.readAsStringSync())) {
      found[m.group(1)!] = rel;
    }
  }
  return found;
}

List<List<String>> _rows() {
  final file = File(_register);
  expect(file.existsSync(), isTrue, reason: '$_register is the register');
  final rows = <List<String>>[];
  for (final line in file.readAsLinesSync()) {
    if (line.trim().isEmpty || line.startsWith('#')) continue;
    final cells = line.split('\t');
    if (cells.length < 6) continue;
    rows.add(cells);
  }
  return rows;
}

void main() {
  test('the register still has its rows', () {
    final rows = _rows();
    expect(
      rows.length,
      greaterThan(70),
      reason: 'a register that lost its rows proves nothing',
    );
  });

  test('every public screen class has a row in the register', () {
    final rows = _rows();
    final wheres = rows.map((r) => r[3].trim()).toSet();
    final proofs = rows.map((r) => r[4]).join(' ');
    final uncovered = <String>[];
    _screenClasses().forEach((name, rel) {
      if (wheres.contains(rel)) return;
      if (proofs.contains(name)) return;
      uncovered.add('$name ($rel)');
    });
    expect(
      uncovered,
      isEmpty,
      reason:
          'these screens are in lib/ and in no row of $_register: '
          '${uncovered.join(', ')}',
    );
  });

  test('every file a row points at is still there', () {
    final missing = <String>[];
    for (final row in _rows()) {
      final where = row[3].trim();
      if (where.isEmpty || where == '-') continue;
      if (!File(where).existsSync()) missing.add('${row[0]}: $where');
    }
    expect(
      missing,
      isEmpty,
      reason: 'a row that points at nothing: ${missing.join(', ')}',
    );
  });
}
