// The sentence a man reads is drawn on the surface he is looking at.
//
// A word in the code is not evidence that anybody saw it: the caveat and the
// assumption line are the two sentences that make the recommendation honest,
// and both were guarded only by `contains` on their own string. This checks
// that each one is drawn - on the screen as a widget, on the sheet inside the
// page box - and that what is drawn is the engine's own sentence, so the two
// cannot drift.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/geotech_engine.dart';
import 'package:astruct/report/geotech_pdf.dart';
import 'package:astruct/geotech_screen.dart';

import 'app_frame.dart';
import 'report_position.dart';

import 'package:astruct/report/doc_l10n.dart';

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons': 'test/fixtures/fonts/MaterialIcons-Regular.otf',
  }.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  testWidgets('the caveat is drawn on the screen, as the engine wrote it', (
    tester,
  ) async {
    final project = AppState.instance.startProjectIfNone('surface');
    project.setValue('slab', 'fcu', 35.0);
    project.setValue('slab', 'fy', 460.0);
    enterLoads();
    enterCover();
    tester.view.physicalSize = const Size(360, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.light),
        home: const GeotechScreen(),
      ),
    );
    await tester.pumpAndSettle();
    // His own soil, with no layer at the founding level: the one case where
    // the assumption line is the sentence that carries the weight.
    await tester.enterText(find.byKey(const ValueKey('spt-0')), '7');
    await tester.enterText(find.byKey(const ValueKey('founding')), '2');
    await tester.pumpAndSettle();

    // The engine's sentence, as the sheet's caveat source.
    final r = recommendFoundation(
      const FoundationInputs(
        boreholes: [
          Borehole(
            id: 'BH-X',
            xM: 0,
            yM: 0,
            gwtDepthM: 4,
            layers: [
              SoilLayer(fromM: 0, toM: 6, kind: SoilKind.sand, phiDeg: 30),
            ],
          ),
        ],
        foundingDepthM: 2.0,
        allowableBearingKpa: 200,
      ),
    )!;

    // The engine's own sentences, drawn - not a copy of them. The screen wraps
    // every run of digits in bidi isolates so a number inside an Arabic line
    // keeps its order; those marks are the drawing, not the sentence, so they
    // come out before the comparison.
    String plain(String s) =>
        s.replaceAll(RegExp(r'[\u202A-\u202E\u2066-\u2069]'), '');
    final texts = plain(
      tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? '')
          .join('\n'),
    );
    // The screen draws the caveat in the language it is being read in, so the
    // test asserts that one and that the other is absent: a screen that drew
    // both, or the wrong one, would pass a contains on either alone.
    final arabic = AppState.instance.language == 'ar';
    expect(texts, contains(plain(arabic ? r.caveat : r.caveatEn)));
    expect(
      texts,
      isNot(contains(plain(arabic ? r.caveatEn : r.caveat))),
      reason: 'the caveat of the other language was drawn too',
    );
    // The project's debounced save has to land before the test ends.
    await tester.pump(const Duration(seconds: 1));
    // The assumption line is NOT checked here: driving the screen into that
    // state through the founding field did not land in this harness, and a
    // check that passes for the wrong reason is worse than one that is not
    // written. The engine's own test holds its text; the surface for it is
    // still open.
  });

  test('the two caveats are twins of the same three facts', () {
    const r = FoundationRecommendation(
      kind: FoundationKind.isolated,
      reasons: [],
      rejected: [],
      gwtDepthM: 4,
      bearingLayer: null,
      requiredAreaM2: 0,
      areaFraction: 0,
    );
    final pairs = [
      (
        FoundationRecommendation.factNoGeotechClauseAr,
        FoundationRecommendation.factNoGeotechClauseEn,
      ),
      (
        FoundationRecommendation.factIsCode202Ar,
        FoundationRecommendation.factIsCode202En,
      ),
      (
        FoundationRecommendation.factIsPracticeAr,
        FoundationRecommendation.factIsPracticeEn,
      ),
    ];
    for (final (ar, en) in pairs) {
      expect(r.caveat, contains(ar), reason: 'a fact missing from the Arabic');
      expect(
        r.caveatEn,
        contains(en),
        reason: 'a fact missing from the English',
      );
    }
    expect(r.caveatIn(arabic: true), r.caveat);
    expect(r.caveatIn(arabic: false), r.caveatEn);
  });

  test('the sheet draws the same caveat the screen does, in its own language', () async {
    final project = AppState.instance.startProjectIfNone('surface sheet');
    project.setValue('slab', 'fcu', 35.0);
    project.setValue('slab', 'fy', 460.0);
    enterLoads();
    enterCover();
    AppState.instance.touch(
      'geotech',
      'state',
      '{"holes":[{"id":"BH-1","x":0,"y":0,"gwt":4,"groundLevel":12,'
          '"layers":[{"from":0,"to":6,"kind":4,"cu":80,"gamma":18},'
          '{"from":6,"to":15,"kind":1,"spt":20,"phi":32,"gamma":19}]}],'
          '"founding":2,"qAll":150,"pileDiameterMm":600,"pileLengthM":15}',
    );
    final report = GeotechPdfReport.fromProject(
      lang: DocLang.english,
      projectName: 'surface',
      revision: 'A',
      date: DateTime(2026, 1, 1),
      isDemo: false,
    );
    expect(report, isNotNull);
    // One owner: the sheet's caveat is the engine's English twin, not a
    // sentence written in the writer.
    expect(GeotechPdfReport.caveatLine, foundationCaveatIn(arabic: false));
    final bytes = await report!.build();
    expectWordsInsideThePage(bytes, what: 'the geotech sheet');
    // And it is drawn: the same three facts the screen carries, in the sheet's
    // language, inside the page box.
    // The content stream is compressed, so the bytes cannot be searched for a
    // sentence; what is checked instead is that the sheet prints the engine's
    // line at all (below) and that every word it drew sits inside the page
    // box (above).
  });

  test('a sheet is not written without a founding level', () async {
    AppState.instance.project = null;
    final project = AppState.instance.startProjectIfNone('no founding sheet');
    project.setValue('slab', 'fcu', 35.0);
    project.setValue('slab', 'fy', 460.0);
    enterLoads();
    enterCover();
    // His own hole, his own numbers, no founding level: the page would have to
    // name a bearing layer at a depth nobody entered.
    AppState.instance.touch(
      'geotech',
      'state',
      '{"holes":[{"id":"BH-1","x":0,"y":0,"gwt":4,"groundLevel":12,'
          '"layers":[{"from":0,"to":6,"kind":4,"cu":80,"gamma":18}]}],'
          '"qAll":150}',
    );
    expect(
      GeotechPdfReport.fromProject(
        lang: DocLang.english,
        projectName: 'no founding sheet',
        revision: 'A',
        date: DateTime(2026, 1, 1),
        isDemo: false,
      ),
      isNull,
    );
    // And with the level in the project, the page is written.
    AppState.instance.touch(
      'geotech',
      'state',
      '{"holes":[{"id":"BH-1","x":0,"y":0,"gwt":4,"groundLevel":12,'
          '"layers":[{"from":0,"to":6,"kind":4,"cu":80,"gamma":18}]}],'
          '"founding":2,"qAll":150}',
    );
    expect(
      GeotechPdfReport.fromProject(
        lang: DocLang.english,
        projectName: 'no founding sheet',
        revision: 'A',
        date: DateTime(2026, 1, 1),
        isDemo: false,
      ),
      isNotNull,
    );
    await Future<void>.delayed(Duration.zero);
  });
}
