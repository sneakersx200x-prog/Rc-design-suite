import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/footing_screen.dart';
import 'package:astruct/stairs_screen.dart';
import 'package:astruct/reports_screen.dart';
import 'package:astruct/slab_screen.dart';
import 'app_frame.dart';
import 'full_project_fixture.dart';

void main() {
  final shots = <String, (Widget, Brightness)>{
    'slabs-dark': (const SlabScreen(), Brightness.dark),
    'reports-dark': (const ReportsScreen(), Brightness.dark),
    'footings-dark': (const FootingScreen(), Brightness.dark),
    'stairs-dark': (const StairsScreen(), Brightness.dark),
    'reports-light': (const ReportsScreen(), Brightness.light),
  };
  for (final e in shots.entries) {
    testWidgets('bar on ${e.key}', (t) async {
      t.view.physicalSize = const Size(360, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      installFullProject(name: 'فيلا المعادي');
      addTearDown(clearFullProject);
      final key = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: appFrame(
            e.value.$1,
            brightness: e.value.$2,
            language: 'ar',
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 700));
      await t.runAsync(() async {
        final r =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await r.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          '${Directory.systemTemp.path}/bar19-${e.key}.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    });
  }
}
