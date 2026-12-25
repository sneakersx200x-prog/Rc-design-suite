import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/panelled_screen.dart';
import 'package:astruct/project_store.dart';

// The screen is pumped here, not only the engine: the sheet is what the
// engineer reads, and a row that says PRACTICE is a claim the screen makes.

Map<String, Object?> _fields() => {
      'wAverageKnm2': 13.87,
      'shortSpanM': 10.5,
      'longSpanM': 12.0,
      'b1SpacingM': 4.0,
      'b2SpacingM': 3.5,
      'beamWidthMm': 250.0,
      'beamDepthMm': 700.0,
      'slabThicknessMm': 100.0,
      'coverMm': 50.0,
      'fcu': 25.0,
      'fy': 360.0,
      'areaFactorM': 2.625,
      'perimeterWidthMm': 300.0,
      'perimeterDepthMm': 700.0,
      'b4AreaFactorM': 2.953,
      'b4ExtraKNm': 12.0,
      'b3SpanM': 5.25,
      'b4SpanM': 6.0,
    };

Future<void> _pump(WidgetTester tester, Map<String, Object?> fields) async {
  AppState.instance.project = Project(
    name: 'Grid',
    modules: {
      'panelled': fields,
    },
  );
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(home: PanelledScreen()));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 60));
}

void main() {
  testWidgets('the sheet renders and carries its sources', (tester) async {
    await _pump(tester, _fields());
    expect(find.text('Panelled beams'), findsOneWidget);
    // The lecture's numbers carry PRACTICE with the slide, and the code's
    // carry the clause: both are on the sheet.
    expect(find.textContaining('PRACTICE'), findsWidgets);
    expect(find.textContaining('6-2-4'), findsWidgets);
  });

  testWidgets('an input the design cannot read is said, not filled in',
      (tester) async {
    await _pump(tester, {..._fields(), 'fcu': double.nan});
    expect(find.textContaining('Invalid inputs'), findsOneWidget);
  });
}
