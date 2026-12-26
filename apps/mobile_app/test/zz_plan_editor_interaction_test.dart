@Tags(['golden'])
library;

// The drawing responds: a member tapped on the sheet is lit in the list beside
// it, a row tapped in the list is lit on the sheet, a length typed is a wall
// that moved, a tap on the building picks the member it landed on, and the 3D
// turns under the hand. The pictures beside the assertions are the screen
// itself, before and after each interaction, because a screen that responds is
// a thing seen and not a thing described.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/design/building_3d.dart';
import 'package:astruct/plan_editor/plan_canvas.dart';
import 'package:astruct/plan_editor/plan_doc.dart';
import 'package:astruct/plan_editor/plan_editor_screen.dart';
import 'package:astruct/plan_editor/plan_members_panel.dart';
import 'package:astruct/design/tokens.dart';

Future<void> _loadFonts() async {
  const fonts = {
    'Manrope': 'Manrope.ttf',
    'NotoSansArabic': 'NotoSansArabic-Regular.ttf',
  };
  for (final e in fonts.entries) {
    final file = File('assets/fonts/${e.value}');
    if (!file.existsSync()) continue;
    final loader = FontLoader(e.key)
      ..addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

Future<void> _pump(
  WidgetTester tester, {
  ValueChanged<PlanDoc>? onChanged,
}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => SheetScope(
        palette: SheetPalette.dark,
        child: child ?? const SizedBox.shrink(),
      ),
      home: PlanEditorScreen(initial: PlanDoc.empty, onChanged: onChanged),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 40));
  await tester.pump(const Duration(milliseconds: 40));
}

Offset _screenOf(WidgetTester tester, Offset model) {
  final rect = tester.getRect(find.byType(PlanCanvas));
  final vp = tester.widget<PlanCanvas>(find.byType(PlanCanvas)).viewport;
  return rect.topLeft + vp.toScreen(model);
}

Future<void> _wall(WidgetTester tester, Offset a, Offset b) async {
  await tester.tap(find.text('WALL'));
  await tester.pump();
  await tester.tapAt(_screenOf(tester, a));
  await tester.pump();
  await tester.tapAt(_screenOf(tester, b));
  await tester.pump();
}

/// The sheet is fitted again a frame after it changes size, and the picture is
/// read after that frame: a tap aimed at a drawing that is still moving lands
/// on the old view.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 40));
  }
}

PlanDoc _doc(WidgetTester tester) =>
    tester.widget<PlanCanvas>(find.byType(PlanCanvas)).doc;

String? _picked(WidgetTester tester) =>
    tester.widget<PlanCanvas>(find.byType(PlanCanvas)).selectedId;

const _loop = [
  Offset(0, 0),
  Offset(9, 0),
  Offset(9, 5),
  Offset(4, 5),
  Offset(4, 8),
  Offset(0, 8),
  Offset(0, 0),
];

Future<void> _drawL(WidgetTester tester) async {
  for (var i = 0; i < _loop.length - 1; i++) {
    await _wall(tester, _loop[i], _loop[i + 1]);
  }
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('a member picked on the sheet is picked in the list', (
    tester,
  ) async {
    await _pump(tester);
    await _drawL(tester);
    await tester.tap(find.text('COLUMN'));
    await tester.pump();
    await tester.tapAt(_screenOf(tester, const Offset(9, 5)));
    await tester.pump();

    // The list beside the sheet, opened from the bar.
    await tester.tap(find.byIcon(Icons.view_list_outlined));
    await _settle(tester);
    expect(find.byType(PlanMembersPanel), findsOneWidget);
    expect(
      find.text(_doc(tester).walls.first.id),
      findsOneWidget,
      reason: 'every wall on the sheet has a row in the list',
    );

    await expectLater(
      find.byType(PlanEditorScreen),
      matchesGoldenFile('goldens/proof_members_before.png'),
    );

    // A row tapped is the member picked on the sheet.
    final id = _doc(tester).walls[2].id;
    await tester.tap(
      find.descendant(
        of: find.byType(PlanMembersPanel),
        matching: find.text(id),
      ),
    );
    await tester.pump();
    expect(_picked(tester), id, reason: 'the sheet picks what the list picks');

    await expectLater(
      find.byType(PlanEditorScreen),
      matchesGoldenFile('goldens/proof_members_after.png'),
    );

    // The other way: a member tapped on the sheet is the row lit in the list.
    final first = _doc(tester).walls.first;
    await tester.tap(find.text('SELECT'));
    await tester.pump();
    await tester.tapAt(_screenOf(tester, first.mid));
    await tester.pump();
    expect(
      _picked(tester),
      first.id,
      reason: 'the list picks what the sheet picks',
    );
    expect(
      find.descendant(
        of: find.byType(PlanMembersPanel),
        matching: find.text(first.id),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a length typed in the list is a wall that moved', (
    tester,
  ) async {
    PlanDoc? written;
    await _pump(tester, onChanged: (d) => written = d);
    await _wall(tester, const Offset(0, 0), const Offset(6, 0));
    await _wall(tester, const Offset(0, 0), const Offset(0, 4));

    await tester.tap(find.byIcon(Icons.view_list_outlined));
    await _settle(tester);

    final before = _doc(tester).walls.first;
    await tester.tap(find.text('SELECT'));
    await tester.pump();
    await tester.tapAt(_screenOf(tester, before.mid));
    await tester.pump();
    expect(_picked(tester), before.id);

    // The dimension is a field: 6000 becomes 9000 and the end of the wall is
    // nine metres from its start, on the same line.
    await tester.enterText(
      find.descendant(
        of: find.byType(PlanMembersPanel),
        matching: find.byType(TextField),
      ),
      '9000',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await _settle(tester);

    final after = _doc(tester).runById(before.id)!;
    expect(after.lengthM, closeTo(9.0, 1e-6), reason: 'the wall is 9 m long');
    expect(after.a, before.a, reason: 'the end drawn first stays put');
    expect(after.b.dy, closeTo(before.b.dy, 1e-9), reason: 'on the same line');
    expect(
      written?.runById(before.id)?.lengthM,
      closeTo(9.0, 1e-6),
      reason: 'the drawing that is saved is the drawing that moved',
    );

    await expectLater(
      find.byType(PlanEditorScreen),
      matchesGoldenFile('goldens/proof_members_dimension.png'),
    );
  });

  testWidgets('the sheet says how to keep the drawing, and the 3D picks', (
    tester,
  ) async {
    await _pump(tester);
    await _wall(tester, const Offset(0, 0), const Offset(6, 0));
    await _wall(tester, const Offset(6, 0), const Offset(6, 4));
    await _wall(tester, const Offset(6, 4), const Offset(0, 4));
    await _wall(tester, const Offset(0, 4), const Offset(0, 0));

    // No project open: the note is not the end of the road, it carries the way
    // out, and the sheet says so in the same line.
    expect(
      find.textContaining('no project open: the wall is not saved yet'),
      findsOneWidget,
    );
    expect(find.text('Make a project'), findsOneWidget);

    // The floor he closed is a row in the list beside the sheet, and it says
    // what it is: the drawing's answer, not an element to pick.
    await tester.tap(find.byIcon(Icons.view_list_outlined));
    await _settle(tester);
    // The list is a list: the floor's row is under the storey's members, and a
    // row that is not on the strip yet is scrolled to before it is read.
    await tester.dragUntilVisible(
      find.text('closed outline'),
      find.byType(ListView).last,
      const Offset(0, -40),
    );
    await _settle(tester);
    expect(find.text('closed outline'), findsOneWidget);

    // The direction a hand tries first: a tap on the building picks the member.
    await tester.tap(find.byIcon(Icons.view_in_ar_outlined));
    await _settle(tester);
    final rect = tester.getRect(find.byType(Building3D));
    final ids = {
      for (final r in _doc(tester).runs) r.id,
      for (final c in _doc(tester).columns) c.id,
    };
    String? picked;
    for (var fx = 0.3; fx <= 0.7 && picked == null; fx += 0.1) {
      for (var fy = 0.4; fy <= 0.8 && picked == null; fy += 0.1) {
        await tester.tapAt(
          Offset(rect.left + rect.width * fx, rect.top + rect.height * fy),
        );
        await tester.pump();
        final sel = _picked(tester);
        if (sel != null && ids.contains(sel)) picked = sel;
      }
    }
    expect(
      picked,
      isNotNull,
      reason: 'a tap on the building picks the member it landed on',
    );
    expect(
      find.descendant(
        of: find.byType(PlanMembersPanel),
        matching: find.text(picked!),
      ),
      findsOneWidget,
      reason: 'and the list shows what the building picked',
    );
  });

  testWidgets('a hole on the sheet is a row in the list', (tester) async {
    // The rows of the list are built from the drawing's own elements, so the
    // hole is put on a drawing rather than drawn through a screen that needs a
    // project to keep one: what is read here is the list, not the store.
    final doc = PlanDoc.empty
        .addWall(const Offset(0, 0), const Offset(6, 0), thicknessM: 0.25)
        .addWall(const Offset(6, 0), const Offset(6, 4), thicknessM: 0.25)
        .addWall(const Offset(6, 4), const Offset(0, 4), thicknessM: 0.25)
        .addWall(const Offset(0, 4), const Offset(0, 0), thicknessM: 0.25)
        .addOpening(const Offset(2, 1), const Offset(4, 3));
    String? picked;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: const Color(0xFF121212),
          body: SizedBox(
            height: 300,
            child: PlanMembersPanel(
              doc: doc,
              selectedId: null,
              onSelect: (id) => picked = id,
              onLength: (_, _) {},
              onSize: (_, _) {},
              outlineAreaM2: 24.0,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('L1'), findsOneWidget);
    expect(find.text('FLOOR'), findsOneWidget);
    expect(find.text(doc.openings.first.id), findsOneWidget);
    await tester.tap(find.text(doc.openings.first.id));
    await tester.pump();
    expect(
      picked,
      doc.openings.first.id,
      reason: 'a hole is picked like a member',
    );
  });

  testWidgets('the 3D beside the list is the same model, and it turns', (
    tester,
  ) async {
    await _pump(tester);
    await _drawL(tester);
    await tester.tap(find.byIcon(Icons.view_list_outlined));
    await _settle(tester);
    await tester.tap(find.byIcon(Icons.view_in_ar_outlined));
    await _settle(tester);

    final yawBefore = tester
        .widgetList<Building3D>(find.byType(Building3D))
        .first
        .yaw;

    // A hand on the picture turns the building, and the plan under it stays
    // where it was: turning the camera is not editing the drawing.
    final wallsBefore = _doc(tester).walls.length;
    await tester.drag(find.byType(Building3D), const Offset(60, 0));
    await _settle(tester);

    final turned = tester.widgetList<Building3D>(find.byType(Building3D)).first;
    expect(
      turned.yaw,
      isNot(closeTo(yawBefore, 1e-6)),
      reason: 'the building turned under the hand',
    );
    expect(
      _doc(tester).walls.length,
      wallsBefore,
      reason: 'the plan is untouched',
    );

    // And the member the list picks is marked in the 3D as well.
    final id = _doc(tester).walls[1].id;
    await tester.tap(
      find.descendant(
        of: find.byType(PlanMembersPanel),
        matching: find.text(id),
      ),
    );
    await _settle(tester);
    final marked = tester.widgetList<Building3D>(find.byType(Building3D)).first;
    expect(marked.selected, isNotNull, reason: 'the picked wall is marked');
    expect(marked.selected!.kind, 'wall');

    await expectLater(
      find.byType(PlanEditorScreen),
      matchesGoldenFile('goldens/proof_members_3d.png'),
    );
  });
}
