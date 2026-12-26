@Tags(['golden'])
library;

// The strings that were still English on an Arabic sheet, as pictures.
//
// Each was a `tr()` with no dictionary entry, so it printed the English it was
// written in, or an English key with an Arabic letter inside it, which the
// dictionary guard cannot see. The screens are tall and a page-sized shot of
// them stalls the test, so each case reads the widget's own rectangle first and
// the band around it is cropped out of the page image.
//   flutter test test/en_mixed_arabic_shot_test.dart

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/charts_design_iso.dart';
import 'package:astruct/charts_screen.dart';
import 'package:astruct/portal_frame_screen.dart';
import 'package:astruct/punching_screen.dart';

import 'app_frame.dart';
import 'small_project_fixture.dart';

Future<void> _loadFonts() async {
  for (final e in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'NotoSansMath': 'assets/fonts/NotoSansMath-Regular.ttf',
    'MaterialIcons': 'test/fixtures/fonts/MaterialIcons-Regular.otf',
  }.entries) {
    final f = File(e.value);
    if (!f.existsSync()) continue;
    final l = FontLoader(e.key);
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await l.load();
  }
}

void main() {
  setUpAll(_loadFonts);
  setUp(installSmallProject);
  tearDown(clearSmallProject);

  Future<void> boot(WidgetTester t, Widget screen) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('page'),
        child: appFrame(screen, language: 'ar'),
      ),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
  }

  Future<void> scrollTo(WidgetTester t, Finder target, {int steps = 30}) async {
    for (var i = 0; i < steps && target.evaluate().isEmpty; i++) {
      await t.drag(find.byType(Scrollable).first, const Offset(0, -240));
      await t.pump();
    }
    await t.pump(const Duration(milliseconds: 200));
  }

  Future<void> shoot(WidgetTester t, Finder target, String name) async {
    expect(target, findsWidgets, reason: 'the string has to be on the sheet');
    // ignore: avoid_print
    print('band $name: ${t.getRect(target.first)}');
    final boundary = t.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('page')),
    );
    await t.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2.0);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      expect(bytes, isNotNull);
      final dir = Directory('/downloads/en-mixed-ar');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      final path = '${dir.path}/$name';
      File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
      // ignore: avoid_print
      print('page $name: $path ${image.width}x${image.height}');
    });
  }

  testWidgets('punching: the chain rows in Arabic', (t) async {
    await boot(t, const PunchingScreen());
    final fields = find.byType(TextField);
    // ignore: avoid_print
    print('punch fields: ${fields.evaluate().length}');
    if (fields.evaluate().length > 3) {
      // A typed force below what the chain carries: that is the state the
      // second row - the unsafe one - is printed in.
      await t.enterText(fields.at(3), '10');
      await t.pump();
    }
    final target = find.textContaining('من السلسلة');
    // ignore: avoid_print
    print('chain rows: ${target.evaluate().length}');
    await scrollTo(t, target, steps: 6);
    await shoot(t, target, 'punching.png');
    // The field's cursor blinks on a timer that outlives the test: drop the
    // focus and let the frame pass, or the run ends on a pending timer.
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('portal frame: the stirrup note in Arabic', (t) async {
    await boot(t, const PortalFrameScreen());
    final target = find.textContaining('6-8-2-2-3');
    await scrollTo(t, target);
    await shoot(t, target, 'portal-frame.png');
  });

  testWidgets('charts: the room says it is designing, in Arabic', (t) async {
    // The design runs on its own isolate, which a widget test's clock never
    // starts; the room holds its waiting line, and that is the frame this shot
    // is of.
    chartsDesignInline = false;
    chartsDesignStall = true;
    resetChartsDesignCacheForTest();
    await boot(t, const ChartsScreen());
    final target = find.textContaining('بيتصمّم');
    await shoot(t, target, 'charts-designing.png');
    // The room waits eight seconds before it designs here instead; those eight
    // seconds are on the test's clock, and the test does not end until they do.
    chartsDesignStall = false;
    await t.pump(const Duration(seconds: 9));
    await t.pump();
    resetChartsDesignCacheForTest();
  });
}
