@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/design/building_3d.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/design/tokens.dart';

// The building with its front wall drawn open, so the stair inside is a stair
// and not a rumour. This is the cut-away as it renders, from the model.

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
  }.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

void main() {
  setUpAll(_loadFonts);

  final dir = Directory('/downloads').existsSync()
      ? Directory('/downloads')
      : Directory.systemTemp.createTempSync('astruct-shot');

  testWidgets('the cut-away, with the stair showing through the open wall', (
    tester,
  ) async {
    Sheet.follow(Brightness.dark);
    tester.view.physicalSize = const Size(1080, 1800);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final model = BuildingModel();
    final boxes = buildBuildingBoxes(model);
    expect(
      boxes.where((b) => b.cutAway),
      isNotEmpty,
      reason: 'the cut-away exists in the model, not only in the painter',
    );
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.dark),
        home: Scaffold(
          backgroundColor: Sheet.p.ground,
          body: RepaintBoundary(
            child: CustomPaint(
              size: const Size(360, 600),
              painter: Building3DPainter(
                boxes: boxes,
                ink: Sheet.p.ink,
                soft: Sheet.p.muted,
                ground: Sheet.p.ground,
                yaw: 0.55,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(CustomPaint).last,
      matchesGoldenFile('${dir.path}/cutaway_now.png'),
    );
  });
}
