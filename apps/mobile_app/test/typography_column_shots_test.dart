// The columns sheet, as pictures, at a real phone size, in Arabic.
//
// The screen that carried the most line heights of any in the app (32), so it
// is where the Arabic line box can be seen and not only counted. Written to
// /downloads/typo/<tag>/column-<theme>.png.
//   TYPO_TAG=after flutter test test/typography_column_shots_test.dart
@Tags(['golden'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';

void main() {
  final tag = Platform.environment['TYPO_TAG'] ?? 'shot';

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
    testWidgets('columns arabic $theme', (t) async {
      AppState.instance.project = Project(
        name: 'r',
        modules: {
          'app': {'language': 'ar', 'theme': theme},
        },
      );
      AppState.instance.revision.value++;
      t.view.physicalSize = const Size(1080, 2600);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        RepaintBoundary(
          key: const ValueKey('page'),
          child: appFrame(
            const ColumnScreen(),
            language: 'ar',
            brightness: theme == 'light' ? Brightness.light : Brightness.dark,
          ),
        ),
      );
      await t.pumpAndSettle();
      await shot(t, 'column-$theme');
    });
  }
}
