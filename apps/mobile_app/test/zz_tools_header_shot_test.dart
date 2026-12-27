import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/tools_screen.dart';

import 'app_frame.dart';

void main() {
  for (final b in [Brightness.dark, Brightness.light]) {
    for (final lang in ['ar', 'en']) {
      testWidgets('tools header ${b.name} $lang', (t) async {
        t.view.physicalSize = const Size(360, 780);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final key = GlobalKey();
        await t.pumpWidget(
          RepaintBoundary(
            key: key,
            child: appFrame(const ToolsScreen(), brightness: b, language: lang),
          ),
        );
        await t.pump(const Duration(milliseconds: 400));
        await t.runAsync(() async {
          final r = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await r.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File('/downloads/hdr4-${b.name}-$lang.png')
              .writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      });
    }
  }
}
