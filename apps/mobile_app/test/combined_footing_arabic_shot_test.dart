@Tags(['golden'])
library;

// The combined footing screen in Arabic, as pictures: the design tab and the
// inputs tab.
//
// Its rows hand a label, a source and a state to the sheet as display
// parameters, and a display parameter prints as written. Written to
// /downloads/combined-footing-ar/.
//   flutter test test/combined_footing_arabic_shot_test.dart

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/combined_footing_project.dart';
import 'package:astruct/combined_footing_screen.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/l10n.dart';

import 'app_frame.dart';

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

  setUp(() {
    CombinedFootingProject.resetShared();
    FootingsProject.resetShared();
  });

  Future<void> shoot(WidgetTester t, String name) async {
    final boundary = t.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('page')),
    );
    await t.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2.0);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      expect(bytes, isNotNull);
      final dir = Directory('/downloads/combined-footing-ar');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      final path = '${dir.path}/$name';
      File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
      // ignore: avoid_print
      print('combined footing render: $path ${image.width}x${image.height}');
      expect(File(path).lengthSync(), greaterThan(20000));
    });
  }

  testWidgets('the combined footing sheet in Arabic', (t) async {
    t.view.physicalSize = const Size(1080, 4200);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('page'),
        child: appFrame(const CombinedFootingScreen(), language: 'ar'),
      ),
    );
    await t.pumpAndSettle();
    await shoot(t, 'design.png');

    await t.tap(find.text(tr('INPUTS')).first);
    await t.pumpAndSettle();
    await shoot(t, 'inputs.png');
  });
}
