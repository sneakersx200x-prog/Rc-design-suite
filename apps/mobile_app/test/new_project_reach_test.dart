import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/new_project_screen.dart';
import 'package:astruct/project_store.dart';

// "I cannot add a project" is the report. The screen scrolls, so the button is
// not missing; the question is whether a thumb reaches it with the keyboard up
// and the font large, which is how the phone is actually used.

Future<void> _open(WidgetTester t, {required double scale}) async {
  late Directory dir;
  late ProjectStore store;
  await t.runAsync(() async {
    dir = await Directory.systemTemp.createTemp('newproj');
    store = ProjectStore(root: dir);
  });
  addTearDown(() async => t.runAsync(() => dir.delete(recursive: true)));
  AppState.instance.store = store;
  AppState.instance.project = null;

  t.view.physicalSize = const Size(360 * 3, 640 * 3);
  t.view.devicePixelRatio = 3.0;
  t.view.viewInsets = const FakeViewPadding(bottom: 300 * 3);
  addTearDown(t.view.reset);

  await t.pumpWidget(
    MaterialApp(
      theme: buildAstructTheme(Brightness.dark),
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: NewProjectScreen(store: store),
    ),
  );
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  // The store holds a debounce timer: a test that ends with one
  // pending fails on its own timer, not on what it tested.
  tearDown(() {
    AppState.instance.store.dispose();
  });

  for (final scale in [1.0, 1.5]) {
    testWidgets('the create button can be pressed at scale $scale', (t) async {
      await _open(t, scale: scale);
      final button = find.text('Create the project');
      final reachable = button.hitTestable().evaluate().length;
      expect(
        reachable,
        1,
        reason:
            'the create button is not on the screen with the keyboard up '
            'at text scale $scale',
      );
    });
  }
}
