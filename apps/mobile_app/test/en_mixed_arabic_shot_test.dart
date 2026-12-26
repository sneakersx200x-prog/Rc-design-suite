@Tags(['golden'])
library;

// The portal frame's stirrup note, in Arabic, as a picture.
//
// It was one English key with an Arabic letter inside it - «6-8-2-2-3 (أ)» -
// so the sheet printed a half-translated sentence and the dictionary guard
// could not see it. The clause is a slot now.
//   flutter test test/en_mixed_arabic_shot_test.dart

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/portal_frame_screen.dart';

import 'app_frame.dart';

Future<void> _loadFonts() async {
  for (final e in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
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

  testWidgets('portal frame: the stirrup note in Arabic', (t) async {
    // The grades only: the sheet refuses without them, and the inputs - with
    // this note - are what a project with grades draws.
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('stirrup note shot');
    p.setValue('slab', 'fcu', 35.0);
    p.setValue('slab', 'fy', 460.0);

    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('page'),
        child: appFrame(const PortalFrameScreen(), language: 'ar'),
      ),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));

    final target = find.textContaining('6-8-2-2-3');
    for (var i = 0; i < 30 && target.evaluate().isEmpty; i++) {
      await t.drag(find.byType(Scrollable).first, const Offset(0, -240));
      await t.pump();
    }
    await t.pump(const Duration(milliseconds: 200));
    expect(target, findsWidgets, reason: 'the note has to be on the sheet');
    // ignore: avoid_print
    print('band: ${t.getRect(target.first)}');

    final boundary = t.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('page')),
    );
    await t.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2.0);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final dir = Directory('/downloads/en-mixed-ar');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      final path = '${dir.path}/portal-frame.png';
      File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
      // ignore: avoid_print
      print('page: $path ${image.width}x${image.height}');
    });
  });
}
