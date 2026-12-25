import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/loads_engine.dart';
import 'package:astruct/punching_engine.dart';
import 'package:astruct/report/doc_l10n.dart';
import 'package:astruct/report/report_fonts.dart';

import 'leak_known_words.dart';

import 'package:astruct/report/report_shell.dart';
import 'package:astruct/report/set_from_model.dart';
import 'package:astruct/schedule_engine.dart';
import 'package:astruct/wall_engine.dart';
import 'package:astruct/walls_screen.dart';

import 'wall_fixture.dart';

// A sheet is one language from top to bottom. This is the check on that: the
// whole floor is built twice and every string the shell sets is read back.
//
// The Arabic sheet must carry no English sentence, and the English sheet no
// Arabic. Units, clause numbers and symbols are not words and are allowed in
// both: 'kN·m' and '4-2-5-1' are the same on either side of the language.
void main() {
  // One shared footing project: a value left behind is a footing
  // the next test did not enter.
  setUp(() {
    FootingsProject.resetShared();
  });

  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    ReportFonts.preload(
      ByteData.sublistView(
        File('assets/fonts/Manrope-w400.ttf').readAsBytesSync(),
      ),
      ByteData.sublistView(
        File('assets/fonts/NotoSansArabic-Regular.ttf').readAsBytesSync(),
      ),
      ByteData.sublistView(
        File('assets/fonts/Manrope-w700.ttf').readAsBytesSync(),
      ),
    );
  });

  /// The English a reader would have to read on a sheet: a run of two or more
  /// English words, or a word no engineering symbol can be.
  ///
  /// A symbol is not a word: Pu, fcu, kN, Meq and d' are written the same in
  /// both languages, and so are the names of a code and the two tabs of his own
  /// workbook. A single word that is none of those, and a pair of English words
  /// in a row, is prose somebody forgot to translate.
  const symbols = <String>{
    'Ac',
    'Areq',
    'As',
    'Acef',
    'Jcy',
    // C_CD is a symbol of the punching code's own text, not a word.
    'CD',
    'Ld',
    'Lf',
    'Madd',
    'Mcap',
    'Mcb',
    'Md',
    'Meq',
    'Mi',
    'Mu',
    'Mx',
    'My',
    'Pb',
    'Pd',
    'Pu',
    'Qup',
    'ap',
    'ax',
    'beta',
    'bo',
    'cu',
    'd',
    'emin',
    'fcu',
    'fy',
    'gamma',
    'kH',
    'kN',
    'lambda',
    'phi',
    'prov',
    'qcup',
    'qup',
    'rho',
    'sigma',
    'theta',
    'He',
    'min',
    'max',
    'prime',
    'cs',
    'kg',
    'lim',
    'legs',
  };
  const names = <String>{
    'ECP',
    'ACI',
    'AISC',
    'ASTM',
    'ISO',
    'DIN',
    'Inputs',
    'Loads',
    'ASTRUCT',
  };

  /// The tokens of one string, in order, with the symbols and names dropped.
  List<String> proseOf(String s) {
    final bare = s.replaceAll(
      RegExp(r'[0-9×÷+\-*/=<>≤≥^%.,:;()\[\]{}|#@!?"\u2018\u2019\u201C\u201D]'),
      ' ',
    );
    final out = <String>[];
    for (final m in RegExp(r"[A-Za-z][A-Za-z'\-]*").allMatches(bare)) {
      final w = m.group(0)!;
      if (w.length < 2) continue;
      if (symbols.contains(w) || names.contains(w)) continue;
      out.add(w);
    }
    return out;
  }

  Future<Set<String>> sheetWords(String lang) async {
    final model = BuildingModel();
    const punch = PunchInput(
      columnType: 1,
      aMm: 300,
      bMm: 500,
      dMm: 200,
      qupKn: 400,
      qKn: 300,
      momentKnm: 50,
    );
    FootingsProject.shared
      ..setMaterials(fcu: 30, fy: 400)
      ..setServiceRatio(
        const ServiceRatio(
          ratio: 1.44496908375492,
          raw: 1.44496908375492,
          capped: false,
        ),
      )
      ..setAllowableBearing(250)
      ..setFoundingDepth(1.5);
    ReportShell.paper.clear();
    final set = setForModel(
      model,
      lang: lang,
      projectName: 'Test project',
      revision: 'A',
      date: DateTime(2026, 12, 24),
      isDemo: true,
      walls: designWalls(demoWalls, demoWallConfig),
      schedule: scheduleForModel(model),
      punching: punch.design(const PunchConfig(fcu: 30))!,
      slab: const SlabSettings(fcu: 30, fy: 400, cover: 20, barDiameter: 10),
    );
    await set.build();
    final out = <String>{};
    for (final text in ReportShell.paper) {
      if (lang == DocLang.english) {
        // On an English sheet the question is the other way round: any Arabic
        // letter at all is the defect.
        // The clause letter is the one Arabic character the code prints inside
        // a Latin citation (item ج of 4-2-5-1), and report_latin_style_test owns
        // that exemption: it is a citation, not a sentence in Arabic.
        final withoutClauseLetters = text.replaceAll(
          RegExp(r'(?<=[\d-])[جأإبدهـ](?=[\s,.·)]|$)'),
          '',
        );
        if (RegExp(r'[\u0600-\u06FF]').hasMatch(withoutClauseLetters)) {
          out.add(text);
        }
        continue;
      }
      // A run of two English words is a sentence somebody left in English; a
      // function word is prose even on its own.
      final prose = proseOf(text);
      for (var i = 0; i < prose.length; i++) {
        out.add(prose[i]);
        if (i + 1 < prose.length) out.add('${prose[i]} ${prose[i + 1]}');
      }
    }
    return out;
  }

  test('the Arabic sheet carries no new English word', () async {
    final leaks = await sheetWords(DocLang.arabic);
    // DUMP_LEAK=1 flutter test test/doc_language_leak_test.dart writes the whole
    // list, so the known set can be regenerated after a fix instead of guessed.
    if (Platform.environment['DUMP_LEAK'] != null) {
      File('/tmp/leak-words.txt')
        ..writeAsStringSync((leaks.toList()..sort()).join('\n'));
    }
    final fresh = leaks.difference(knownEnglishOnArabicSheet);
    expect(
      fresh,
      isEmpty,
      reason:
          'English prose on an Arabic sheet that was not there before: '
          '${(fresh.toList()..sort()).join(", ")}',
    );
    final fixed = knownEnglishOnArabicSheet.difference(leaks);
    if (fixed.isNotEmpty) {
      // ignore: avoid_print
      print(
        '${fixed.length} words no longer leak and can leave '
        'test/leak_known_words.dart',
      );
    }
  });

  test('the English sheet carries no Arabic word', () async {
    final leaks = await sheetWords(DocLang.english);
    expect(
      leaks,
      isEmpty,
      reason:
          'Arabic on an English sheet: '
          '${(leaks.toList()..sort()).join(', ')}',
    );
  });
}
