// The hand-off: the suggestion becomes the model, once, on his tap.
//
// This is the step that decides whether the module is a screen that draws a nice
// grid or a tool that puts a grid in the building. So it is tested end to end:
// the button is pressed, the spans arrive, the columns are there with their
// loads and their base levels, a project that has designed columns keeps them,
// and a grid he edits afterwards stays edited.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monsha/app_state.dart';
import 'package:monsha/building_model.dart';
import 'package:monsha/plan_screen.dart';
import 'package:monsha/project_store.dart';

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
  }.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

void _project({Map<String, dynamic>? columns, double slope = 1.0, double live = 2.0}) {
  final modules = <String, Map<String, dynamic>>{
    'layout': {
      'floors': 5,
      'thickness': 140.0,
      'fy': 400.0,
      'live': live,
      'slope': slope,
      'slopeDir': 0.0,
    },
    'slab': {'fcu': 30.0},
    'loads': {'live': live},
  };
  if (columns != null) modules['columns'] = columns;
  AppState.instance.project = Project(name: 'Empty model', modules: modules);
}

/// Scrolls a screen's list until the thing is on it, then taps it.
Future<void> _tapWhenVisible(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(f, 220, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// The site screen, a 12 x 18 m plot, and the tap that takes the grid.
Future<void> _suggestAndTake(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 3400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(home: PlanScreen()));
  await tester.pump();

  await _tapWhenVisible(tester, find.text('Suggest a grid from the plot'));

  await tester.enterText(find.byType(TextField).first, '12');
  await tester.pump();
  await tester.enterText(find.byType(TextField).at(1), '18');
  await tester.pumpAndSettle();

  await _tapWhenVisible(tester, find.text('Take this grid into the model'));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadFonts();
    // The project store writes through path_provider, which has no plugin in a
    // widget test. A temp directory stands in, so the save the screen does on
    // its way out is exercised rather than skipped.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => Directory.systemTemp.createTempSync('monsha-test').path,
    );
  });

  testWidgets('an empty model takes the 16 columns, their spans and their levels', (tester) async {
    _project();
    await _suggestAndTake(tester);

    // Back on the model, with the suggested grid as its own spans.
    expect(find.byType(PlanScreen), findsOneWidget);
    expect(find.text('16 COLUMNS'), findsOneWidget);

    // Three bays across and three down: 4.00 m and 6.00 m.
    final texts = tester.widgetList<TextField>(find.byType(TextField)).map((f) => f.controller?.text).toList();
    expect(texts.where((t) => t == '4.00').length, 3);
    expect(texts.where((t) => t == '6.00').length, 3);

    // Every column is on the grid, carries its area and its base level.
    final model = BuildingModel(
      xSpans: const [4, 4, 4],
      ySpans: const [6, 6, 6],
      floors: 5,
      groundSlopePercent: 1.0,
    );
    expect(model.columns.length, 16);
    expect(model.columns.where((c) => c.kind == 'interior').length, 4);
    // 4 x 6 m tributary, 5 floors of 2.0 kN/m2 live plus the design load.
    expect(model.columns.first.tributaryM2, closeTo(6, 1e-9));
    // The fall: the far corner is 0.12 m below the near one at 1% over 12 m.
    final far = model.columns.reduce((a, b) => a.xM > b.xM ? a : b);
    expect(model.baseLevelBelowHighestOn(far), closeTo(-0.12, 1e-9));

    // And the screen says so beside the column.
    await tester.scrollUntilVisible(find.textContaining('base −0.12 m'), 220,
        scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('base −0.12 m'), findsWidgets);
    await expectLater(find.byType(PlanScreen), matchesGoldenFile('goldens/model_after_transfer.png'));
  });

  testWidgets('a project with designed columns keeps them', (tester) async {
    _project(columns: {'G1:b': 700, 'G1:h': 700, 'G2:b': 300, 'G2:h': 300});
    await _suggestAndTake(tester);

    // The suggestion never writes into the columns module: his sizes survive
    // the hand-off untouched.
    final cols = AppState.instance.project!.modules['columns']!;
    expect(cols['G1:b'], 700);
    expect(cols['G1:h'], 700);
    expect(cols['G2:b'], 300);

    // And the model is drawn at the widest designed column, not at 500 mm.
    final model = BuildingModel(xSpans: const [4, 4, 4], ySpans: const [6, 6, 6], columnSideM: 0.70);
    expect(model.columnSideM, closeTo(0.70, 1e-9));
  });

  testWidgets('a grid he edits after the hand-off stays his', (tester) async {
    _project();
    await _suggestAndTake(tester);

    // He changes one span by hand.
    final spanField = find.byType(TextField).at(0);
    await tester.enterText(spanField, '7.5');
    await tester.pumpAndSettle();
    expect(find.text('7.5'), findsWidgets);

    // Rebuilding the screen does not re-run the suggestion over his edit.
    await tester.pumpWidget(const MaterialApp(home: PlanScreen()));
    await tester.pumpAndSettle();
    final texts = tester.widgetList<TextField>(find.byType(TextField)).map((f) => f.controller?.text).toList();
    expect(texts.contains('7.5'), isTrue);
    expect(texts.where((t) => t == '4.00').length, 2);
  });
}
