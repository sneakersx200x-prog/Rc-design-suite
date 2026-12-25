@Tags(['golden'])
library;

// Two screens in English mode, as pictures, so a person can look at what an
// English reader is actually shown. Written to /downloads/english/.
//   flutter test test/english_shots_test.dart
//
// The mirror test says how many Arabic lines survive on an English screen; a
// count is not a picture, and the question here is what the reader sees.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/design/usage_guide_screen.dart';
import 'package:astruct/geotech_screen.dart';
import 'package:astruct/stairs_guide.dart';

import 'app_frame.dart';
import 'full_project_fixture.dart';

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
  for (final dir in ['/tmp/flutter', '/tmp/tc/flutter']) {
    final iconFile = File(
      '$dir/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (!iconFile.existsSync()) continue;
    final loader = FontLoader('MaterialIcons');
    loader.addFont(
      Future.value(ByteData.sublistView(iconFile.readAsBytesSync())),
    );
    await loader.load();
    break;
  }
}

void main() {
  setUpAll(_loadFonts);

  setUp(() {
    final p = fullFixtureProject();
    p.setValue('app', 'language', 'en');
    AppState.instance.project = p;
  });

  Future<void> shoot(WidgetTester tester, Widget screen, String name) async {
    tester.view.physicalSize = const Size(1080, 3600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('page'),
        child: appFrame(screen),
      ),
    );
    await tester.pumpAndSettle();
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('page')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1.5);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      expect(bytes, isNotNull);
      final dir = Directory('/downloads/english');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      final path = '${dir.path}/$name';
      File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
      // ignore: avoid_print
      print('english render: $path ${image.width}x${image.height}');
    });
  }

  testWidgets('the stairs guide in English', (tester) async {
    await shoot(tester, const UsageGuideScreen(guide: stairsGuide), 'guide.png');
  });

  testWidgets('the geotech screen in English', (tester) async {
    await shoot(tester, const GeotechScreen(), 'geotech.png');
  });
}
