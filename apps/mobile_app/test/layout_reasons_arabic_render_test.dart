// The reason and warning blocks on the Arabic site-layout page, read from the
// render rather than from the dictionary.
//
// LayoutReason.text and LayoutWarning.text formatted their own English template
// and nothing passed them through tr(), so the Arabic page printed English
// sentences in both blocks. A missing dictionary key falls back to English
// silently, which is how that survived: a key-existence test proves nothing.
// This one pumps the page in Arabic and reads what it prints.
//
// The rule it applies to the sentences: outside an isolated symbol run
// (U+2066..U+2069, the app's own convention for a number, a unit or a clause
// reference inside an Arabic line) there is no Latin word - no run of two or
// more Latin letters. A single Latin letter is allowed because a column is
// named C7, and the identifier is not a word.
//
// The citation line under each reason (LayoutReason.source: 'cl. 4-3-1-3-2,
// p. 4-66') is deliberately not translated - it cites the printed page - so it
// is subtracted from the region by the exact strings the engine produced.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/l10n.dart';
import 'package:astruct/layout_engine.dart';
import 'package:astruct/layout_screen.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
  }.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

/// What is left of a line when every isolated run is taken out of it.
String outsideIsolation(String s) => s
    .replaceAll(RegExp(r'\u2066[^\u2069]*\u2069'), '')
    .replaceAll(RegExp(r'\u2067[^\u2069]*\u2069'), '')
    .replaceAll(RegExp(r'\u2068[^\u2069]*\u2069'), '')
    .replaceAll(RegExp(r'[\u200E\u200F\u2066-\u2069]'), '');

/// The engineering symbols the app prints inside Arabic prose. A symbol is the
/// code's own name for a quantity or a unit - fy, fcu, kN/m², K_lim, L/t - and
/// it is not a word: translating it would be wrong and leaving it is correct.
/// Everything else in Latin letters is a word, and a word on the Arabic page
/// has to be Arabic, or isolated as a reference.
const _symbols = <String>{
  'fy',
  'fcu',
  'fcu2',
  'wu',
  'W',
  'kN',
  'MPa',
  'kPa',
  'kg',
  'mm',
  'cm',
  'L',
  't',
  'd',
  'b',
  'h',
  'c',
  's',
  'r',
  'e',
  'p',
  'Q',
  'N',
  'M',
  'V',
  'T',
  'R',
  'E',
  'I',
  'K',
  'A',
  'S',
  'Mx',
  'My',
  'Md',
  'Nd',
  'Pu',
  'Pd',
  'Mu',
  'Vu',
  'Tu',
  'Mc',
  'As',
  'Ag',
  'Ac',
  'Ic',
  'Es',
  'Ec',
  'Ld',
  'ld',
  'Lt',
  'lt',
  'bp',
  'bj',
  'c2',
  'sc',
  'cap',
  'min',
  'max',
  'lim',
  'deg',
};

List<String> latinWords(String s) => RegExp(r'[A-Za-z]{2,}')
    .allMatches(
      // An identifier written with an underscore (f_y, K_lim, W_av) is one
      // symbol, not a word with a tail.
      outsideIsolation(s)
          .replaceAll(RegExp(r'[A-Za-z][A-Za-z0-9]*(?:_[A-Za-z0-9]+)+'), ' '),
    )
    .map((m) => m.group(0)!)
    .where((w) => !_symbols.contains(w))
    .toList();

final _arabicLetter = RegExp(r'[\u0600-\u06FF]');

/// Every string the page has built, in tree order.
List<String> rendered(WidgetTester tester) {
  final out = <String>[];
  for (final t in tester.widgetList<Text>(find.byType(Text))) {
    final d = t.data;
    if (d != null && d.trim().isNotEmpty) out.add(d);
    final span = t.textSpan;
    if (span != null) {
      final s = span.toPlainText();
      if (s.trim().isNotEmpty) out.add(s);
    }
  }
  for (final r in tester.widgetList<RichText>(find.byType(RichText))) {
    final s = r.text.toPlainText();
    if (s.trim().isNotEmpty) out.add(s);
  }
  return out;
}

String fill(String template, List<String> args) {
  var s = template;
  for (var i = 0; i < args.length; i++) {
    s = s.replaceAll('{$i}', args[i]);
  }
  return s;
}

/// The lines between two section labels, the labels themselves excluded.
List<String> between(
  List<String> all,
  String start,
  List<String> ends, {
  required String what,
}) {
  final i = all.indexOf(start);
  if (i < 0) fail('the $what section label "$start" is not on the page');
  var j = all.length;
  for (final e in ends) {
    final k = all.indexOf(e, i + 1);
    if (k >= 0 && k < j) j = k;
  }
  return all.sublist(i + 1, j);
}

/// A single-quoted Dart literal starting at [i], and where it ends.
(String, int)? _literalAt(String src, int i) {
  if (i >= src.length || (src[i] != "'" && src[i] != '"')) return null;
  final quote = src[i];
  i++;
  final b = StringBuffer();
  while (i < src.length) {
    final c = src[i];
    if (c == '\\') {
      final n = src[i + 1];
      if (n == "'") {
        b.write("'");
        i += 2;
      } else if (n == '\\') {
        b.write('\\');
        i += 2;
      } else if (n == 'n') {
        b.write('\n');
        i += 2;
      } else if (n == 'u') {
        b.writeCharCode(int.parse(src.substring(i + 2, i + 6), radix: 16));
        i += 6;
      } else {
        b.write(n);
        i += 2;
      }
    } else if (c == quote) {
      return (b.toString(), i + 1);
    } else {
      b.write(c);
      i++;
    }
  }
  return null;
}

/// Every template handed to LayoutReason or LayoutWarning in the engine's own
/// source, read the way the compiler reads it: adjacent literals joined into
/// one string, a ternary's two branches kept apart.
List<String> engineTemplates(String src) {
  final out = <String>[];
  for (final m in RegExp(r'Layout(?:Reason|Warning)\(').allMatches(src)) {
    var i = m.end;
    var buf = StringBuffer();
    var any = false;
    while (i < src.length) {
      final c = src[i];
      if (c == "'") {
        final lit = _literalAt(src, i);
        if (lit == null) break;
        buf.write(lit.$1);
        any = true;
        i = lit.$2;
      } else if (c == '?') {
        i++;
      } else if (c == ':') {
        if (any) {
          out.add(buf.toString());
          buf = StringBuffer();
          any = false;
        }
        i++;
      } else if (c == ',') {
        break;
      } else if (c == ')') {
        if (any) break;
        i++;
      } else if (src.startsWith('//', i)) {
        i = src.indexOf('\n', i);
      } else {
        i++;
      }
    }
    if (any) out.add(buf.toString());
  }
  return out;
}

/// The sentences the l10n_keys run found missing on ecab410, by the line that
/// asks for them. `column_brace_checklist:58` was not missing: its third part is
/// written in double quotes and the old reader stopped at the first part, so it
/// looked for a sentence nobody had written. The reader is fixed with this.
const _missingOnBase = <List<Object>>[
  ['lib/column_screen.dart', 233],
  ['lib/bar_schedules_screen.dart', 639],
  ['lib/plan_draw_section.dart', 231],
  ['lib/plan_draw_section.dart', 290],
  ['lib/plan_draw_section.dart', 310],
  ['lib/plan_draw_section.dart', 560],
  ['lib/pile_cap_engine.dart', 966],
  ['lib/pile_cap_engine.dart', 979],
  ['lib/pile_cap_engine.dart', 995],
  ['lib/pile_cap_engine.dart', 1017],
  ['lib/panel_screen.dart', 95],
  ['lib/panel_screen.dart', 100],
  ['lib/footing_screen.dart', 200],
  ['lib/footing_screen.dart', 205],
];

/// The literal a tr()/trf() call starting at or after [line] is given.
String? literalAtLine(String src, int line) {
  var offset = 0;
  final lines = src.split('\n');
  for (var i = 0; i < line - 1 && i < lines.length; i++) {
    offset += lines[i].length + 1;
  }
  final m = RegExp(r'\btrf?\(').firstMatch(src.substring(offset));
  if (m == null) return null;
  var i = offset + m.end;
  final b = StringBuffer();
  var any = false;
  while (i < src.length) {
    final c = src[i];
    if (c == "'" || c == '"') {
      final lit = _literalAt(src, i);
      if (lit == null) break;
      b.write(lit.$1);
      any = true;
      i = lit.$2;
    } else if (c == ',') {
      break;
    } else if (c == ')') {
      if (any) break;
      i++;
    } else {
      i++;
    }
  }
  return any ? b.toString() : null;
}

void main() {
  setUpAll(_loadFonts);

  setUp(() {
    AppState.instance.project = Project(
      name: 'Site',
      modules: {
        'app': {'language': 'ar'},
        'layout': {
          'floors': 5,
          'thickness': 140.0,
          'fy': 400.0,
          'live': 5.0,
          'slope': 3.0,
          'slopeDir': 0.0,
          'minBay': 5.0,
          'appliedBoundary': '0,0; 18,0; 18,12; 0,12',
        },
        'slab': {'fcu': 30.0, 'thickness': 140.0, 'fy': 400.0},
        'loads': {'live': 5.0},
      },
    );
  });

  testWidgets('the Arabic page prints its reasons and warnings in Arabic', (
    tester,
  ) async {
    expect(isArabic, isTrue, reason: 'the project was not set to Arabic');
    // The whole page at once: a ListView only builds what it shows, and the
    // reason block is taller than a phone.
    tester.view.physicalSize = const Size(1080, 60000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    // The same suggestion the screen makes, from the same numbers, so the
    // expected sentences come from the engine and not from the screen.
    final expected = suggestColumnLayout(
      SiteInput(
        boundary: const [
          SitePoint(0, 0),
          SitePoint(18, 0),
          SitePoint(18, 12),
          SitePoint(0, 12),
        ],
        floors: 5,
        liveLoadKnm2: 5.0,
        slabThicknessMm: 140,
        fyMpa: 400,
        fcuMpa: 30,
        minBayM: 5.0,
        slopePercent: 3.0,
        slopeDirectionDeg: 0,
      ),
    );
    expect(expected.reasons, isNotEmpty);
    expect(expected.warnings, isNotEmpty);

    await tester.pumpWidget(appFrame(const LayoutScreen()));
    await tester.pumpAndSettle();

    // Every failure is collected, not the first: a run on the unfixed code has
    // to show the whole surface that is still English, not one line of it.
    final problems = <String>[];

    // The plan tab carries the warning block; the WHY tab the reason block.
    final plan = rendered(tester);
    for (final w in expected.warnings) {
      final ar = trf(w.template, w.args);
      final en = fill(w.template, w.args);
      if (!plan.any((s) => s == ar)) {
        problems.add('the Arabic warning is not on the page: $ar');
      }
      if (plan.any((s) => s == en)) {
        problems.add('the English warning is still printed: $en');
      }
    }

    await tester.tap(find.text(tr('WHY')));
    await tester.pumpAndSettle();
    final why = rendered(tester);
    for (final r in expected.reasons) {
      final ar = trf(r.template, r.args);
      final en = fill(r.template, r.args);
      if (!why.any((s) => s == ar)) {
        problems.add('the Arabic reason is not on the page: $ar');
      }
      if (why.any((s) => s == en)) {
        problems.add('the English reason is still printed: $en');
      }
    }

    // The whole page, not the two blocks: a page that is Arabic in the prose and
    // English in the chrome reads as broken, because the eye takes the short
    // Latin labels as the structure. Every line with Arabic in it carries no
    // Latin word outside an isolated run. A label that is only a number and a
    // unit (mm, MPa, kN/m²) is a symbol, not a sentence, and is not a word.
    for (final s in [...plan, ...why]) {
      if (!_arabicLetter.hasMatch(s)) continue;
      final words = latinWords(s);
      if (words.isNotEmpty) {
        problems.add(
          'a Latin word survives on the Arabic page: ${words.join(", ")} '
          'in: $s',
        );
      }
    }

    expect(
      problems,
      isEmpty,
      reason:
          '${problems.length} lines of the Arabic page are not Arabic:\n'
          '${problems.join("\n")}',
    );
  });

  // The chrome: headings, the kind-label on every reason that says where a
  // number came from, and the labels on the plan tab. Each is a word or a
  // phrase, so it is Arabic; a clause number, a page or a file path inside one
  // stays Latin and is isolated. A missing entry returns the English silently,
  // so the entry is what is checked.
  test('the page chrome and the kind-labels are Arabic', () {
    const chrome = <String>[
      'THICKNESS: THREE CONDITIONS',
      'ORIENTATIONS TRIED',
      'governing panel',
      'spans under 6 m',
      'never below 80 mm (cl 6-2-1-2-1 item 3 (p.6-4))',
      'cl 4-3-1-3 · table (4-10), L/t at fy = 420',
      'cl 4-3-1-3-2 · Eq 4-82',
      'cl 6-2-1-3-2 · a/divisor',
      'cl 6-2-1-2-1 item 3 (p.6-4)',
      'on the plan',
      'ADD A COLUMN BY HAND',
      '{0} taken off, {1} added by hand.',
      '{0} columns',
      'computed',
      'your input',
      'engineering origin',
      'engineering origin (geometry)',
      'engineering origin (edge beam within a bay)',
      'engineering origin (merge tolerance)',
      'engineering origin (footing geometry), computed in minColumnSpacingM',
      'engineering origin (fewest supports among the edge directions of the plot)',
      'computed from your slope',
      'computed from the opening you entered',
      'ECP 203-2025 Table 4-1 (one-way from 2:1) and lib/slab_two_way.dart',
      'cl. 4-3-1-3-2, p. 4-66 (Eq 4-82) and cl. 6-2-1-3-2 (p.6-6 and p.6-8, a/35..45)',
      'cl. 4-3-1-3-2, p. 4-66: spans under 6 m',
    ];
    final problems = <String>[];
    for (final k in chrome) {
      final ar = translations[k];
      if (ar == null) {
        problems.add('no Arabic entry for the label: $k');
        continue;
      }
      if (!_arabicLetter.hasMatch(ar)) problems.add('no Arabic in: $k');
      final words = latinWords(ar);
      if (words.isNotEmpty) {
        problems.add('Latin words ${words.join(", ")} in the label: $k');
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  // The render test above covers the templates one plot produces. This one
  // covers the rest of the surface: every template the engine can hand to a
  // reason or a warning, including the ones a single plot never reaches, has an
  // Arabic entry. A key that is missing falls back to English silently, so the
  // entry has to be checked, not assumed.
  test('every reason and warning template the engine can print is Arabic', () {
    final tpls = engineTemplates(
      File('lib/layout_engine.dart').readAsStringSync(),
    );
    // A blind extractor would pass this test by finding nothing.
    expect(
      tpls.length,
      27,
      reason:
          'the extractor found ${tpls.length} templates, not 27: 23 in the '
          'engine before the grid reason was split into four whole sentences, '
          'plus the three the split added',
    );
    final problems = <String>[];
    for (final t in tpls) {
      final ar = translations[t];
      if (ar == null) {
        problems.add(
          'no Arabic entry: ${t.substring(0, t.length.clamp(0, 70))}',
        );
        continue;
      }
      if (!_arabicLetter.hasMatch(ar)) problems.add('no Arabic in: $ar');
      final words = latinWords(ar);
      if (words.isNotEmpty) {
        problems.add('Latin words ${words.join(", ")} in: $ar');
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  // The other half of the same defect: a screen that asks tr() for a sentence
  // whose entry never arrived gets the English back with no error. These are the
  // ones the l10n_keys run found on ecab410.
  test('the long sentences the screens were missing are Arabic', () {
    final problems = <String>[];
    for (final site in _missingOnBase) {
      final path = site[0] as String;
      final line = site[1] as int;
      final lit = literalAtLine(File(path).readAsStringSync(), line);
      if (lit == null) {
        problems.add('no tr() literal found at $path:$line');
        continue;
      }
      final ar = translations[lit];
      if (ar == null) {
        problems.add('no Arabic entry for $path:$line');
        continue;
      }
      if (!_arabicLetter.hasMatch(ar)) problems.add('no Arabic in $path:$line');
      final words = latinWords(ar);
      if (words.isNotEmpty) {
        problems.add('Latin words ${words.join(", ")} in $path:$line');
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });
}
