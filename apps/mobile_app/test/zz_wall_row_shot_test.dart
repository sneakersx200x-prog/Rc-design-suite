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
import 'package:astruct/walls_engine.dart';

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

  testWidgets('the two thickness rows, unstated wall', (tester) async {
    AppState.instance.project = Project(
      name: 'render',
      modules: {
        'app': {'language': 'ar', 'theme': 'dark'},
      },
    );
    const wall = WallInput(
      t: 120,
      hw: 3000,
      lw: 1000,
      lf: 3000,
      braced: true,
      support: Support.multiple,
      n: 1500,
      m: 150,
      rho: 0.8,
      fcu: 30,
      fy: 240,
      qU: 300,
    );
    final rows = WallsEngine.run(wall)
        .where((s) => s.key == 'method' || s.key == 'thickness_6812')
        .toList();
    tester.view.physicalSize = const Size(420, 620);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('shot'),
        child: appFrame(
          Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                for (final r in rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      '${r.key}\n${r.value}',
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
              ],
            ),
          ),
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
    File('/downloads/wall-thickness-rows.png').writeAsBytesSync(bytes!);
  });
}
