@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/seismic_engine.dart';
import 'package:astruct/seismic_project.dart';

import 'app_frame.dart';

// C4 before and after the lateral cases: the same column, the same card, one
// design on gravity and one on the space frame's envelope. The numbers move;
// the picture is what the engineer is shown.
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

SeismicInput _seismic() => SeismicInput(
  place: 'القاهرة',
  spectralType: SpectralType.type1,
  soil: SoilClass.c,
  importance: ImportanceGroup.iii,
  use: BuildingUse.residential,
  system: StructuralSystem.momentFrames,
  ductility: DuctilityLevel.limited,
  storeys: [
    for (var k = 0; k < 5; k++)
      const SeismicStorey(
        heightM: 3,
        deadKN: 1000,
        liveKN: 0,
        elasticDriftM: 0.0018,
      ),
  ],
  planLengthM: 20,
  planWidthM: 20,
  regularInPlan: true,
  regularInElevation: true,
  periodSource: PeriodSource.codeFormula,
  frictionCoefficient: 0.5,
  requiredOverturningFactor: 1.5,
  requiredSlidingFactor: 1.5,
);

Future<void> _shoot(WidgetTester tester, String name) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAstructTheme(Brightness.light),
      home: const ColumnScreen(),
    ),
  );
  await tester.pumpAndSettle();
  // The list's rows are the storey groups, and it is virtualised: C4's row is
  // built when it is scrolled to. Scrolling to it by its own text, then reading
  // the label back before pressing, is what keeps a shot of the wrong row from
  // being labelled C4.
  final c4 = find.text('C4-G1');
  await tester.scrollUntilVisible(
    c4,
    120,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  final label = (c4.evaluate().first.widget as Text).data;
  expect(label, 'C4-G1', reason: 'the row about to be pressed is C4');
  await tester.tap(c4);
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    find.textContaining('Published size'),
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await expectLater(
    find.byType(ColumnScreen),
    matchesGoldenFile('goldens/$name.png'),
  );
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('C4 on gravity', (tester) async {
    final project = AppState.instance.startProjectIfNone('c4 shot');
    enterLoads();
    enterCover();
    project.setValue('slab', 'fcu', 30.0);
    project.setValue('slab', 'fy', 400.0);
    await _shoot(tester, 'c4_before');
  });

  testWidgets('C4 with the seismic case', (tester) async {
    final project = AppState.instance.startProjectIfNone('c4 shot after');
    enterLoads();
    enterCover();
    project.setValue('slab', 'fcu', 30.0);
    project.setValue('slab', 'fy', 400.0);
    project.setValue(
      kSeismicModule,
      kSeismicInputKey,
      encodeSeismicInput(_seismic()),
    );
    await _shoot(tester, 'c4_after');
  });
}
