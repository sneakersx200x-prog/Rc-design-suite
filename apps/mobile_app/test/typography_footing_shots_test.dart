// The footings screen, as pictures, at a real phone size, in Arabic.
//
// The screen the reader asked for by name. Written to
// /downloads/typo/<tag>/footing-<theme>.png.
//   TYPO_TAG=tip flutter test test/typography_footing_shots_test.dart
@Tags(['golden'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/footing_screen.dart';

import 'app_frame.dart';
import 'full_project_fixture.dart';

void main() {
  final tag = Platform.environment['TYPO_TAG'] ?? 'shot';

  setUp(enterDesignInputs);

  // The test runner draws with no font of its own, so a shot taken without
  // these is a page of empty boxes - a picture of the absence of a font, not
  // of the type. Every face the app chains has to be here or the shot lies.
  setUpAll(() async {
    for (final e in {
      'IBMPlexSansArabic': [
        'assets/fonts/IBMPlexSansArabic-Regular.ttf',
        'assets/fonts/IBMPlexSansArabic-Medium.ttf',
        'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
        'assets/fonts/IBMPlexSansArabic-Bold.ttf',
      ],
      'NotoSansArabic': ['assets/fonts/NotoSansArabic-Regular.ttf'],
      'NotoSansMath': ['assets/fonts/NotoSansMath-Regular.ttf'],
      'Manrope': ['assets/fonts/Manrope.ttf'],
      'MaterialIcons': ['/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'],
    }.entries) {
      final loader = FontLoader(e.key);
      var any = false;
      for (final path in e.value) {
        final f = File(path);
        if (!f.existsSync()) continue;
        any = true;
        loader.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      }
      if (any) await loader.load();
    }
  });

  Future<void> shot(WidgetTester t, String name) async {
    final boundary = t.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('page')),
    );
    final image = await boundary.toImage(pixelRatio: 3.0);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory('/downloads/typo/$tag')..createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  }

  for (final theme in ['dark', 'light']) {
    testWidgets('footings arabic $theme', (t) async {
      final p = fullFixtureProject();
      p.setValue('app', 'language', 'ar');
      p.setValue('app', 'theme', theme);
      AppState.instance.project = p;
      AppState.instance.revision.value++;
      t.view.physicalSize = const Size(1080, 2600);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        RepaintBoundary(
          key: const ValueKey('page'),
          child: appFrame(
            const FootingScreen(),
            language: 'ar',
            brightness: theme == 'light' ? Brightness.light : Brightness.dark,
          ),
        ),
      );
      await t.pumpAndSettle();
      await shot(t, 'footing-$theme');
    });
  }
}
