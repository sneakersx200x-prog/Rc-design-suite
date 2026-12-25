import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/design/project_data_screen.dart';

import 'app_frame.dart';
import 'full_project_fixture.dart';

void main() {
  for (final b in Brightness.values) {
    testWidgets('project data ${b.name}', (t) async {
      t.view.physicalSize = const Size(360, 1600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      installFullProject(name: 'فيلا المعادي');
      addTearDown(clearFullProject);
      final key = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: appFrame(
            const ProjectDataScreen(),
            brightness: b,
            language: 'ar',
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.runAsync(() async {
        final r =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await r.toImage(pixelRatio: 1);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File('${Directory.systemTemp.path}/dash-${b.name}.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    });
  }
}
