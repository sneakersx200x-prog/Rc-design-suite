// The Arabic screens print Arabic, read from the render.
//
// The l10n key test only sees literals handed to tr(). A screen prints plenty
// that never passes through a tr() call: a note its engine built, a status word
// a sheet composed, a sentence assembled from two translated halves. Those
// printed English under Arabic headings and the key test was green while they
// did, which is the defect he reported on the site layout.
//
// This test pumps each screen in Arabic and reads every string on it. The rule
// is the one the site-layout test states: outside an isolated run (U+2066..
// U+2069, the app's convention for a number, a unit, a clause or a path) there
// is no Latin word. An engineering symbol is not a word and is whitelisted.
//
// The list grows a screen at a time as each module is translated; a screen is
// added here once it passes, so this file is a record of what is done and not a
// wish list.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/beams_screen.dart';
import 'package:astruct/column_screen.dart';

import 'app_frame.dart';
import 'full_project_fixture.dart';

/// The engineering symbols the app prints inside Arabic prose: the code's own
/// name for a quantity or a unit. A symbol is not a word.
const _symbols = <String>{
  'fy',
  'fcu',
  'wu',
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
  'ECP',
  // Element marks: a row in a schedule is named HB1 or PC-01, and a mark is an
  // identifier, not a word. The list is the prefixes the schedules use.
  'HB', 'WF', 'ST', 'PC', 'CF', 'CUT', 'AXT', 'TK', 'WASTE',
};

String outsideIsolation(String s) => s
    .replaceAll(RegExp(r'\u2066[^\u2069]*\u2069'), '')
    .replaceAll(RegExp(r'\u2067[^\u2069]*\u2069'), '')
    .replaceAll(RegExp(r'\u2068[^\u2069]*\u2069'), '')
    .replaceAll(RegExp(r'[\u200E\u200F\u2066-\u2069]'), '');

List<String> latinWords(String s) => RegExp(r'[A-Za-z]{2,}')
    .allMatches(
      outsideIsolation(s)
          // An identifier written with an underscore (f_y, K_lim) is one symbol.
          .replaceAll(RegExp(r'[A-Za-z][A-Za-z0-9]*(?:_[A-Za-z0-9]+)+'), ' ')
          // An element mark carries a number: HB1, PC-01, CUT1-1, WASTE-S.
          .replaceAll(RegExp(r'\b[A-Z]{1,6}[0-9][A-Za-z0-9-]*'), ' ')
          .replaceAll(RegExp(r'\b[A-Z]{2,6}(?:-[A-Z0-9]+)+'), ' '),
    )
    .map((m) => m.group(0)!)
    .where((w) => !_symbols.contains(w))
    .toList();

List<String> rendered(WidgetTester tester) {
  final out = <String>[];
  for (final t in tester.widgetList<Text>(find.byType(Text))) {
    final s = t.data ?? t.textSpan?.toPlainText();
    if (s != null && s.trim().isNotEmpty) out.add(s);
  }
  return out;
}

Future<void> _loadFonts() async {
  for (final e in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
  }.entries) {
    final f = File(e.value);
    if (!f.existsSync()) continue;
    final l = FontLoader(e.key);
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await l.load();
  }
}

void main() {
  setUpAll(_loadFonts);

  setUp(() {
    final p = fullFixtureProject();
    p.setValue('app', 'language', 'ar');
    AppState.instance.project = p;
  });

  final screens = <String, Widget>{
    'columns': const ColumnScreen(),
    'beams': const BeamsScreen(),
  };

  for (final e in screens.entries) {
    testWidgets('the ${e.key} screen prints Arabic', (tester) async {
      tester.view.physicalSize = const Size(1080, 20000);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(appFrame(e.value));
      await tester.pumpAndSettle();

      final problems = <String>[];
      for (final s in rendered(tester)) {
        final words = latinWords(s);
        if (words.isNotEmpty) {
          problems.add('a Latin word survives: ${words.join(", ")} in: $s');
        }
      }
      expect(
        problems,
        isEmpty,
        reason:
            '${problems.length} lines are not Arabic:\n'
            '${problems.join("\n")}',
      );
    });
  }
}
