// Selection behaviour on the columns screen. The section drawing and the
// detail card both read the selected row's own result, so a tap has to move
// them together, and the screen opens on the governing column rather than an
// arbitrary one. The list is its own tab; tapping a row opens the detail.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/design/sheet_scaffold.dart';
import 'package:astruct/design/slab_drawings.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

import 'schedule_materials_fixture.dart';

/// The group the DETAIL tab says it is showing, read from its section label
/// rather than from the list behind it.
///
/// Scrolled to first: the detail tab is a lazy list, so a section label only
/// exists once the list has built that far. The cl 6-4-2 checklist at the top
/// of the tab pushed "THE DETAIL" past the built window, and reading the labels
/// without scrolling made this test depend on how tall the blocks above it are
/// rather than on what the label says.
Future<String> _detailCode(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.text('THE DETAIL'),
    300,
    scrollable: find.byType(Scrollable).first,
  );
  final label = tester
      .widgetList<SectionLabel>(find.byType(SectionLabel))
      .firstWhere((l) => l.text == 'THE DETAIL');
  return label.trailing ?? '';
}

/// The bars the section drawing drew, scrolled to first.
///
/// The detail tab is a lazy list, so the drawing is only built once the list has
/// scrolled to it. Reading it without scrolling made this test depend on how tall
/// the blocks above it are, not on what the drawing says: on a head where nothing
/// about the drawing had changed it failed with "Bad state: No element" from the
/// finder, which reads as a blank screen and was not one. Scrolling first makes
/// the assertion about the drawing's own content, and a drawing that is genuinely
/// absent now fails on the scroll rather than on the finder.
Future<int> _drawnBars(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byType(ColumnSectionDrawing),
    300,
    scrollable: find.byType(Scrollable).first,
  );
  return tester
      .widget<ColumnSectionDrawing>(find.byType(ColumnSectionDrawing))
      .bars;
}

Future<void> _loadManrope() async {
  final file = File('assets/fonts/Manrope.ttf');
  if (!file.existsSync()) return;
  final loader = FontLoader('Manrope');
  loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  await loader.load();
}

void main() {
  setUpAll(_loadManrope);

  // The screen reads its grades from the project. A project with none has no
  // column to draw - that is the refusal working - so a test that wants a
  // governing row gives it the two grades and the seven loads.
  setUp(() async {
    final tmp = await Directory.systemTemp.createTemp('column-screen');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    final project = await AppState.instance.store.create('columns');
    project.setValue('slab', 'fcu', 30);
    project.setValue('slab', 'fy', 400);
    putHisLoads(project);
    AppState.instance.project = project;
  });

  testWidgets('opens on the governing column and follows a tap', (
    tester,
  ) async {
    // The design the screen builds, not a second one built beside it: the
    // screen reads the project's model, the project's config and the project's
    // lateral cases, and a test that assembles its own model and config is
    // asserting against a different design. It read "expected 10 bars, drew 12"
    // the day the column axial started coming from the frame, because the two
    // designs stopped agreeing on which column governs.
    // The design the screen shows is the settled one, not the first pass:
    // `convergeColumns` re-solves with the sections it adopted, so its groups
    // carry the sections and the bar counts the cards print.
    final design = convergeColumns(
      AppState.instance.model,
      config: columnsConfigForScreen(),
    ).design;
    var worst = design.groups.first;
    var worstU = 0.0;
    for (final g in design.groups) {
      final u = g.axialUtil > g.bendingUtil ? g.axialUtil : g.bendingUtil;
      if (u > worstU) {
        worstU = u;
        worst = g;
      }
    }

    tester.view.physicalSize = const Size(1080, 7200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: ColumnScreen()));
    await tester.pumpAndSettle();

    // The list is the tab the screen opens on, and the governing row is in it.
    expect(find.text(worst.code), findsOneWidget);

    await tester.tap(find.text(worst.code));
    await tester.pumpAndSettle();
    expect(await _detailCode(tester), '${worst.code} · group ${worst.group}');
    expect(await _drawnBars(tester), worst.barCount);

    final other = design.groups.firstWhere((g) => g.code != worst.code);
    await tester.tap(find.text('GROUPS'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(other.code));
    await tester.pumpAndSettle();

    expect(await _detailCode(tester), '${other.code} · group ${other.group}');
    expect(await _drawnBars(tester), other.barCount);
  });

  testWidgets('the detail card names the selected column', (tester) async {
    // The design the screen builds, not a second one built beside it: the
    // screen reads the project's model, the project's config and the project's
    // lateral cases, and a test that assembles its own model and config is
    // asserting against a different design. It read "expected 10 bars, drew 12"
    // the day the column axial started coming from the frame, because the two
    // designs stopped agreeing on which column governs.
    // The design the screen shows is the settled one, not the first pass:
    // `convergeColumns` re-solves with the sections it adopted, so its groups
    // carry the sections and the bar counts the cards print.
    final design = convergeColumns(
      AppState.instance.model,
      config: columnsConfigForScreen(),
    ).design;
    final target = design.groups[3];

    tester.view.physicalSize = const Size(1080, 7200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: ColumnScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text(target.code));
    await tester.pumpAndSettle();

    expect(await _detailCode(tester), '${target.code} · group ${target.group}');
    await tester.scrollUntilVisible(
      find.text('THE DETAIL'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('THE DETAIL'), findsOneWidget);
  });
}
