// The AutoCAD page: the sheets the set builds, listed, and each one writable.
//
// The page is the only door to the DXF, so the test that matters is that it
// opens on a project and lists that project's sheets - not a table of names it
// carries of its own.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/cad_screen.dart';
import 'package:astruct/dxf/dxf_document.dart';
import 'package:astruct/dxf/shop_set.dart';
import 'package:astruct/project_store.dart';

import 'schedule_materials_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-cad-page');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
    AppState.instance.setLanguage('en');
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    if (await tmp.exists()) await tmp.delete(recursive: true);
    AppState.instance.store = ProjectStore();
    AppState.instance.project = null;
  });

  testWidgets('the page lists the sheets of the open project', (tester) async {
    projectWithMaterials();
    await tester.pumpWidget(const MaterialApp(home: CadScreen()));
    // The sheets are built from the project's engines on the first frame.
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));

    expect(find.textContaining('S-00'), findsWidgets);
    expect(find.textContaining('FOUNDATION PLAN'), findsWidgets);
    // The list scrolls: the last sheet is only built when it is reached, so
    // the test reaches it rather than asking the finder for the whole list.
    await tester.scrollUntilVisible(
      find.textContaining('BAR BENDING SCHEDULE'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('BAR BENDING SCHEDULE'), findsWidgets);
    // One button for the whole set, and it says how many sheets it writes.
    expect(find.textContaining('EXPORT THE WHOLE SET'), findsOneWidget);
  });

  testWidgets('paper and scale come from the same document the row exports', (
    tester,
  ) async {
    final doc = DxfDocument(
      paperWidthMm: 594,
      paperHeightMm: 420,
      plotScale: 75,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: CadScreen(
          buildSheets: () => <ShopSheetEntry>[
            (number: 'S-91', title: 'Test sheet', sheet: doc),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('A2 · 1:75'), findsOneWidget);
    expect(find.byKey(const ValueKey('cad-sheet-S-91')), findsOneWidget);
    expect(find.textContaining('Sample drawings'), findsOneWidget);
  });

  testWidgets('a failed sheet build can be retried without losing the page', (
    tester,
  ) async {
    var tries = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: CadScreen(
          buildSheets: () {
            if (++tries == 1) throw StateError('test failure');
            return const <ShopSheetEntry>[];
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('The drawing list could not be prepared.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('No drawings for this project yet'),
      findsOneWidget,
    );
    expect(tries, 2);
  });
}
