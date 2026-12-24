@Tags(['diagnostic'])
library;

// The measurements the screen is built to, printed by the run, and the renders
// the same run writes to /downloads: the strip at the top, the sections under
// it, and the gap between one section and the next.
//
// It is a diagnostic, not a gate: it asserts the numbers it prints are in the
// band the design set (a header 28 px above its first field, a one-field
// section 142 px from the next header), and writes the pictures a person reads.

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/seismic_engine.dart';
import 'package:astruct/seismic_screen.dart';

import 'app_frame.dart';

Future<void> _load(String family, String path) async {
  final file = File(path);
  if (!file.existsSync()) return;
  final loader = FontLoader(family);
  loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  await loader.load();
}

SeismicInput cairo({
  bool? regularInPlan = true,
  DuctilityLevel? ductility = DuctilityLevel.limited,
}) => SeismicInput(
  place: 'القاهرة',
  spectralType: SpectralType.type1,
  soil: SoilClass.c,
  importance: ImportanceGroup.iii,
  use: BuildingUse.residential,
  system: StructuralSystem.momentFrames,
  ductility: ductility,
  storeys: [
    for (var k = 0; k < 6; k++)
      const SeismicStorey(
        heightM: 3,
        deadKN: 1000,
        liveKN: 0,
        elasticDriftM: 0.0018,
      ),
  ],
  planLengthM: 20,
  planWidthM: 20,
  regularInPlan: regularInPlan,
  regularInElevation: true,
  periodSource: PeriodSource.codeFormula,
  frictionCoefficient: 0.5,
  requiredOverturningFactor: 1.5,
  requiredSlidingFactor: 1.5,
);

void main() {
  setUpAll(() async {
    await _load('Manrope', 'assets/fonts/Manrope.ttf');
    await _load('NotoSansArabic', 'assets/fonts/NotoSansArabic-Regular.ttf');
  });

  Future<void> shot(WidgetTester tester, String name) async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('shot')),
    );
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2.0);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    });
    Directory('/downloads').createSync(recursive: true);
    File('/downloads/$name').writeAsBytesSync(bytes!);
    // ignore: avoid_print
    print('SHOT /downloads/$name');
  }

  Future<void> pump(
    WidgetTester tester,
    Widget home, {
    required double width,
    required double height,
  }) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(key: const ValueKey('shot'), child: appFrame(home)),
    );
    await tester.pumpAndSettle();
  }

  void project({String language = 'ar'}) {
    AppState.instance.project = Project(
      name: 'render',
      modules: {
        'app': {'language': language, 'theme': 'dark'},
      },
    );
    AppState.instance.revision.value++;
  }

  double topOf(WidgetTester tester, String key) =>
      tester.getTopLeft(find.byKey(ValueKey(key))).dy;

  for (final width in [360.0, 390.0]) {
    testWidgets('the screen at ${width.toInt()}: measurements and renders', (
      tester,
    ) async {
      project();
      await pump(
        tester,
        SeismicScreen(initial: cairo()),
        width: width,
        height: 5200,
      );

      final strip = topOf(tester, 'answer-strip');
      final chain = topOf(tester, 'sec-chain');
      final site = topOf(tester, 'sec-site');
      final field = topOf(tester, 'field-site');
      final building = topOf(tester, 'sec-building');
      final storeyInputs = topOf(tester, 'sec-storeyInputs');
      final period = topOf(tester, 'sec-period');
      final factors = topOf(tester, 'sec-factors');
      final limits = topOf(tester, 'sec-limits');

      // ignore: avoid_print
      print(
        'MEASURE width=${width.toInt()} strip_top=$strip '
        'chain_top=$chain site_top=$site '
        'header_to_field=${field - site} '
        'site_to_building=${building - site} '
        'period_to_factors=${factors - period} '
        'storey_inputs_to_period=${period - storeyInputs} '
        'factors_to_limits=${limits - factors}',
      );

      // The design's own numbers: a header sits 28 px above its first field,
      // and a section holding one field measures 142 px to the next header.
      expect(field - site, closeTo(28, 1.0));
      expect(factors - period, closeTo(142, 6.0));

      await shot(tester, 'seismic-computed-${width.toInt()}.png');
    });

    testWidgets('the empty page at ${width.toInt()}', (tester) async {
      project();
      await pump(tester, const SeismicScreen(), width: width, height: 4200);
      await shot(tester, 'seismic-not-entered-${width.toInt()}.png');
      // The caveat's sentence, one tap behind the row.
      await tester.tap(find.byKey(const ValueKey('caveat')));
      await tester.pumpAndSettle();
      await shot(tester, 'seismic-caveat-open-${width.toInt()}.png');
    });

    testWidgets('the refusal at ${width.toInt()}', (tester) async {
      project();
      await pump(
        tester,
        SeismicScreen(initial: cairo(regularInPlan: false)),
        width: width,
        height: 3600,
      );
      await shot(tester, 'seismic-refused-${width.toInt()}.png');
    });

    testWidgets('the home page at ${width.toInt()}', (tester) async {
      project();
      await pump(tester, const HomePremium(), width: width, height: 2000);
      await shot(tester, 'home-${width.toInt()}.png');
    });
  }
}
