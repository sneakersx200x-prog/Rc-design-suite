import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// A number that does not say where it came from asks to be trusted instead of
// checked. lib/source_ref.dart has the six kinds and a renderer; nothing called
// it, and the screens printed 114 rows with a cell letter and no source.
//
// This is the ratchet. The walls screen is wired: every row it prints has an
// entry in its own `_sources` map, and a row added without one fails here. The
// other screens are listed with the number of rows they still print without a
// source, and those numbers may only go down — a screen that gains rows without
// wiring them fails too.

/// Rows a screen prints and deliberately marks NO SOURCE, with the reason.
/// Only ever smaller: a row leaves this list by being sourced, never by being
/// quietly dropped.
const Map<String, Set<String>> _declaredUnsourced = {
  'slabs_screen.dart': {
    // The engine computes both and no page has been read for either: Mu,lim
    // comes from kKlimFor(fy) (Table 4-1 / 4-2 through Loads!C15-C17) and the
    // shear from q <= q_cu. An earlier hand-written table gave them 6-1-2-4 and
    // 6-2-4; neither number exists in the code, the register or a page.
    'Mu,lim',
    'Shear',
  },
};

/// Rows still printed without a source, per screen. Only ever smaller.
const Map<String, int> _unsourced = {
  'punching_screen.dart': 25,
  'panel_screen.dart': 9,
  'geotech_screen.dart': 8,
  'stairs_screen.dart': 7,
};

/// The cell letters a screen passes as the fourth argument of `_kv(...)`.
Set<String> _cellsIn(String source) {
  final cells = <String>{};
  final call = RegExp(r'_kv\(\s*$|_kv\(');
  for (final m in call.allMatches(source)) {
    final start = m.start;
    if (source
        .substring(start - 7 < 0 ? 0 : start - 7, start)
        .endsWith('Widget ')) {
      continue; // the definition, not a call
    }
    // Walk the call's arguments, taking the last string literal before the
    // closing paren at depth 0.
    var i = m.end;
    var depth = 1;
    final lits = <String>[];
    while (i < source.length && depth > 0) {
      final c = source[i];
      if (c == '(') depth++;
      if (c == ')') depth--;
      if (c == "'") {
        final close = source.indexOf("'", i + 1);
        if (close < 0) break;
        lits.add(source.substring(i + 1, close));
        i = close;
      }
      i++;
    }
    // The cell letter is the last literal that looks like one: a call may carry
    // other literals in its value expression (a dash for an empty input, a
    // label), and taking the last literal outright read one of those as a cell.
    final cell = lits.lastWhere(
      (l) => RegExp(r'^[A-Z]{1,2}(\d+)?(/[A-Z]{1,2}(\d+)?)?$').hasMatch(l),
      orElse: () => '',
    );
    if (cell.isNotEmpty) cells.add(cell);
  }
  return cells;
}

/// The first literal of every `_kv(` call: the row's own label.
Set<String> _labelsIn(String source) {
  final out = <String>{};
  for (final m in RegExp(r'_kv\(').allMatches(source)) {
    if (source
        .substring(m.start - 7 < 0 ? 0 : m.start - 7, m.start)
        .endsWith('Widget ')) {
      continue;
    }
    var i = m.end;
    while (i < source.length &&
        (source[i] == ' ' || source[i] == '\n' || source[i] == '\r')) {
      i++;
    }
    if (i < source.length && source[i] == "'") {
      final close = source.indexOf("'", i + 1);
      if (close > 0) out.add(source.substring(i + 1, close));
    }
  }
  return out;
}

/// The keys of a screen's own `_sources` map.
Set<String> _mapKeysIn(String source) {
  final keys = <String>{};
  final i = source.indexOf('static const Map<String, SourceRef> _sources');
  if (i < 0) return keys;
  final end = source.indexOf('};', i);
  final body = source.substring(i, end);
  for (final m in RegExp(r"'([^']+)':\s*SourceRef\.").allMatches(body)) {
    keys.add(m.group(1)!);
  }
  return keys;
}

int _rowsIn(String source) => _cellsIn(source).length;

void main() {
  for (final name in ['walls_screen.dart', 'slabs_screen.dart']) {
    test('every row $name prints has a source', () {
      final source = File('lib/$name').readAsStringSync();
      // The walls screen keys its sources by the cell letter it prints; the slab
      // screen has no cell letters, so it keys them by the row's own label.
      final cells = name == 'walls_screen.dart'
          ? _cellsIn(source)
          : _labelsIn(source);
      final keys = _mapKeysIn(source);
      expect(cells, isNotEmpty);
      final declared = _declaredUnsourced[name] ?? const <String>{};
      expect(
        cells.difference(keys).difference(declared),
        isEmpty,
        reason:
            'rows with no entry in _sources: '
            '${cells.difference(keys).difference(declared)}',
      );
      expect(
        declared.difference(cells),
        isEmpty,
        reason:
            'declared NO SOURCE rows that are gone: ${declared.difference(cells)}',
      );
      expect(
        keys.difference(cells),
        isEmpty,
        reason: 'sources for rows that are gone: ${keys.difference(cells)}',
      );
    });
  }

  test('no screen prints more unsourced rows than it did', () {
    final files = Directory('lib')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('_screen.dart'))
        .toList();
    final grown = <String>[];
    final wired = <String>[];
    for (final f in files) {
      final name = f.path.split('/').last;
      final source = f.readAsStringSync();
      if (!source.contains('_kv(')) continue;
      if (source.contains('static const Map<String, SourceRef> _sources')) {
        wired.add(name);
        continue;
      }
      final rows = _rowsIn(source);
      final allowed = _unsourced[name];
      if (allowed == null) {
        grown.add('$name: $rows rows, not on the ratchet list');
      } else if (rows > allowed) {
        grown.add('$name: $rows rows, allowed $allowed');
      }
    }
    expect(grown, isEmpty, reason: 'screens that grew: $grown');
    expect(
      wired,
      containsAll(<String>['walls_screen.dart', 'slabs_screen.dart']),
    );
  });
}
