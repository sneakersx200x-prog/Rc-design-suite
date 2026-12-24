import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/update/release_manifest.dart';

// The update check has two halves: the app's own check, and the alarm that runs
// while the app is closed. They are written in two languages and they must make
// the same decision, or one of them tells him he is current while he is a build
// behind.
//
// So the rules live in one table, in a file both halves read:
// `android/app/src/test/resources/update_build_cases.txt`. This test runs the
// app's half against it; the JVM test beside the alarm runs the alarm's half
// against the same file. A rule added to the table is a rule both sides have to
// answer, and a side that drifts fails here.

/// One row of the table: a published release, the build on the phone, and what
/// the check must answer.
class _Case {
  const _Case(
    this.name,
    this.latestVersion,
    this.latestBuild,
    this.installedVersion,
    this.installedBuild,
    this.newer,
  );

  final String name;
  final String latestVersion;
  final int? latestBuild;
  final String installedVersion;
  final int? installedBuild;
  final bool newer;
}

const String _tablePath =
    'android/app/src/test/resources/update_build_cases.txt';

/// The rows of the table. `#` starts a comment, and a dash is a number that is
/// not there.
List<_Case> _readCases() {
  final file = File(_tablePath);
  if (!file.existsSync()) {
    throw StateError('the shared table is missing: $_tablePath');
  }
  final cases = <_Case>[];
  var heading = '';
  for (final raw in file.readAsLinesSync()) {
    final line = raw.trim();
    if (line.isEmpty) continue;
    if (line.startsWith('#')) {
      // The comment above a row is the row's name, so a failure reads as the
      // rule it broke instead of a column of numbers.
      heading = line.substring(1).trim();
      continue;
    }
    final cells = line.split('\t').map((c) => c.trim()).toList();
    if (cells.length != 5) {
      throw StateError('a row of the table has ${cells.length} cells: $line');
    }
    int? number(String cell) => cell == '-' ? null : int.parse(cell);
    cases.add(
      _Case(
        heading.isEmpty ? line : heading,
        cells[0],
        number(cells[1]),
        cells[2],
        number(cells[3]),
        cells[4] == 'true',
      ),
    );
  }
  return cases;
}

void main() {
  final cases = _readCases();

  test('the table holds the six rules both halves of the check answer', () {
    expect(cases.length, greaterThanOrEqualTo(6));
    // The case it was written for: tonight's, two builds under one version.
    expect(
      cases.any((c) => c.latestBuild != null && c.installedBuild != null),
      isTrue,
    );
  });

  for (final c in cases) {
    test(c.name, () {
      expect(
        isNewerRelease(
          c.latestVersion,
          c.installedVersion,
          latestBuild: c.latestBuild,
          installedBuild: c.installedBuild,
        ),
        c.newer,
        reason:
            'release ${c.latestVersion}+${c.latestBuild} against '
            '${c.installedVersion}+${c.installedBuild}',
      );
    });
  }
}
