// Switching the language or the theme is not an edit to his building.
//
// He said the app hangs on the language switch and on the dark mode switch, and
// the cost was the same in both: the tap wrote the whole project file. The theme
// was moved to the small settings file; the language was not, so every tap on
// «العربية» encoded the project and queued a write of it.
//
// This guard holds the three switches the Settings screen offers - language,
// report language, theme - to the project file being left alone, and to the
// screen never flushing it on the frame of the tap.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_settings.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-switch-setting');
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

  Future<void> expectProjectUntouched(String name, void Function() tap) async {
    final p = await AppState.instance.store.create('مشروع');
    AppState.instance.project = p;
    final file = File('${tmp.path}/${p.fileName}');
    final beforeText = file.readAsStringSync();
    final before = file.statSync().modified;

    tap();
    await AppSettings.instance.settled();
    // The project write is on a 400 ms debounce; give it the time to land, so a
    // write that was merely late cannot pass this test.
    await Future<void>.delayed(const Duration(milliseconds: 600));

    expect(
      file.readAsStringSync(),
      beforeText,
      reason: '$name is a setting of the app, not an edit to the project',
    );
    expect(file.statSync().modified, before, reason: '$name wrote the project');
  }

  test('the language switch writes the setting, not the project', () async {
    await expectProjectUntouched(
      'the language switch',
      () => AppState.instance.setLanguage('ar'),
    );
    expect(AppSettings.instance['language'], 'ar');
    expect(AppState.instance.language, 'ar');
  });

  test(
    'the report language switch writes the setting, not the project',
    () async {
      await expectProjectUntouched(
        'the report language switch',
        () => AppState.instance.setDocumentLanguage('ar'),
      );
      expect(AppSettings.instance['documentLanguage'], 'ar');
    },
  );

  test('the theme switch writes the setting, not the project', () async {
    await expectProjectUntouched(
      'the theme switch',
      () => AppState.instance.setThemeMode('light'),
    );
    expect(AppSettings.instance['theme'], 'light');
  });

  test('only the interface language wakes pushed route builders', () {
    final state = AppState.instance;
    state.setLanguage('en');
    final before = state.languageRevision.value;
    state.setThemeMode('light');
    state.setDocumentLanguage('ar');
    state.setLanguage('en');
    expect(state.languageRevision.value, before);
    state.setLanguage('ar');
    expect(state.languageRevision.value, before + 1);
  });

  test('one tap bumps the revision once', () async {
    await AppState.instance.store.create('مشروع').then((p) {
      AppState.instance.project = p;
    });
    final before = AppState.instance.revision.value;
    AppState.instance.setLanguage('ar');
    expect(
      AppState.instance.revision.value - before,
      1,
      reason: 'the whole tree was rebuilt twice for one tap',
    );
  });
}
