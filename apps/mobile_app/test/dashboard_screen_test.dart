import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/design/dashboard_screen.dart';
import 'package:astruct/materials/project_materials.dart';
import 'package:astruct/materials/quantity_board.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/plan_editor/plan_doc.dart';

/// The dashboard on the same building the app designs: the cards, the checks
/// and the plan read one model, so a number on one panel cannot belong to a
/// different building from the drawing beside it.
void main() {
  testWidgets('the dashboard reads one building, and the module list opens', (
    tester,
  ) async {
    final results = footingsForModel(
      BuildingModel(),
      config: sampleFootingsConfig,
    ).results;
    final checks = [
      for (final r in results)
        CheckRow(
          name: r.code,
          detail: '${r.puKN.toStringAsFixed(0)} kN',
          utilisation: r.utilisation,
        ),
    ];
    var doc = PlanDoc.empty;
    doc = doc.addColumn(const Offset(0, 0), sizeM: 0.5);
    doc = doc.addColumn(const Offset(5, 0), sizeM: 0.5);
    doc = doc.addWall(const Offset(0, 0), const Offset(5, 0), thicknessM: 0.25);

    // A phone-shaped window, tall enough that the whole list is laid out: a
    // panel that is only off-screen has not failed to render.
    tester.view.physicalSize = const Size(400, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: SheetScope(
          palette: SheetPalette.dark,
          child: DashboardScreen(
            concreteM3: results.fold(0.0, (a, r) => a + r.concreteM3),
            steelKg: results.fold(0.0, (a, r) => a + r.kgTotal),
            formworkM2: results.fold(0.0, (a, r) => a + r.formworkM2),
            footings: results.length,
            checks: checks,
            plan: doc,
            projectLabel: 'SAMPLE GRID',
            floors: 5,
            widthM: 5,
            depthM: 6,
            steelByElement: const {'Footing': 1875.7},
            concreteByElement: const {'Footing': 41.3},
            board: _sheetBoard(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The panels are on the screen, and the check state is a word.
    expect(find.text('CHECKS'), findsOneWidget);
    expect(find.text('LIVE PLAN'), findsOneWidget);
    expect(find.text('${results.length} checks, 0 failing'), findsOneWidget);
    expect(find.text('PASS'), findsNWidgets(results.length));
    // The utilisation printed is the engine's own number, to two places.
    expect(
      find.textContaining(results.first.utilisation.toStringAsFixed(2)),
      findsWidgets,
    );
    // The plan is the project's, not an empty canvas.
    expect(find.text('2 columns, 1 walls'), findsOneWidget);

    // The module list is the app's own catalogue, and the drawer reaches it.
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text('MODULES'), findsOneWidget);
    expect(find.text('Beams'), findsOneWidget);
    expect(find.text('Reports'), findsWidgets);
  });
}

/// The material cards' numbers for this fixture: the building his workbook
/// holds, so a recorded screen shows the sheet's figures rather than dashes.
/// The board the dashboard reads: the sheet's own building, so a tile that
/// goes blank here goes blank for a reason a reader can look up.
QuantityBoard _sheetBoard() {
  final materials = _sheetMaterials();
  return QuantityBoard.of(
    materials: materials,
    concreteM3: materials.concreteVolumeM3 ?? 0,
    steelKg: 1875.7,
    builtAreaM2: 180 * 5,
  );
}

ProjectMaterials _sheetMaterials() => projectMaterialsFor(
  project: null,
  rcConcreteM3: 289.5,
  pileCapM3: 62.7,
  perimeterM: 54,
  planAreaM2: 180,
  floors: 5,
  beamSoffitAreaM2: 432.2,
);
