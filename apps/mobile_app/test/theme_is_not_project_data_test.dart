// The theme is a setting of the app, not a number of his building.
//
// Switching dark to light used to write the whole project file, on the frame
// the palette changed: that is where the switch's delay came from. It is now
// one small file of its own, and the project is not touched at all.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_settings.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;
  late ProjectStore store;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-theme-setting');
    AppSettings.instance.resetForTest();
    AppSettings.instance.overrideDir = tmp;
    await AppSettings.instance.load();
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    AppSettings.instance.resetForTest();
    AppState.instance.project = null;
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  test(
    'changing the theme writes the setting and leaves the project alone',
    () async {
      final p = await AppState.instance.store.create('مشروع');
      AppState.instance.project = p;
      final file = File('${tmp.path}/${p.fileName}');
      final before = file.statSync().modified;
      final beforeText = file.readAsStringSync();

      AppState.instance.setThemeMode('light');
      await AppSettings.instance.settled();

      expect(AppSettings.instance['theme'], 'light');
      expect(
        file.readAsStringSync(),
        beforeText,
        reason: 'a theme tap is not an edit to the project',
      );
      expect(file.statSync().modified, before);
    },
  );

  test('the theme comes back after a reload', () async {
    AppState.instance.setThemeMode('light');
    await AppSettings.instance.settled();

    AppSettings.instance.resetForTest();
    AppSettings.instance.overrideDir = tmp;
    await AppSettings.instance.load();
    expect(AppSettings.instance['theme'], 'light');
  });
}
