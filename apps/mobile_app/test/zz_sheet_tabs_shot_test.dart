@Tags(['diagnostic'])
library;

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/sheet_scaffold.dart';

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

  testWidgets('the bar at 360 dp and 1.5 text', (tester) async {
    tester.view.physicalSize = const Size(360, 200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('shot'),
        child: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: appFrame(
            const Scaffold(
              body: Align(
                alignment: Alignment.topCenter,
                child: SheetTabs(
                  tabs: ['COLUMN M–N', 'BIAXIAL', 'BEAMS', 'WALLS'],
                  index: 0,
                  onTap: _noop,
                ),
              ),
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
      final image = await boundary.toImage(pixelRatio: 3.0);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    });
    Directory('/downloads').createSync(recursive: true);
    File('/downloads/sheet-tabs-360.png').writeAsBytesSync(bytes!);
  });
}

void _noop(int _) {}
