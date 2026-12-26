// Every tracking value in the app, counted, pinned, and only allowed to fall.
//
// Tracking is a Latin device: it makes a short upper-case label read as a
// label. On Arabic the same tracking pulls the letters of a joined word apart
// - a section label reading «6-6» came out as two separated glyphs - so an
// Arabic screen must draw at zero.
//
// The app still writes 1 non-zero literal trackings non-zero literal trackings non-zero literal trackings non-zero literal trackings in lib/. Each one is
// a place where an Arabic string can be drawn wrong, so the number is pinned
// here, per file, and the test fails if it goes up. Converting a screen means
// deleting its line from this map, not editing a number: the map is the
// worklist, and it can only get shorter.
//
// The safe pattern is not in the map at all: a conditional that reads the
// tree's direction and returns zero in Arabic, as MTypeSheet does
// (`letterSpacing: arabic ? 0 : 2.0`). A screen that adds one adds no line here.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The non-zero literal trackings each file still carries, as of the day the
/// Arabic face landed.
const Map<String, int> pinned = {
  'lib/design/results_board.dart': 1,
};

final _tracking = RegExp(r'letterSpacing:\s*([^,\n]+)');

/// A file's non-zero literal trackings. A conditional (`arabic ? 0 : 2.0`) is
/// not counted: it is already zero where it matters. A zero is not counted: it
/// is the target.
int _count(String source) {
  var n = 0;
  for (final line in source.split('\n')) {
    final m = _tracking.firstMatch(line);
    if (m == null) continue;
    final value = m.group(1)!.trim();
    if (value.contains('?')) continue;
    final number = double.tryParse(value.replaceAll(';', ''));
    if (number == null || number == 0) continue;
    n++;
  }
  return n;
}

void main() {
  test('no file grows its tracking, and the total only falls', () {
    final found = <String, int>{};
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final n = _count(entity.readAsStringSync());
      if (n > 0) found[entity.path] = n;
    }

    final grown = <String>[];
    for (final entry in found.entries) {
      final allowed = pinned[entry.key] ?? 0;
      if (entry.value > allowed) {
        grown.add('${entry.key}: ${entry.value} trackings, the pin allows $allowed');
      }
    }
    final total = found.values.fold(0, (a, b) => a + b);
    final pinnedTotal = pinned.values.fold(0, (a, b) => a + b);

    expect(
      grown,
      isEmpty,
      reason:
          'A non-zero letterSpacing was added to a file that had none or had '
          'fewer. Arabic draws with zero tracking: read the direction instead '
          'of writing a constant.\n  ${grown.join('\n  ')}',
    );
    expect(
      total,
      lessThanOrEqualTo(pinnedTotal),
      reason:
          'The total tracking count went from $pinnedTotal to $total. Convert '
          'a screen by deleting its line from `pinned`, never by raising one.',
    );
  });

  test('the map describes the tree it is pinning', () {
    final stale = <String>[];
    for (final entry in pinned.entries) {
      final file = File(entry.key);
      if (!file.existsSync()) {
        stale.add('${entry.key}: gone, delete its line');
        continue;
      }
      final n = _count(file.readAsStringSync());
      if (n < entry.value) {
        stale.add('${entry.key}: $n left, the pin says ${entry.value}');
      }
    }
    expect(
      stale,
      isEmpty,
      reason:
          'A file has fewer trackings than its pin, so the pin no longer '
          'describes the tree. Lower it to the number that is there.\n  '
          '${stale.join('\n  ')}',
    );
  });
}
