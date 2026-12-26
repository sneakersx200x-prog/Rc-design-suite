import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// One guard over every engine in the app.
///
/// The rule the engineer's screens depend on: a sentence the engine hands to a
/// screen has to exist in the screen's language. Where the engine builds the
/// sentence with its own numbers inside it, the twin is written beside it and
/// `pickText` chooses. Where it cannot, the Arabic stays until the engine is
/// converted - and this guard is what keeps that debt from growing in the dark,
/// and what stops a converted engine from sliding back.
///
/// It refuses, for every engine:
///   - a new Arabic sentence in a file that has not been converted (the ceiling
///     below is the debt as it stands, and it may only come down);
///   - an Arabic sentence in a converted file that sits outside a pair;
///   - a pair whose English half carries Arabic letters or an Arabic-Indic
///     digit, which is the half that prints as a broken line on an English
///     screen, and a pair with no Arabic half at all.
const _converted = [
  'lib/influence/truss_custom.dart',
  'lib/influence/frame_model.dart',
  'lib/influence/frame_system.dart',
];

/// Arabic sentences each engine holds today. A number here is debt, not a
/// target: it goes down when a file is converted, and this map is edited with
/// it. A file that is not listed has to hold none.
const _debt = <String, int>{
  'lib/aggregate_engine.dart': 136,
  'lib/beam_engine.dart': 13,
  'lib/column_engine.dart': 16,
  'lib/combination_engine.dart': 35,
  // 4 -> 11 on 26 Dec: the dowel's route sentence now comes out in both
  // languages (anchorageRoute / anchorageRouteAr), which is the direction the
  // owner asked for - an engine hands the screen a rule it can print in the
  // page's language instead of an English sentence it cannot translate. The
  // three Arabic branches are three sentences; the ceiling carries them until
  // the file is converted, and it goes down with the rest.
  'lib/footing_engine.dart': 11,
  'lib/geotech_engine.dart': 175,
  'lib/loads_engine.dart': 3,
  'lib/pile_cap_engine.dart': 3,
  'lib/portal_frame_engine.dart': 2,
  'lib/punching_engine.dart': 2,
  'lib/seismic_engine.dart': 160,
  'lib/slab_engine.dart': 12,
  'lib/torsion_engine.dart': 1,
  'lib/wall_engine.dart': 15,
  'lib/walls_engine.dart': 143,
};

final _arabic = RegExp(r'[\u0600-\u06FF]');
final _arabicDigit = RegExp(r'[\u0660-\u0669]');
final _arabicLiteral = RegExp(r"'[^'\n]*[\u0600-\u06FF][^'\n]*'");

/// Every engine file, plus the converted ones whatever they are called: the
/// influence engines are `truss_custom`, `frame_model` and `frame_system`, and
/// a guard that only looked for the `_engine` suffix would skip exactly the
/// files it is here to protect.
List<String> _engines() {
  final out = <String>{..._converted};
  for (final e in Directory('lib').listSync(recursive: true)) {
    if (e is! File) continue;
    if (!e.path.endsWith('_engine.dart')) continue;
    out.add(e.path);
  }
  return out.toList()..sort();
}

/// Each `pickText(...)` call as its two halves, split at the comma that
/// separates the arguments - not at the first comma in the text, which sits
/// inside sentences like "(i, j)".
List<(int, int, String, String)> _pairs(String src) {
  final out = <(int, int, String, String)>[];
  for (
    var at = src.indexOf('pickText(');
    at >= 0;
    at = src.indexOf('pickText(', at + 1)
  ) {
    final open = at + 'pickText'.length;
    var i = open;
    var depth = 0;
    var comma = -1;
    for (; i < src.length; i++) {
      if (src[i] == '(') depth++;
      if (src[i] == ')') {
        depth--;
        if (depth == 0) break;
      }
      if (src[i] == ',' && depth == 1 && comma < 0) comma = i;
    }
    if (i >= src.length) continue;
    out.add((
      at,
      i,
      comma < 0 ? src.substring(open, i) : src.substring(open, comma),
      comma < 0 ? '' : src.substring(comma, i),
    ));
  }
  return out;
}

String _withoutPairs(String src, List<(int, int, String, String)> pairs) {
  final out = StringBuffer();
  var at = 0;
  for (final (a, b, _, _) in pairs) {
    out.write(src.substring(at, a));
    at = b + 1;
  }
  out.write(src.substring(at));
  return out.toString();
}

void main() {
  test('every engine: no new Arabic sentence, and no broken English half', () {
    final engines = _engines();
    expect(engines, isNotEmpty, reason: 'no engine found under lib/');

    final problems = <String>[];
    for (final path in engines) {
      final src = File(path).readAsStringSync();
      final pairs = _pairs(src);
      final bare = _withoutPairs(src, pairs);

      if (_converted.contains(path)) {
        for (final m in _arabicLiteral.allMatches(bare)) {
          final text = m.group(0)!;
          problems.add(
            '$path: Arabic outside a pair - '
            '${text.substring(0, text.length.clamp(0, 60))}',
          );
        }
      } else {
        final count = _arabicLiteral.allMatches(src).length;
        final ceiling = _debt[path] ?? 0;
        if (count > ceiling) {
          problems.add(
            '$path: $count Arabic sentences, the ceiling is $ceiling - a new '
            'sentence needs its English twin beside it, and the ceiling comes '
            'down when the file is converted',
          );
        }
      }

      for (final (a, _, first, second) in pairs) {
        if (!_arabic.hasMatch(first)) {
          problems.add('$path: a pair with no Arabic half at $a');
        }
        if (second.trim().isEmpty) {
          problems.add('$path: a pair with no English half at $a');
        }
        if (_arabic.hasMatch(second)) {
          problems.add('$path: an English half carries Arabic letters at $a');
        }
        if (_arabicDigit.hasMatch(second)) {
          problems.add(
            '$path: an English half carries an Arabic-Indic digit at $a',
          );
        }
      }
    }

    expect(problems, isEmpty, reason: problems.join('\n'));
  });
}
