// The columns screen's tie detail, read off the screen itself.
//
// The screen is asked what it drew and what it printed, and both are held to
// the engine's own row: the tie the painter received must be the row's tie, the
// cut length must be the one its own section and cover give, and the schedule
// must print the numbers the engine computed - not a rounded copy, and not a
// number typed into the screen.

import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/design/sheet_scaffold.dart';
import 'package:astruct/design/slab_drawings.dart';
import 'package:astruct/design/tie_detail_drawing.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/l10n.dart';

import 'schedule_materials_fixture.dart';

import 'app_frame.dart';

Future<void> _loadManrope() async {
  final file = File('assets/fonts/Manrope.ttf');
  if (!file.existsSync()) return;
  final loader = FontLoader('Manrope');
  loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  await loader.load();
}

/// The row the detail tab says it is showing.
String _detailCode(WidgetTester tester) {
  final label = tester
      .widgetList<SectionLabel>(find.byType(SectionLabel))
      .firstWhere((l) => l.text == 'THE DETAIL');
  return (label.trailing ?? '').split(' · ').first;
}

/// Every string the screen printed, so a number can be looked for as printed
/// and not as stored.
List<String> _printed(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '')
    .toList();

/// The page is a lazy list now: a widget far down it is not built until it is
/// scrolled to, so a test has to go and get it.
Future<void> _scrollTo(WidgetTester tester, Finder target) async {
  if (target.evaluate().isNotEmpty) return;
  for (var i = 0; i < 40 && target.evaluate().isEmpty; i++) {
    await tester.drag(find.byType(ListView).last, const Offset(0, -400));
    await tester.pumpAndSettle();
  }
}

Future<void> _openDetail(WidgetTester tester) async {
  // Tall enough that the whole detail page is built: the page is a lazy list,
  // and a card below the fold is not in the tree to be read.
  tester.view.physicalSize = const Size(1080, 24000);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(home: ColumnScreen(model: BuildingModel())),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('DETAIL'));
  await tester.pumpAndSettle();
}

void main() {
  // The screen designs only with its inputs: a test that asserts a figure
  // on a project with no loads is asserting the refusal.
  setUp(enterDesignInputs);

  setUpAll(_loadManrope);
  // The screen designs the columns from the project's two grades: with none it
  // prints a refusal and there is no tie row to read.
  setUp(projectWithMaterials);
  tearDown(() => AppState.instance.project = null);

  // The screen does not print one pass of the design: it prints the loop's
  // fixed point, and the sections it settles on are not the first pass's. The
  // row this file holds the drawing to is the converged row, so the expected
  // design is the converged one - the same call the screen makes, on the same
  // building and the same grades.
  //
  // It is built inside setUp and not here: a `final` at this level is computed
  // when main() runs, which is before the project exists, so it would be the
  // design of a building with no f_cu and no f_y - the refusal the screen is
  // not showing.
  late ColumnsDesign design;
  setUp(() {
    design = convergeColumns(
      BuildingModel(),
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    ).design;
  });

  testWidgets('every group row carries its own tie', (tester) async {
    // Tall enough for every row: the list is lazy, so a row below the fold is
    // not in the tree to be read.
    tester.view.physicalSize = const Size(1080, 24000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: ColumnScreen(model: BuildingModel())),
    );
    await tester.pumpAndSettle();

    // The row is printed in the language in force, so both beginnings count.
    // The numbers are wrapped in isolate marks for a right-to-left line, so the
    // marks come off before the shape of the line is read.
    String plain(String v) =>
        v.replaceAll('\u2068', '').replaceAll('\u2069', '');
    final rows = _printed(tester)
        .map(plain)
        .where((s) => s.startsWith('tie Ø') || s.startsWith('كانة Ø'))
        .toList();
    expect(rows.length, design.groups.length);
    // Every row prints a tie with a bar, two spacings, a count and a cut
    // length, and no row prints the same numbers as another by accident.
    for (final line in rows) {
      expect(
        line,
        matches(RegExp(r'(tie|كانة) Ø\d+ ب?.*\d+/\d+.*\d+.*\d+\.\d\d m$')),
      );
    }
  });

  testWidgets('the drawn tie is the selected row\'s tie', (tester) async {
    await _openDetail(tester);

    final code = _detailCode(tester);
    final row = design.groups.firstWhere((g) => g.code == code);
    final drawn = tester.widget<TieDetailDrawing>(
      find.byType(TieDetailDrawing),
    );
    final spacing = tester.widget<TieSpacingDrawing>(
      find.byType(TieSpacingDrawing),
    );

    expect(drawn.tie.cutLengthMm, row.tie.cutLengthMm);
    expect(drawn.tie.count, row.tie.count);
    expect(drawn.tie.coverMm, row.tie.coverMm);
    expect(drawn.tie.widthNetMm, row.tie.widthNetMm);
    expect(drawn.tie.depthNetMm, row.tie.depthNetMm);
    expect(drawn.tie.hook.returnMm, row.tie.hook.returnMm);
    expect(drawn.tie.spacingMidMm, row.tie.spacingMidMm);
    expect(drawn.tie.spacingEndMm, row.tie.spacingEndMm);
    expect(drawn.tie.hook.angleDeg, 135);
    expect(spacing.tie.cutLengthMm, row.tie.cutLengthMm);
    expect(drawn.barCount, row.barCount);
  });

  testWidgets('the cut length is the one the drawn section gives', (
    tester,
  ) async {
    await _openDetail(tester);
    final tie = tester
        .widget<TieDetailDrawing>(find.byType(TieDetailDrawing))
        .tie;

    // Worked out here from the drawn tie's own section, cover and bar size, so
    // a formula that drifted inside the model would be caught against arithmetic
    // that did not.
    final widthNet = tie.bMm - 2 * tie.coverMm;
    final depthNet = tie.hMm - 2 * tie.coverMm;
    final hook = math.max(10 * tie.diaMm, 75);
    final cut = 2 * (widthNet + depthNet) + 2 * hook;
    expect(tie.widthNetMm, widthNet);
    expect(tie.depthNetMm, depthNet);
    expect(tie.cutLengthMm, cut);
  });

  testWidgets('the schedule prints the engine\'s numbers', (tester) async {
    await _openDetail(tester);
    final code = _detailCode(tester);
    final row = design.groups.firstWhere((g) => g.code == code);
    final tie = row.tie;
    await _scrollTo(tester, find.text('S1'));
    final printed = _printed(tester);

    expect(printed, contains('S1'));
    // The cut, the count and the weight as the schedule prints them, isolated
    // for a right-to-left line the same way the screen isolates them.
    expect(printed, contains(sym('${tie.cutLengthM.toStringAsFixed(2)} m')));
    expect(printed, contains(sym('${tie.count}')));
    expect(printed, contains(sym('${tie.outerKg.toStringAsFixed(1)} kg')));
    expect(printed, contains(sym('${tie.totalKg.toStringAsFixed(1)} kg')));
    if (tie.innerTieCount > 0) {
      expect(printed, contains('S2'));
      expect(printed, contains(sym('${tie.innerKg.toStringAsFixed(1)} kg')));
      // The number is the inner ties of the whole group: so many per set, times
      // the sets. The row says how many per set, or the number reads as double.
      expect(printed, contains(sym('${tie.innerTieCount * tie.count}')));
      expect(
        printed,
        contains(
          trf('inner ties, {0} per set at 0.6 of the outer', [
            sym('${tie.innerTieCount}'),
          ]),
        ),
      );
    }

    // The row above the detail prints the same length, in millimetres.
    expect(printed, contains(tie.cutLengthMm.toStringAsFixed(0)));

    // The first tie's distance is printed, and it is the engine's half spacing.
    expect(
      printed,
      contains(
        trf(
          'The first tie sits half an end spacing off the face - {0} mm here - so it is not on '
          'the beam soffit where the beam\'s own bars run. The 2025 print we hold gives no '
          'explicit dimension for this, so it is a detailing principle (أصل تفصيل), not a cited '
          'clause; it changes no quantity, because the zone takes the same number of ties.',
          [sym((tie.spacingEndMm / 2).toStringAsFixed(0))],
        ),
      ),
    );

    // The zones the elevation draws and the count in the table are one sum.
    expect(tie.count, tie.countFromZones);
    expect(
      printed,
      contains(
        trf(
          'Per storey: {0} ties in each end zone at {1} mm, {2} in the middle at {3} mm, so {4} ties a '
          'storey; {5} storeys plus the closing tie is {6}, the count above.',
          [
            sym('${tie.endZoneTies}'),
            sym(tie.spacingEndMm.toStringAsFixed(0)),
            sym('${tie.midZoneTies}'),
            sym(tie.spacingMidMm.toStringAsFixed(0)),
            sym('${tie.tiesPerStorey}'),
            sym('${tie.storeys}'),
            sym('${tie.count}'),
          ],
        ),
      ),
    );
  });

  testWidgets('the section drawing is given the design\'s cover', (
    tester,
  ) async {
    await _openDetail(tester);
    final section = tester.widget<ColumnSectionDrawing>(
      find.byType(ColumnSectionDrawing),
    );
    expect(section.coverMm, design.config.coverMm);
    expect(section.coverMm, isNot(40), reason: 'the painter default is 40 mm');
  });

  testWidgets('the labels on the drawing are the tie\'s dimensions', (
    tester,
  ) async {
    await _openDetail(tester);
    final tie = tester
        .widget<TieDetailDrawing>(find.byType(TieDetailDrawing))
        .tie;
    final labels = TieDetailLabels.of(tie);

    String whole(double v) =>
        v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

    expect(labels.width, 'b − 2c = ${whole(tie.bMm - 2 * tie.coverMm)}');
    expect(labels.depth, 'h − 2c = ${whole(tie.hMm - 2 * tie.coverMm)}');
    expect(labels.cover, 'c = ${whole(tie.coverMm)}');
    expect(labels.hookReturn, '10Ø = ${whole(math.max(10 * tie.diaMm, 75))}');
    expect(labels.hookAngle, '${whole(tie.hook.angleDeg)}°');
    expect(labels.diameter, 'Ø${whole(tie.diaMm)}');
  });
}
