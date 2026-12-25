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
//
// The second way a string reaches the screen without passing tr(): a
// `static const` printed straight into a Text. Neither the key test nor the
// engine-string test can see it, and the fix is the print site - the const
// becomes a key there - not another dictionary entry.
//
// Why the key test cannot replace this one, in one line: l10n_keys_test scans
// the literals written at tr() call sites, and a label an engine builds -
// 'NOT BUILT YET', a reason template, an element kind - reaches tr() as a
// variable, so the key test is green while the screen prints English. It will
// be green again the next time an engine builds a label. Only a render sees
// what a reader sees, which is why this file reads the render.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/bar_schedules_screen.dart';
import 'package:astruct/beams_screen.dart';
import 'package:astruct/footing_screen.dart';
import 'package:astruct/geotech_screen.dart';
import 'package:astruct/pile_cap_screen.dart';
import 'package:astruct/stairs_screen.dart';
import 'package:astruct/design/sheet_scaffold.dart';
import 'package:astruct/l10n.dart';
import 'package:astruct/walls_screen.dart';
import 'package:astruct/column_screen.dart';

import 'app_frame.dart';
import 'full_project_fixture.dart';

/// The engineering symbols the app prints inside Arabic prose: the code's own
/// name for a quantity or a unit. A symbol is not a word.
const _symbols = <String>{
  'fy', 'fcu', 'wu', 'kN', 'MPa', 'kPa', 'kg', 'mm', 'cm', 'L', 't', 'd', 'b',
  'h', 'c', 's', 'r', 'e', 'p', 'Q', 'N', 'M', 'V', 'T', 'R', 'E', 'I', 'K',
  'A', 'S', 'Mx', 'My', 'Md', 'Nd', 'Pu', 'Pd', 'Mu', 'Vu', 'Tu', 'Mc', 'As',
  'Ag', 'Ac', 'Ic', 'Es', 'Ec', 'Ld', 'ld', 'Lt', 'lt', 'bp', 'bj', 'c2', 'sc',
  'cap', 'min', 'max', 'lim', 'deg', 'ECP', 'sqrt', 'abs',
  // Element marks: a row in a schedule is named HB1 or PC-01, and a mark is an
  // identifier, not a word. The list is the prefixes the schedules use.
  'HB', 'WF', 'ST', 'PC', 'CF', 'CUT', 'AXT', 'TK', 'WASTE',
  // The stair's own quantities and the trigonometry inside its guide: Lc is the
  // clear span, fcd the design stress, and cos/theta a formula, not prose.
  'Lc', 'fcd', 'cos', 'theta', 'wL', 'ts', 'dropMm', 'mm2', 'bars',
  // 'Eq 4-66' is how the code names its own equation: a label, not a word.
  'Eq',
  // 'BC' is the building code's own abbreviation, and ECP is the other code's.
  'BC',
  // As,dist is a subscripted symbol, not the word 'dist'.
  'dist',
  // DXF is a file format's own name, like PDF.
  'DXF',
  // 'phi' is how the sheets write the bar diameter symbol in a sentence.
  'phi',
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

  /// The lines still English on a screen that is otherwise Arabic, by the
  /// screen's name and a fragment of the line. They are recorded rather than
  /// ignored so the debt is visible and cannot grow: a new English line fails
  /// the test, and a fragment removed from this list has to be translated.
  ///
  /// The bar schedule's element names and gap words are set in the engine and
  /// printed from there; they need the dictionary entry at the print site, which
  /// is the next pass.
  const knownEnglish = <String, List<String>>{
    // His workbook's own tab names, quoted inside two notes. They are
    // identifiers, not words, so the fix is to isolate each name as one
    // unbreakable run - and that edit is not a text replace: the value of an
    // entry can be several adjacent literals, so the editor has to own the whole
    // value range and write it back as one literal without touching the key.
    // Nobody has built that editor; two attempts broke the entry, and the second
    // printed the note in English. They stay here until a render test fails on
    // them for a better reason than the list not being empty.
    'bar schedules': [
      'البلاطات Slabs',
      'Engineering Formula Library',
    ],
  };

  /// Lines still English behind the tabs, per screen, as a count that may only
  /// go down.
  ///
  /// These were invisible until the test walked the tab bar: it read the tab a
  /// screen opens on, so the stairs sheet kept an English design tab behind a
  /// green test. A count is the honest record here rather than a fragment per
  /// line, because there are a hundred of them and the failure below names the
  /// tab and the line the moment one is added. A screen that is not in this map
  /// is held at zero.
  ///
  /// The remaining ones are sentences the stair and column engines build - "565
  /// mm2/m provided, 252 mm2/m" - so each needs a key with slots and a change at
  /// its print site, not another dictionary entry.
  ///
  /// A count below its budget passes: the budget is a ceiling and translating a
  /// line only lowers the count. Only a rise fails.
  const knownCounts = <String, int>{
    'columns': 24,
    'footings': 10,
    'pile cap': 3,
    'stairs': 96,
  };

  final screens = <String, Widget>{
    'columns': const ColumnScreen(),
    'beams': const BeamsScreen(),
    'bar schedules': const BarSchedulesScreen(),
    'footings': const FootingScreen(),
    'walls': const WallsScreen(),
    'pile cap': const PileCapScreen(),
    'geotech': const GeotechScreen(),
    'stairs': const StairsScreen(),
  };

  /// The mirror of the test below, and the reason it exists: a screen whose
  /// Arabic was typed into the engine instead of the dictionary prints Arabic
  /// when the app is set to English. The Arabic test cannot see that - it is
  /// green precisely because the screen is Arabic - so this one reads the same
  /// screens in English and fails on an Arabic run.
  ///
  /// The number is a ceiling like the one below: it may fall without an edit
  /// and only a rise fails.
  /// Measured, with the reason beside every number.
  ///
  /// A bare number gets raised by whoever hits it next; a number with a reason
  /// is a decision somebody made and the next person can argue with. That is the
  /// same rule as the dead-clause test, which lets a quoted clause number stand
  /// only when the line names the page it came from: the exception has to prove
  /// what it is, not just be listed.
  ///
  /// The count is a ceiling: it may fall without an edit, and only a rise fails.
  const knownArabicOnEnglish = <String, ({int count, String reason})>{
    'stairs': (
      count: 69,
      reason:
          'The guide data is Arabic and is known to be Arabic. An English-mode '
          'reader gets an Arabic guide, and the guide screen says so in one line '
          'at the top of it: a second English copy of forty paragraphs would go '
          'stale on its own and then contradict the screens. If this number has '
          'to rise, that is a decision, not a translation.',
    ),
  };

  for (final e in screens.entries) {
    testWidgets('the ${e.key} screen prints English', (tester) async {
      final project = fullFixtureProject();
      project.setValue('app', 'language', 'en');
      AppState.instance.project = project;

      tester.view.physicalSize = const Size(1080, 20000);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(appFrame(e.value));
      await tester.pumpAndSettle();

      final problems = <String>{};
      // A run of two or more Arabic letters is prose. A single letter is not:
      // a clause's own item marker is written هـ, and an English sentence that
      // cites "item هـ" is carrying a reference, not a sentence in another
      // language. The tatweel and the diacritics are not letters, so a marker
      // does not become a word by being written with them.
      final arabicProse = RegExp(r'[\u0621-\u063A\u0641-\u064A]{2,}');
      // A name inside guillemets is quoted, not spoken: his workbook's tab
      // names are «البلاطات Slabs» and «القطاعات Sections», and an English
      // sentence that names a tab is carrying a quotation, the same way the
      // slab guide quotes a clause the edition printed oddly. Quoted text is
      // removed before the check; everything else that is Arabic prose fails.
      final quoted = RegExp(r'[«\u201c"][^»\u201d"]*[»\u201d"]');
      void read(String where) {
        for (final text in rendered(tester)) {
          final bare = outsideIsolation(text)
              .replaceAll(quoted, ' ')
              .replaceAll('\u0640', '');
          if (!arabicProse.hasMatch(bare)) continue;
          problems.add('$where: Arabic survives: $text');
        }
      }

      final bars = find.byType(SheetTabs);
      final barCount = bars.evaluate().length;
      if (barCount == 0) {
        read('the screen');
      } else {
        for (var bar = 0; bar < barCount; bar++) {
          final barFinder = bars.at(bar);
          final tabs = tester.widget<SheetTabs>(barFinder).tabs;
          for (var i = 0; i < tabs.length; i++) {
            final chip = find
                .descendant(of: barFinder, matching: find.byType(InkWell))
                .at(i);
            await tester.ensureVisible(chip);
            await tester.tap(chip);
            await tester.pumpAndSettle();
            read('the ${tabs[i]} tab');
          }
        }
      }

      final known = knownArabicOnEnglish[e.key];
      final budget = known?.count ?? 0;
      if (problems.length > budget) {
        expect(
          problems,
          isEmpty,
          reason: '${problems.length} Arabic lines on an English screen, and '
              'the ceiling is $budget.\n'
              '${known == null ? 'Nothing is recorded for this screen: it is '
                  'held at zero.' : 'The recorded reason for the ceiling:\n'
                  '${known.reason}'}\n'
              '${problems.join("\n")}',
        );
      }
    });
  }

  for (final e in screens.entries) {
    testWidgets('the ${e.key} screen prints Arabic', (tester) async {
      tester.view.physicalSize = const Size(1080, 20000);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(appFrame(e.value));
      await tester.pumpAndSettle();

      final known = knownEnglish[e.key] ?? const <String>[];
      // A set, not a list: one sentence printed twenty times is one thing to
      // translate, and a list that counted it twenty times made the budget move
      // two lines for eight translations and read as if the work had not
      // landed. The count is distinct lines, per tab.
      final problems = <String>{};
      final seenKnown = <String>{};

      void read(String where) {
        for (final s in rendered(tester)) {
          final words = latinWords(s);
          if (words.isEmpty) continue;
          final hit = known.where(s.contains).toList();
          if (hit.isNotEmpty) {
            seenKnown.addAll(hit);
            continue;
          }
          problems.add('$where: a Latin word survives: '
              '${words.join(", ")} in: $s');
        }
      }

      // Every tab, not only the one the screen opens on.
      //
      // A tab that is never drawn cannot fail a test that reads the render, and
      // that is exactly how the stairs sheet kept an English design tab behind
      // a green test: the geometry tab was Arabic, the test read the geometry
      // tab, and the other four were never pumped. So the test walks the tab
      // bar itself - SheetTabs carries its own labels - and reads every tab.
      final bars = find.byType(SheetTabs);
      final barCount = bars.evaluate().length;
      if (barCount == 0) {
        read('the screen');
      } else {
        for (var bar = 0; bar < barCount; bar++) {
          final barFinder = bars.at(bar);
          final tabs = tester.widget<SheetTabs>(barFinder).tabs;
          for (var i = 0; i < tabs.length; i++) {
            final chip = find
                .descendant(of: barFinder, matching: find.byType(InkWell))
                .at(i);
            await tester.ensureVisible(chip);
            await tester.tap(chip);
            await tester.pumpAndSettle();
            read('the ${tr(tabs[i])} tab');
          }
        }
      }

      // A recorded line that no longer prints is a line that was translated:
      // the list has to shrink with it.
      for (final k in known) {
        if (!seenKnown.contains(k)) {
          problems.add('the recorded English line no longer prints, so it is '
              'translated and its entry is stale: $k');
        }
      }
      final budget = knownCounts[e.key] ?? 0;
      if (problems.length > budget) {
        expect(
          problems,
          isEmpty,
          reason: '${problems.length} lines are not Arabic, and the budget for '
              'this screen is $budget:\n${problems.join("\n")}',
        );
      }
      // A lower count is accepted without an edit. The budget is a ceiling, not
      // a target: if translating a line took the screen under it, that is the
      // work going right, and a test that demands the baseline be rewritten
      // every time is a test that gets rewritten carelessly. Only a rise fails,
      // and the line above names it.
    });
  }
}
