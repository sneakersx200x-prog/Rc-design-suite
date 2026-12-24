import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/wall_engine.dart';
import 'package:astruct/walls_screen.dart';
import 'package:astruct/walls_store.dart';

/// Seeding for a test: rows go in one at a time, through the only writer the
/// app has, so a test cannot set up a state the app could not reach.
void seedWalls(List<WallInput> walls) {
  for (final w in walls) {
    saveWallRow(w);
  }
}

// The wall editor, walked the way a phone walks it: a project with no walls,
// add one, and check what reached the store, not what the screen looked like.
// A row that appears on the screen and not in the file is the failure this test
// exists to catch, because the sheet in the set reads the file.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory docs;
  late ProjectStore store;

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('astruct-walls');
    store = ProjectStore(docsRoot: docs);
    AppState.instance.store = store;
    await AppState.instance.createProject(
      name: 'Editor test',
      xSpans: const [5, 5],
      ySpans: const [6, 6],
      floors: 2,
      storeyHeightM: 3.0,
    );
  });

  tearDown(() async {
    store.dispose();
    if (await docs.exists()) await docs.delete(recursive: true);
  });

  List<Map<String, dynamic>> held() {
    final raw = AppState.instance.text('walls', 'list', '');
    if (raw.trim().isEmpty) return const [];
    final list = jsonDecode(raw) as List;
    return [for (final e in list) (e as Map).cast<String, dynamic>()];
  }

  testWidgets('a wall typed in the editor reaches the project file', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: WallsScreen()));
    await tester.pumpAndSettle();

    // The project holds no walls, so the screen shows the demo set and says so.
    expect(find.textContaining('demo set'), findsOneWidget);

    // The list is long and lazy, so the button at its foot is not built until
    // the list is dragged to it.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    // In a project with no walls the button offers the first one, because the
    // four rows on the screen are the demo set and not his building.
    expect(find.text('Add your first wall'), findsOneWidget);
    await tester.tap(find.text('Add your first wall'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    expect(
      fields,
      findsNWidgets(23),
      reason:
          'name, the ten sheet inputs, qU, the clear storey height hu, the four '
          'that place the wall in the plan, and the four that the seismic '
          'minimums of 6-8-3-3 need. 23, not the 22 the seismic branch '
          'expected: that branch had no hu field, and the merge kept both it '
          'and the four seismic ones',
    );
    await tester.enterText(fields.at(1), '250'); // t
    await tester.enterText(fields.at(2), '4000'); // L
    await tester.enterText(fields.at(3), '3000'); // H
    // 4 to 7 are where the wall stands, and this wall is typed without one.
    await tester.enterText(fields.at(8), '3000'); // Lf
    await tester.enterText(fields.at(9), '1'); // bracing
    await tester.enterText(fields.at(10), '0.6'); // rho
    await tester.enterText(fields.at(11), '1200'); // Pu
    // 17 to 22 are the bar diameter and the spacing the seismic minimums of
    // 6-8-3-3 ask for, added after k. The seismic branch numbered these 16 to
    // 21 because it had no hu field; hu now sits at 15, above k, so the whole
    // tail moved by one. A blank stays blank here too.
    await tester.enterText(fields.at(17), '12'); // vertical bar, mm
    await tester.enterText(fields.at(18), '200'); // vertical spacing, mm
    await tester.enterText(fields.at(21), '4'); // concentrated bars, each end
    await tester.enterText(fields.at(22), '16'); // their diameter, mm
    await tester.pumpAndSettle();

    // The editor grew a support-case choice, so its foot is below the fold.
    await tester.ensureVisible(find.text('Save the wall'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save the wall'));
    await tester.pumpAndSettle();

    final rows = held();
    expect(rows.length, 1, reason: 'one wall, written to walls/list');
    expect(rows.single['t'], 250);
    expect(rows.single['L'], 4000);
    expect(rows.single['Pu'], 1200);
    // The two numbers 6-8-3-3-1 needs and a steel percentage does not give
    // reach the file, and the two nobody typed stay blank.
    expect(rows.single['barDia'], 12);
    expect(rows.single['barSpacing'], 200);
    expect(rows.single['endBars'], 4);
    expect(rows.single['endBarDia'], 16);
    expect(rows.single['hBarDia'], isNull);
    expect(rows.single['hBarSpacing'], isNull);
    // A field left blank stays blank, not zero.
    expect(rows.single['M2'], isNull);
    // And a wall typed with no place carries none, so the 3D draws no wall for
    // it rather than putting it somewhere.
    expect(rows.single.containsKey('x0'), isFalse);

    // And the screen stops calling the rows the demo set.
    expect(find.textContaining('demo set'), findsNothing);
  });

  testWidgets('deleting the last wall leaves a project with none, not a demo', (
    tester,
  ) async {
    seedWalls([
      const WallInput(
        id: 'W1',
        t: 200,
        length: 3000,
        height: 3000,
        lf: 3000,
        puKn: 800,
        k: 0.8,
      ),
    ]);
    await tester.pumpWidget(const MaterialApp(home: WallsScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('W1').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(held(), isEmpty);
    expect(find.textContaining('holds no walls'), findsOneWidget);
  });
}
