@Tags(['golden'])
library;

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/free_line_screen.dart';
import 'package:astruct/analysis/line_solver.dart';
import 'package:astruct/analysis/free_shape.dart';

Future<void> _loadFonts() async {
  const fonts = {
    'Manrope': 'Manrope.ttf',
    'NotoSansArabic': 'NotoSansArabic-Regular.ttf',
  };
  for (final e in fonts.entries) {
    final file = File('assets/fonts/${e.value}');
    if (!file.existsSync()) continue;
    final loader = FontLoader(e.key)
      ..addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

void main() {
  testWidgets('the influence panel on a drawn span', (tester) async {
    await _loadFonts();
    tester.view.physicalSize = const Size(1080, 5400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final draft = const LineDraft()
        .addNode(0, 0, support: SupportKind.pin)
        .addNode(6, 0, support: SupportKind.roller)
        .connect(0, 1);
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(
          key: key,
          child: FreeLineScreen(initial: draft),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('free-influence-shear')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('free-section-back')));
    await tester.pumpAndSettle();
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    late Uint8List bytes;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      bytes = data!.buffer.asUint8List();
      final out = File('/downloads/free_influence_kinds_360.png');
      await out.writeAsBytes(bytes);
      // ignore: avoid_print
      print('WROTE ${out.path} ${bytes.length}');
    });
    expect(bytes.lengthInBytes, greaterThan(1000));
  });
}
