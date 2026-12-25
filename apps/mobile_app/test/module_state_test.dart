import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/design/module_nav.dart';
import 'package:astruct/design/module_state.dart';

// The completion mark on a module is a fact about the work behind it, and the
// fact lives in one file.
//
// This guard reads that file, not a screen: a module added without a row fails
// here, a state that is not one of the three fails here, and a row for a module
// that does not exist fails here. Nothing on a card may set its own state.
void main() {
  final file = File('assets/module_state.json');

  test('every module has exactly one row in the state file', () {
    final body = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final rows = (body['modules'] as Map<String, dynamic>).keys.toSet();
    final ids = kNavCatalogue.map((e) => e.id).toSet();
    expect(rows.difference(ids), isEmpty, reason: 'rows with no module');
    expect(ids.difference(rows), isEmpty, reason: 'modules with no row');
    expect(rows.length, ids.length);
  });

  test('every row is one of the three states, with a reason', () {
    final body = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final modules = body['modules'] as Map<String, dynamic>;
    for (final e in modules.entries) {
      final row = e.value as Map<String, dynamic>;
      expect(
        ['built', 'inProgress', 'notStarted'],
        contains(row['state']),
        reason: '${e.key} carries "${row['state']}"',
      );
      // A row that is not finished has to say why: that sentence is what the
      // next person acts on. A built row carries its evidence instead - the
      // tests that prove it.
      if (row['state'] != 'built') {
        expect(
          (row['reason'] as String? ?? '').trim(),
          isNotEmpty,
          reason: '${e.key} is ${row['state']} and says nothing about why',
        );
      }
    }
  });

  test('a module with no row reads inProgress, never built', () {
    expect(moduleStateOf('no-such-module'), ModuleState.inProgress);
  });
}
