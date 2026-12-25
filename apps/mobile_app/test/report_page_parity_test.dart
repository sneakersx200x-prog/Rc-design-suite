import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/loads_engine.dart';
import 'package:astruct/punching_engine.dart';
import 'package:astruct/report/arabic_shape.dart';
import 'package:astruct/report/doc_l10n.dart';
import 'package:astruct/report/report_fonts.dart';
import 'package:astruct/report/set_from_model.dart';
import 'package:astruct/schedule_engine.dart';
import 'package:astruct/wall_engine.dart';
import 'package:astruct/walls_screen.dart';

import 'wall_fixture.dart';

/// Sheet N is page N, in both languages.
///
/// This is not a matter of taste. The set is read between engineers: "look at
/// sheet 10" has to mean the same page whoever opens the file. The Arabic set
/// once ran 87 pages for 50 sheets, because a flowing page pushed the drawing
/// onto a page of its own, and the same sentence pointed at two different pages.
///
/// The pages are read back as text and the sheet number is taken from the title
/// block, so the check is on the paper and not on the count the builder reports.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the Arabic set is the English set page for page', () async {
    ReportFonts.preload(
      ByteData.sublistView(File('assets/fonts/Manrope.ttf').readAsBytesSync()),
      ByteData.sublistView(
        File('assets/fonts/NotoSansArabic-Regular.ttf').readAsBytesSync(),
      ),
    );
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
    final out = Directory('/tmp/report-parity')..createSync(recursive: true);
    final pages = <String, List<String>>{};
    for (final lang in ['en', 'ar']) {
      final set = setForModel(
        model,
        lang: lang,
        projectName: 'Test project',
        revision: 'A',
        date: DateTime(2026, 12, 24),
        isDemo: true,
        walls: designWalls(demoWalls, demoWallConfig),
        // The walls are designed on this config, so the set is given the same
        // one: the elevation prints the cover it was drawn at instead of the
        // dash a sheet prints when nobody told it the number. No assertion
        // changes; the fixture only stops contradicting itself.
        wallConfig: demoWallConfig,
        schedule: scheduleForModel(model, fcu: 30, fy: 400),
        punching: punch.design(const PunchConfig(fcu: 30))!,
        slab: const SlabSettings(fcu: 30, fy: 400, cover: 20, barDiameter: 10),
      );
      final path = '${out.path}/set_$lang.pdf';
      File(path).writeAsBytesSync(await set.build());
      final text = _pdfText(path);
      if (text == null) {
        // ignore: avoid_print
        print('no pdftotext on this machine, the pages were not read back');
        return;
      }
      pages[lang] = text.split('\f')..removeLast();
    }

    final en = pages['en']!;
    final ar = pages['ar']!;
    // The writer reverses a shaped word before drawing it, because the pdf
    // package lays text out left to right; the text layer therefore carries the
    // word in that reversed order, and that is what is looked for.
    final sheetWord = String.fromCharCodes(
      shapeArabic(docTr('ar', 'Sheet')).runes.toList().reversed,
    );
    expect(
      ar.length,
      en.length,
      reason:
          'the Arabic set is ${ar.length} pages and the English ${en.length}. '
          'Sheet N must be page N in both.',
    );
    for (var i = 0; i < en.length; i++) {
      final page = i + 1;
      expect(
        _sheetNumber(ar[i], arabic: true, sheetWord: sheetWord),
        page,
        reason:
            'Arabic page $page carries sheet '
            '${_sheetNumber(ar[i], arabic: true, sheetWord: sheetWord)}, so the two '
            'languages '
            'disagree about which sheet is where',
      );
      expect(
        _sheetNumber(en[i], arabic: false),
        page,
        reason:
            'English page $page carries sheet '
            '${_sheetNumber(en[i], arabic: false)}',
      );
    }
  });
}

/// The sheet number printed in the title block: "Sheet 10 of 50" in English,
/// and the same line in Arabic with the words in their presentation forms.
/// The sheet number printed in the title block.
///
/// In Arabic the words are drawn in their joined forms, and the text layer
/// carries those same forms, so the word for "sheet" is shaped the way the
/// sheet shapes it and looked for beside the number.
int? _sheetNumber(String page, {required bool arabic, String? sheetWord}) {
  for (final line in page.split('\n')) {
    if (!arabic) {
      final m = RegExp(r'Sheet\s+(\d+)\s+of\s+(\d+)').firstMatch(line);
      if (m != null) return int.parse(m.group(1)!);
      continue;
    }
    if (sheetWord == null || sheetWord.isEmpty) continue;
    final w = RegExp.escape(sheetWord);
    // The line is set right to left and pdftotext gives its pieces in either
    // order, so both "ورقة 4" and "4 ورقة" are looked for.
    final after = RegExp('$w\\s*\\u202c?\\s*(\\d+)').firstMatch(line);
    if (after != null) return int.parse(after.group(1)!);
    final before = RegExp('(\\d+)\\s*\\u202c?\\s*$w').firstMatch(line);
    if (before != null) return int.parse(before.group(1)!);
  }
  return null;
}

String? _pdfText(String path) {
  if (Process.runSync('which', ['pdftotext']).exitCode != 0) return null;
  final r = Process.runSync('pdftotext', ['-layout', path, '-']);
  if (r.exitCode != 0) fail('pdftotext could not read the page: ${r.stderr}');
  return r.stdout as String;
}
