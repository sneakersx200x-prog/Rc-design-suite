// His words: "مش عارف أضيف مشروع" - he cannot add a project. This walks the
// screen the way a phone does and asserts what reached the disk, not what the
// screen looked like. The tap is on the button widget, not on a piece of text.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/new_project_screen.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/storage/project_files.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory docs;
  late ProjectStore store;

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('astruct-new-project');
    store = ProjectStore(docsRoot: docs);
    AppState.instance.store = store;
  });

  tearDown(() async {
    store.dispose();
    if (await docs.exists()) await docs.delete(recursive: true);
  });

  testWidgets('the Create button writes a project to the disk', (tester) async {
    await tester.pumpWidget(MaterialApp(home: NewProjectScreen(store: store)));
    await tester.pump();

    // The name field opens empty and a name is required: a project with no
    // name is not a project, and the field used to be pre-filled with
    // "مشروع جديد" so typing into it appended instead of replacing.
    await tester.enterText(find.byType(TextField).first, 'مشروع الاختبار');
    await tester.pump();

    final button = find.byType(FilledButton);
    expect(button, findsOneWidget, reason: 'one create control on the form');
    expect(
      tester.widget<FilledButton>(button).onPressed,
      isNotNull,
      reason: 'the button must be live before anything is tapped',
    );

    await tester.ensureVisible(button);
    await tester.pump();
    // The tap starts real file I/O, which does not run on the test's fake
    // clock, so the tap itself is made inside runAsync.
    await tester.runAsync(() async {
      await tester.tap(button);
      // Wait for the file, not for a stopwatch: a fixed delay is a race with
      // the disk, and a loaded CI runner lost it once. The assertion is the
      // same, and the check is not weakened, only given the time it needs.
      final deadline = DateTime.now().add(const Duration(seconds: 10));
      while (DateTime.now().isBefore(deadline)) {
        final list = await store.list();
        if (list.isNotEmpty) {
          final f = File(
            '${docs.path}/astruct-projects/${list.single.fileName}',
          );
          if (await f.exists() && (await f.readAsString()).contains('xSpans'))
            return;
        }
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await tester.pump();

    // The write is real I/O and does not run on the test's fake clock.
    final saved = (await tester.runAsync(() => store.list()))!;
    expect(saved, isNotEmpty, reason: 'the project must reach the disk');
    expect(saved.single.name, isNotEmpty);
    final raw = (await tester.runAsync(
      () =>
          File('${docs.path}/astruct-projects/${saved.single.fileName}')
              .readAsString(),
    ))!;
    expect(
      raw.contains('xSpans'),
      isTrue,
      reason: 'the geometry must be in the file',
    );
  });

  testWidgets('an empty name is refused, and the button comes back', (
    tester,
  ) async {
    await tester.pumpWidget(MaterialApp(home: NewProjectScreen(store: store)));
    await tester.pump();

    await tester.enterText(find.byType(TextField).first, '   ');
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(find.textContaining('needs a name'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
      reason: 'a refused create must leave the button usable',
    );
    final saved = (await tester.runAsync(() => store.list()))!;
    expect(saved, isEmpty);
  });

  testWidgets('a write that fails says so and gives the button back', (
    tester,
  ) async {
    // A store whose storage refuses: the same failure a locked device or a
    // browser without storage produces, raised by the store so the screen's own
    // job - report it and give the button back - is what is under test.
    final broken = _RefusingStore();

    await tester.pumpWidget(MaterialApp(home: NewProjectScreen(store: broken)));
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, 'مشروع الاختبار');
    await tester.pump();
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.pump();
    await tester.runAsync(() async {
      await tester.tap(find.byType(FilledButton));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pump();

    expect(
      find.textContaining('Could not save the project'),
      findsOneWidget,
      reason: 'a failed save must not leave the screen on Saving... with no message',
    );
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
    broken.dispose();
  });
}

/// A store that cannot open its storage at all.
class _RefusingStore extends ProjectStore {
  @override
  Future<ProjectFiles> directory() async => throw StorageFailure(
    'find a folder the app can write to',
    '(none)',
    'refused',
  );
}
