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
import 'package:astruct/portal_frame_screen.dart';
import 'package:astruct/project_store.dart';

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
  }

  testWidgets('portal frame with the joint checks', (tester) async {
    AppState.instance.project = Project(
      name: 'render',
      modules: {
        'app': {'language': 'ar', 'theme': 'dark'},
      },
    );
    tester.view.physicalSize = const Size(360, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('shot'),
        child: appFrame(const PortalFrameScreen()),
      ),
    );
    await tester.pumpAndSettle();
    // Declare the grade adequate, and make the column 250 mm wide: (أ) fails.
    await tester.tap(find.text('كافية'));
    await tester.pumpAndSettle();
    await shot(tester, 'portal-joint-checks.png');
  });

  testWidgets('a 250 mm column: (أ) fails and the verdict says so', (
    tester,
  ) async {
    AppState.instance.project = Project(
      name: 'render',
      modules: {
        'app': {'language': 'ar', 'theme': 'dark'},
      },
    );
    tester.view.physicalSize = const Size(360, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('shot'),
        child: appFrame(const PortalFrameScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('كافية'));
    await tester.pumpAndSettle();
    // The column's own width, the fifth number on the page.
    await tester.enterText(find.byType(TextField).at(4), '250');
    await tester.pumpAndSettle();
    await shot(tester, 'portal-joint-checks-fail.png');
  });

  testWidgets('a limited frame: s_o of 6-8-2-2-3 on 420 steel', (tester) async {
    AppState.instance.project = Project(
      name: 'render',
      modules: {
        'app': {'language': 'ar', 'theme': 'dark'},
      },
    );
    tester.view.physicalSize = const Size(360, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('shot'),
        child: appFrame(const PortalFrameScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('محدودة'));
    await tester.pumpAndSettle();
    // f_y is the tenth number on the page; the stirrup spacing is the last.
    await tester.enterText(find.byType(TextField).at(9), '420');
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '200');
    await tester.pumpAndSettle();
    await shot(tester, 'portal-joint-checks-limited.png');
  });
}
