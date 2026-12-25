// The sample soil is not a site, and nothing designs on it.
//
// The screen opens on a sample profile so it is not blank. That profile used to
// compute: the recommendation, the founding pressure and the pile capacity all
// ran on its 1.5 m of fill, its cu 80 and its phi 32, none of which anybody
// surveyed. A sample that computes is a site that is not his, so the engine
// refuses it, the screen says so in one sentence, the printed page is not
// produced, and the flag clears only when he edits the soil.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/geotech_engine.dart';
import 'package:astruct/app_settings.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/geotech_screen.dart';

import 'app_frame.dart';

const _sample = Borehole(
  id: 'BH-1',
  xM: 0,
  yM: 0,
  gwtDepthM: 4,
  isSample: true,
  layers: [
    SoilLayer(fromM: 0, toM: 1.5, kind: SoilKind.fill, sptN: 3),
    SoilLayer(
      fromM: 1.5,
      toM: 6,
      kind: SoilKind.clay,
      cuKpa: 80,
      gammaKnm3: 18,
    ),
    SoilLayer(
      fromM: 6,
      toM: 15,
      kind: SoilKind.sand,
      sptN: 20,
      phiDeg: 32,
      gammaKnm3: 19,
    ),
  ],
);

const _his = Borehole(
  id: 'BH-1',
  xM: 0,
  yM: 0,
  gwtDepthM: 4,
  layers: [
    SoilLayer(fromM: 0, toM: 1.5, kind: SoilKind.fill, sptN: 3),
    SoilLayer(
      fromM: 1.5,
      toM: 6,
      kind: SoilKind.clay,
      cuKpa: 80,
      gammaKnm3: 18,
    ),
  ],
);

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

Future<void> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(360, 900);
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
}

void main() {
  setUpAll(_loadFonts);

  // The sheet is keyed now: these tests read its Arabic words, so they open it
  // in Arabic the way the app does when he has picked Arabic. The stored
  // setting is what a project load adopts, so both sides are set.
  setUp(() {
    AppSettings.instance.set('language', 'ar');
    AppState.instance.setLanguage('ar');
  });
  test('a sample hole says it is a sample, and his own does not', () {
    expect(_sample.isSample, isTrue);
    expect(_his.isSample, isFalse);
    expect(soilIsSample(const [_sample]), isTrue);
    expect(soilIsSample(const [_his]), isFalse);
    expect(soilIsSample(const []), isFalse);
  });

  test(
    'no soil at all is a refusal, not a recommendation on an assumption',
    () {
      final r = recommendFoundation(
        const FoundationInputs(
          boreholes: [],
          foundingDepthM: 2.0,
          allowableBearingKpa: 150,
        ),
      );
      expect(r, isNull);
      expect(kNoSoilRefusalAr, contains('جسة'));
    },
  );

  test('the recommendation refuses on a sample, and gives none', () {
    final r = recommendFoundation(
      const FoundationInputs(
        boreholes: [_sample],
        foundingDepthM: 2.0,
        allowableBearingKpa: 150,
      ),
    );
    expect(r, isNull);
  });

  test('the same soil, edited by him, recommends again', () {
    final r = recommendFoundation(
      const FoundationInputs(
        boreholes: [_his],
        foundingDepthM: 2.0,
        allowableBearingKpa: 150,
      ),
    );
    expect(r, isNotNull);
    expect(r!.kind, FoundationKind.isolated);
  });

  test('one sample hole among his own still refuses', () {
    final r = recommendFoundation(
      const FoundationInputs(
        boreholes: [_his, _sample],
        foundingDepthM: 2.0,
        allowableBearingKpa: 150,
      ),
    );
    expect(r, isNull);
  });

  test(
    'the flag survives the project\'s own JSON, and a plain hole reads as his',
    () {
      const sample = '[{"id":"BH-1","gwt":4,"isSample":true,"layers":[]}]';
      const plain = '[{"id":"BH-1","gwt":4,"layers":[]}]';
      expect(readBoreholes(sample).holes.single.isSample, isTrue);
      expect(readBoreholes(plain).holes.single.isSample, isFalse);
    },
  );

  testWidgets('the ground level and the water alone do not make the soil his', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.textContaining('عيّنة'), findsWidgets);

    // His own ground level: the layers are still the sample's, so the sheet
    // stays refused. The resistance did not change, only the datum.
    await tester.enterText(
      find.byKey(const ValueKey('groundLevel-BH-1')),
      '12',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('الطبقات لسه عيّنة'), findsWidgets);

    // His own water depth: still the sample's layers.
    await tester.enterText(find.byKey(const ValueKey('gwt-BH-1')), '3');
    await tester.pumpAndSettle();
    expect(find.textContaining('الطبقات لسه عيّنة'), findsWidgets);

    // A layer's own number: now the soil is his, and the recommendation runs.
    await tester.enterText(find.byKey(const ValueKey('spt-0')), '7');
    await tester.pumpAndSettle();
    expect(find.textContaining('الطبقات لسه عيّنة'), findsNothing);
    expect(find.textContaining('التوصية'), findsWidgets);
  });

  testWidgets('the button clears the sample and leaves the sheet empty', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.textContaining('امسح العيّنة'), findsOneWidget);

    await tester.tap(find.textContaining('امسح العيّنة'));
    await tester.pumpAndSettle();

    // The hole and its layers are gone: no sample chip, no layer rows, no
    // sample refusal - the empty state instead.
    expect(find.textContaining('عيّنة'), findsNothing);
    expect(find.textContaining('مفيش جسات على المشروع'), findsWidgets);
    expect(find.byKey(const ValueKey('spt-0')), findsNothing);
    // And it stays cleared: the sample is not re-seeded from the saved state.
    expect(find.textContaining('الطبقات لسه عيّنة'), findsNothing);
  });

  test('a layer with no gamma is flagged, not weighted at 18', () {
    final pile = pileCapacity(
      const PileInputs(
        type: PileType.boredCastInSitu,
        diameterMm: 600,
        lengthM: 10,
        gwtDepthM: 50,
        layers: [SoilLayer(fromM: 0, toM: 10, kind: SoilKind.sand, phiDeg: 30)],
      ),
    );
    expect(pile.review, isTrue);
    expect(pile.notes.any((n) => n.contains('γ')), isTrue);
    // No weight, no stress: the skin is zero rather than computed on 18.
    expect(pile.skinKN, 0);
  });

  test(
    'the note names every layer with no gamma, not just that one is missing',
    () {
      final pile = pileCapacity(
        const PileInputs(
          type: PileType.boredCastInSitu,
          diameterMm: 600,
          lengthM: 12,
          gwtDepthM: 50,
          layers: [
            SoilLayer(fromM: 0, toM: 3, kind: SoilKind.sand, phiDeg: 30),
            SoilLayer(
              fromM: 3,
              toM: 6,
              kind: SoilKind.sand,
              phiDeg: 31,
              gammaKnm3: 19,
            ),
            SoilLayer(fromM: 6, toM: 12, kind: SoilKind.sand, phiDeg: 32),
          ],
        ),
      );
      final note = pile.notes.firstWhere((n) => n.contains('γ'));
      expect(note, contains('0.0–3.0'));
      expect(note, contains('6.0–12.0'));
      expect(note.contains('3.0–6.0'), isFalse);
    },
  );

  test('the layer\'s own gamma is the one the stress uses', () {
    PileCapacityResult withGamma(double g) => pileCapacity(
      PileInputs(
        type: PileType.boredCastInSitu,
        diameterMm: 600,
        lengthM: 10,
        gwtDepthM: 50,
        layers: [
          SoilLayer(
            fromM: 0,
            toM: 10,
            kind: SoilKind.sand,
            phiDeg: 30,
            gammaKnm3: g,
          ),
        ],
      ),
    );
    final a = withGamma(18);
    final b = withGamma(20);
    expect(a.skinKN, greaterThan(0));
    expect(b.skinKN, greaterThan(a.skinKN));
    expect(b.skinKN / a.skinKN, closeTo(20 / 18, 1e-6));
  });

  testWidgets(
    'the screen offers x, y and gamma, and gamma reaches the engine',
    (tester) async {
      await _pump(tester);
      expect(find.byKey(const ValueKey('x-BH-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('y-BH-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('gamma-0')), findsOneWidget);
      // The sample's layers now open with no unit weight at all.
      await tester.enterText(find.byKey(const ValueKey('gamma-0')), '19');
      await tester.pumpAndSettle();
      // Typing a soil number is what makes the layers his.
      expect(find.textContaining('الطبقات لسه عيّنة'), findsNothing);
    },
  );

  testWidgets('the recommendation can be overridden, and the reason is kept', (
    tester,
  ) async {
    final project = AppState.instance.startProjectIfNone('override');
    project.setValue('slab', 'fcu', 35.0);
    project.setValue('slab', 'fy', 460.0);
    enterLoads();
    enterCover();
    await _pump(tester);
    // His own soil: the sample's SPT typed over is what makes the layers his
    // and opens the recommendation.
    await tester.enterText(find.byKey(const ValueKey('spt-0')), '7');
    await tester.pumpAndSettle();
    // The level is his too: the bearing layer is read off it, and nothing
    // stands in for it.
    final founding = find.byKey(const ValueKey('founding'));
    await tester.scrollUntilVisible(
      founding,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(founding, '2');
    await tester.pumpAndSettle();

    // The recommendation is on the sheet as a chip, with the others beside it.
    // The chip is found by its key: the word alone also sits inside the reasons
    // above it, and a tap on a sentence is not a tap on a control.
    final raft = find.byKey(const ValueKey('pick-raft'));
    await tester.scrollUntilVisible(
      raft,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    // The founding field still has the keyboard: the first tap after typing
    // only takes the focus away, so it goes first and the chip gets the second.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(raft);
    await tester.pumpAndSettle();
    await tester.tap(raft);
    await tester.pumpAndSettle();
    expect(find.textContaining('اخترت'), findsWidgets);
    expect(find.byKey(const ValueKey('overrideReason')), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('overrideReason')),
      'المالك عايز لبشة',
    );
    await tester.pumpAndSettle();

    // It is the project's, not the screen's: it comes back on a rebuild.
    // The project's own debounced save has to land before the test ends.
    await tester.pump(const Duration(seconds: 1));
    final saved = AppState.instance.text('geotech', 'state', '');
    expect(saved, contains('chosenKind'));
    expect(saved, contains('المالك عايز لبشة'));
  });

  testWidgets('soil without a founding level earns no recommendation', (
    tester,
  ) async {
    final project = AppState.instance.startProjectIfNone('no founding');
    project.setValue('slab', 'fcu', 35.0);
    project.setValue('slab', 'fy', 460.0);
    enterLoads();
    enterCover();
    // His own hole and his own numbers, and no founding level in the project
    // at all: the field opens empty rather than on a depth nobody entered.
    AppState.instance.touch(
      'geotech',
      'state',
      '{"holes":[{"id":"BH-1","x":0,"y":0,"gwt":4,"groundLevel":12,'
          '"layers":[{"from":0,"to":6,"kind":4,"cu":80,"gamma":18}]}],'
          '"qAll":150}',
    );
    await _pump(tester);
    expect(find.textContaining('منسوب التأسيس مش مدخل'), findsWidgets);
    expect(find.text('مفيش توصية'), findsWidgets);
    // And the field says so where he types, not only in a sentence above.
    expect(find.textContaining('التوصية متوقفة عليه'), findsWidgets);
    await tester.pump(const Duration(seconds: 1));
  });

  test('the refusal sentence names what is wrong and what fixes it', () {
    expect(kSampleSoilRefusalAr, contains('عيّنة'));
    expect(kSampleSoilRefusalAr, contains('مش موقعك'));
    expect(kNoFoundingRefusalAr, contains('منسوب التأسيس'));
    expect(kNoFoundingRefusalAr, contains('طبقة الاستناد'));
  });
}
