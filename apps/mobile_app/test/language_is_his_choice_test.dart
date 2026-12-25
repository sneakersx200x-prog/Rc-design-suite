// The language is his, and it stays his.
//
// His complaint, 25 Dec 2026: «اللغة بتتغير بالعافيه». Two halves to it.
//
// The language was stored in the open project and read back out of the project
// every time one was opened, created or started. The app's own settings file -
// where the theme and the report's language already lived - was never read at
// startup, so every write into it went nowhere and the project's value was the
// only thing left to read. Open another project, create one, or open the app on
// a project that had been saved in the other language, and the interface came
// back in a language he had not chosen.
//
// The other half is direction and words being decided somewhere that is not his
// choice at all: the drawer's three headings asked the framework's locale, and
// three screens were handed a fixed right-to-left box, so a reader who chose
// English got English words in a mirrored Arabic-shaped layout.
//
// These tests hold both halves. The choice is written where the app reads it at
// startup, a restart opens on it, and nothing else changes it behind his back.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_settings.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/design/module_nav.dart';
import 'package:astruct/l10n.dart';
import 'package:astruct/project_store.dart';

/// The app closing and opening again: the same folder on disk, nothing left in
/// memory. Every restart in these tests goes through this, because a test that
/// kept the singleton would pass without the file ever being read.
Future<void> restart(Directory tmp) async {
  AppSettings.instance.resetForTest();
  AppSettings.instance.overrideDir = tmp;
  await AppSettings.instance.load();
  AppState.instance.project = null;
  AppState.instance.adoptStoredTheme();
  AppState.instance.adoptStoredLanguage();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-language');
    AppSettings.instance.resetForTest();
    AppSettings.instance.overrideDir = tmp;
    await AppSettings.instance.load();
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
  });

  tearDown(() async {
    AppState.instance.setLanguage('en');
    AppState.instance.store.dispose();
    AppState.instance.project = null;
    AppSettings.instance.resetForTest();
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  test('Arabic chosen is the language the next launch opens on', () async {
    AppState.instance.setLanguage('ar');
    await AppSettings.instance.settled();

    await restart(tmp);

    expect(AppState.instance.language, 'ar');
    expect(isArabic, isTrue);
    expect(tr('Settings'), 'الإعدادات');
  });

  test('English chosen is the language the next launch opens on', () async {
    AppState.instance.setLanguage('ar');
    await AppSettings.instance.settled();
    AppState.instance.setLanguage('en');
    await AppSettings.instance.settled();

    await restart(tmp);

    expect(AppState.instance.language, 'en');
    expect(isArabic, isFalse);
    expect(tr('Settings'), 'Settings');
  });

  test('the choice is in the app settings file, not in his building', () async {
    final p = await AppState.instance.store.create('مشروع');
    AppState.instance.project = p;

    AppState.instance.setLanguage('ar');
    await AppSettings.instance.settled();

    expect(AppSettings.instance['language'], 'ar');
  });

  test('opening another project does not change the language', () async {
    final first = await AppState.instance.store.create('الأول');
    AppState.instance.project = first;
    AppState.instance.setLanguage('ar');
    await AppSettings.instance.settled();

    // A project saved by an older build, carrying the other language.
    final second = await AppState.instance.store.create('الثاني');
    second.setValue('app', 'language', 'en');
    await AppState.instance.store.save(second);

    await AppState.instance.openProject(second);

    expect(AppState.instance.language, 'ar');
  });

  test('creating a project does not change the language', () async {
    AppState.instance.setLanguage('ar');
    await AppSettings.instance.settled();

    await AppState.instance.createProject(
      name: 'جديد',
      xSpans: const <double>[5, 5],
      ySpans: const <double>[6],
      floors: 3,
      storeyHeightM: 3.1,
    );

    expect(AppState.instance.language, 'ar');
  });

  test('a project saved before the move still seeds the first launch', () async {
    // The language used to live in the project. A phone that has never been
    // told a language reads the one the open project carries, so the move does
    // not open an Arabic project in English.
    final p = await AppState.instance.store.create('مشروع');
    p.setValue('app', 'language', 'ar');
    await AppState.instance.store.save(p);

    AppSettings.instance.resetForTest();
    AppSettings.instance.overrideDir = tmp;
    await AppSettings.instance.load();
    AppState.instance.project = p;
    AppState.instance.adoptStoredLanguage();

    expect(AppState.instance.language, 'ar');
  });

  test('the theme comes back with the language, from the same file', () async {
    AppState.instance.setThemeMode('light');
    AppState.instance.setLanguage('ar');
    await AppSettings.instance.settled();

    await restart(tmp);

    expect(AppState.instance.themeMode, 'light');
    expect(AppState.instance.language, 'ar');
  });

  testWidgets('the drawer groups are in the language he chose', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) {
            context = c;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    // The framework's own locale here is English; the app's language is not.
    AppState.instance.setLanguage('ar');
    expect(NavGroup.modules.label(context), 'الموديولات');
    expect(NavGroup.tools.label(context), 'الأدوات');

    AppState.instance.setLanguage('en');
    expect(NavGroup.modules.label(context), 'MODULES');
    expect(NavGroup.tools.label(context), 'TOOLS');
  });

  testWidgets('a restart opens the app in his language, in his direction', (
    tester,
  ) async {
    // The one line the app root installs above the navigator (main.dart): the
    // direction follows the language, and the language is his. The whole app is
    // not pumped here - its launch asks the network for the newest release, and
    // its home screen is a render of its own with tests of its own.
    Future<TextDirection> directionAfterRestart() async {
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => Directionality(
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            child: child ?? const SizedBox.shrink(),
          ),
          home: const SizedBox.shrink(key: ValueKey<String>('probe')),
        ),
      );
      await tester.pump();
      return Directionality.of(
        tester.element(find.byKey(const ValueKey<String>('probe'))),
      );
    }

    // The file round-trip is real I/O, and a widget test's clock does not run
    // real I/O: `runAsync` is where a write is allowed to land.
    await tester.runAsync(() async {
      AppState.instance.setLanguage('ar');
      await AppSettings.instance.settled();
      await restart(tmp);
    });
    expect(await directionAfterRestart(), TextDirection.rtl);

    await tester.runAsync(() async {
      AppState.instance.setLanguage('en');
      await AppSettings.instance.settled();
      await restart(tmp);
    });
    expect(await directionAfterRestart(), TextDirection.ltr);
  });
}
