@Tags(['diagnostic'])
library;

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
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

void main() {
  setUpAll(() async {
    await _load('Manrope', 'assets/fonts/Manrope.ttf');
    await _load('NotoSansArabic', 'assets/fonts/NotoSansArabic-Regular.ttf');
  });

  testWidgets('the seismic screen, computed', (tester) async {
    AppState.instance.project = Project(
      name: 'render',
      modules: {
        'app': {'language': 'ar', 'theme': 'dark'},
      },
    );
    tester.view.physicalSize = const Size(360, 4200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    const input = SeismicInput(
      place: 'القاهرة',
      spectralType: SpectralType.type1,
      soil: SoilClass.c,
      importance: ImportanceGroup.ii,
      use: BuildingUse.residential,
      system: StructuralSystem.momentFrames,
      ductility: DuctilityLevel.adequate,
      storeys: [
        SeismicStorey(
          heightM: 3.2,
          deadKN: 4200,
          liveKN: 1200,
          elasticDriftM: 0.008,
        ),
        SeismicStorey(
          heightM: 3.2,
          deadKN: 4200,
          liveKN: 1200,
          elasticDriftM: 0.008,
        ),
        SeismicStorey(
          heightM: 3.2,
          deadKN: 4200,
          liveKN: 1200,
          elasticDriftM: 0.008,
        ),
      ],
      planLengthM: 24,
      planWidthM: 16,
      regularInPlan: true,
      regularInElevation: true,
      driftLimitFixedElements: false,
      frictionCoefficient: 0.5,
      requiredOverturningFactor: 1.5,
      requiredSlidingFactor: 1.5,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('shot'),
        child: Column(
          children: [
            // The numbers on this render are a demo input, and the picture
            // says so: a screenshot of a page full of numbers must not be
            // mistakable for the reader's own building.
            //
            // Grey, not red, and thin. Red is the colour of a thing that
            // failed, and a strip of example data is not a failure: painted
            // red it shouted louder than any warning on the page under it.
            Container(
              width: double.infinity,
              color: const Color(0xFF1B1B19),
              padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 10),
              child: const Text(
                'DEMO — example data, not this project',
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFFA6A6A0),
                ),
              ),
            ),
            Expanded(child: appFrame(const SeismicScreen(initial: input))),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('shot')),
    );
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2.0);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    });
    Directory('/downloads').createSync(recursive: true);
    File('/downloads/seismic-screen.png').writeAsBytesSync(bytes!);
  });
}
