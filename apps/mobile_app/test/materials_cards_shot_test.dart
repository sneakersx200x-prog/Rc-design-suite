@Tags(['golden'])
library;

// The six material cards on the project page, with the sheet's own numbers.
//
// The fixture is the building his workbook holds (perimeter 54 m, 180 m2 per
// floor, 5 floors, 289.5 m3 RC plus a 62.7 m3 cap), so the cards print what
// `الكميات BOQ` prints: 216.0 t of cement in 4,320 bags, 363.4 m3 of sand,
// 261.3 m3 of gravel and 86,416 bricks.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/design/dashboard_screen.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/materials/project_materials.dart';
import 'package:astruct/materials/quantity_board.dart';
import 'package:astruct/plan_editor/plan_doc.dart';

void main() {
  testWidgets('the material cards show the sheet\'s figures', (tester) async {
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

    tester.view.physicalSize = const Size(420, 1400);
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
            projectLabel: 'SHEET BUILDING',
            floors: 5,
            widthM: 15,
            depthM: 12,
            steelByElement: const {'Footing': 1875.7},
            concreteByElement: const {'Footing': 41.3},
            board: QuantityBoard.of(
              materials: projectMaterialsFor(
                project: null,
                rcConcreteM3: 289.5,
                pileCapM3: 62.7,
                perimeterM: 54,
                planAreaM2: 180,
                floors: 5,
                beamSoffitAreaM2: 432.2,
              ),
              concreteM3: 362.8,
              steelKg: 1875.7,
              builtAreaM2: 180 * 5,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(DashboardScreen),
      matchesGoldenFile('goldens/materials_cards.png'),
    );
  });
}
