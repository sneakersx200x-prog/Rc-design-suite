@Tags(['golden'])
library;

// Golden renders of screens that read his workbook file, kept apart from the
// asset suite: opening the file takes seconds, and every one of these in the
// same run as the rest did not finish. Run this file on its own after
// regenerating any of its PNGs:
//   flutter test test/goldens_file_test.dart --update-goldens
//
// Every number on these screens is a stored value read from the file, shown
// with the cell it came from; nothing here is computed from the file.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/combined_footing_screen.dart';
import 'package:astruct/beam_line_screen.dart';
import 'package:astruct/continuous_beam.dart';
import 'package:astruct/design/continuous_beam_diagrams.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/eval/workbook_service.dart';
import 'package:astruct/eval/workbook_source.dart';
import 'package:astruct/footing_screen.dart';
import 'package:astruct/loads_screen.dart';
import 'package:astruct/plan_screen.dart';
import 'package:astruct/pile_cap_screen.dart';
import 'package:astruct/slab_screen.dart';

import 'app_frame.dart';

Future<void> _loadFonts() async {
  // The faces live in the repo so a golden renders the same on any machine,
  // including a CI runner with no system fonts installed. The system paths stay
  // as a fallback for a checkout that predates the bundled copies.
  String pick(String bundled, String system) =>
      File(bundled).existsSync() ? bundled : system;
  final latin = pick(
    'test/fixtures/fonts/DejaVuSans.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
  );
  final arabic = pick(
    'test/fixtures/fonts/NotoNaskhArabic-Regular.ttf',
    '/usr/share/fonts/truetype/noto/NotoNaskhArabic-Regular.ttf',
  );
  final loader = FontLoader('Roboto');
  for (final path in [latin, arabic]) {
    final file = File(path);
    if (!file.existsSync()) {
      throw StateError('font not found: $path');
    }
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  }
  await loader.load();

  final manrope = File('assets/fonts/Manrope.ttf');
  if (manrope.existsSync()) {
    final l = FontLoader('Manrope');
    l.addFont(Future.value(ByteData.sublistView(manrope.readAsBytesSync())));
    await l.load();
  }

  // The app's Arabic fallback, under the family name the styles ask for.
  final arabicUi = File('assets/fonts/NotoSansArabic-Regular.ttf');
  if (arabicUi.existsSync()) {
    final l = FontLoader('NotoSansArabic');
    l.addFont(Future.value(ByteData.sublistView(arabicUi.readAsBytesSync())));
    await l.load();
  }

  final icons = pick(
    'test/fixtures/fonts/MaterialIcons-Regular.otf',
    '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  final iconFile = File(icons);
  if (iconFile.existsSync()) {
    final iconLoader = FontLoader('MaterialIcons');
    iconLoader.addFont(
      Future.value(ByteData.sublistView(iconFile.readAsBytesSync())),
    );
    await iconLoader.load();
  }
}


/// The hooks every part of the workbook goldens needs, in one place.
///
/// Why this file exists at all: the tests used to live in one 23-test file and
/// it did not survive on a 2 GB machine. The isolate died part way through with
/// no exception and no stack, which the runner reports as every test "did not
/// complete" and then "No tests were found" - it reads like a weak machine and
/// it is not: it is memory that is never released.
///
/// What was measured, not guessed:
///   - with no cleanup at all, the file died before its first test finished;
///   - dropping the parsed workbook (WorkbookService.clear) and the captured
///     images (imageCache) after each test carried it to ten tests, and no
///     further;
///   - split into three files, the part that does not open his workbook runs
///     all ten of its tests in 24 s, and the two parts that do open it still
///     die - alone, not only under load.
/// So the capture cache and the workbook cache were both part of it, and what
/// remains is the 15 MB workbook itself: each open retains a parsed copy larger
/// than the file, and it outlives WorkbookService.clear(). Until that is
/// released where it is built, the tests that open his workbook have to run one
/// per process.
void installWorkbookGoldenHooks() {
  // field. Every test in this file opens it, so without this line the isolate
  // accumulates one parsed workbook per test - 23 of them - and dies with no
  // exception and no stack: the runner reports every test "did not complete"
  // and then "No tests were found". It read as a weak machine; it was a cache
  // nobody cleared.
  tearDown(() {
    WorkbookService.clear();
    // Every test here renders a screen and captures it. The images the capture
    // makes stay in the image cache unless they are dropped, and a phone-sized
    // capture is about 11 MB: twenty-three of them is a quarter of a gigabyte
    // held by a cache that has no reason to keep them after the test.
    imageCache.clear();
    imageCache.clearLiveImages();
  });

  setUpAll(() async {
    await _loadFonts();
    final graph =
        Platform.environment['WORKBOOK_GRAPH'] ??
        '../../tools/graph/build334.graph.tsv.gz';
    if (File(graph).existsSync()) {
      WorkbookService.overridePath = graph;
      await WorkbookService.load();
    }
  });

  // No test inherits the previous one's open file.
  setUp(() {
    WorkbookService.clear();
    WorkbookService.filePath = null;
    WorkbookFiles.current = null;
    WorkbookFiles.lastOpenMs = null;
  });

}
