@Tags(['diagnostic'])
library;

// The detailing block on the seismic page, rendered, with the grade set to
// adequate and its detailing absent: the picture a person reads to check that
// the page says 4.25 and says why, in the same place, instead of printing 7.0
// beside a warning.
//
// A diagnostic, not a gate: it writes the picture and prints where the section
// starts, so the crop that goes to the reader is measured, not guessed.

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/l10n.dart';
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

SeismicInput cairo({DuctilityLevel? ductility = DuctilityLevel.adequate}) =>
    SeismicInput(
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
      regularInPlan: true,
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

  testWidgets('adequate ductility, detailing not in the build', (tester) async {
    AppState.instance.project = Project(
      name: 'render',
      modules: {
        'app': {'language': 'ar', 'theme': 'dark'},
      },
    );
    AppState.instance.revision.value++;

    tester.view.physicalSize = const Size(390, 6400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('shot'),
        child: appFrame(SeismicScreen(initial: cairo())),
      ),
    );
    await tester.pumpAndSettle();

    // The page must carry the number and the sentence, not just the number.
    // The number is printed as one isolated left-to-right run, so the finder
    // asks for it the way the page writes it.
    expect(find.text(sym('R = 4.25')), findsWidgets);
    // The equation is its own line, built from the constants the engine
    // multiplies: a reader who multiplies what the page shows gets 4.25.
    expect(find.textContaining('5.0 × 0.85 = 4.25'), findsWidgets);
    expect(find.textContaining('من قيمة المطاولية المحدودة'), findsWidgets);
    expect(find.text('مش منفّذ'), findsWidgets);
    expect(find.text('مطبّق'), findsWidgets);

    final top = tester
        .getTopLeft(find.byKey(const ValueKey('sec-detailing')))
        .dy;
    // ignore: avoid_print
    print('DETAILING_TOP ${top.toStringAsFixed(0)}');

    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('shot')),
    );
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2.0);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    });
    Directory('/downloads').createSync(recursive: true);
    File('/downloads/seismic-detailing-adequate.png').writeAsBytesSync(bytes!);
    // ignore: avoid_print
    print('SHOT /downloads/seismic-detailing-adequate.png');
  });
}
