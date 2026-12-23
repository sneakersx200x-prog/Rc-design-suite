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

/// This render is one fixed page on the app's dark sheet, so it draws with the
/// dark palette by name instead of reading one from a tree.
const _dark = SheetPalette.dark;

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

  for (final yaw in [0.55, 2.60]) {
    testWidgets(
      'the cut-away at yaw $yaw, with the stair behind the open wall',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 1800);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.reset);
        final model = BuildingModel();
        final boxes = buildBuildingBoxes(model, yaw: yaw);
        // The opening follows the camera: one tower wall per storey, and which one
        // changes with the yaw, so this render is a check on that too.
        final open = boxes.where((b) => b.kind == 'wall' && b.cutAway).toList();
        expect(open.length, model.floors);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildAstructTheme(Brightness.dark),
            home: Scaffold(
              backgroundColor: _dark.ground,
              body: RepaintBoundary(
                child: CustomPaint(
                  size: const Size(360, 600),
                  painter: Building3DPainter(
                    boxes: boxes,
                    ink: _dark.ink,
                    soft: _dark.muted,
                    ground: _dark.ground,
                    yaw: yaw,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(CustomPaint).last,
          matchesGoldenFile(
            '${dir.path}/cutaway_${yaw.toStringAsFixed(2)}.png',
          ),
        );
      },
    );
  }
}
