import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/aggregate_screen.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/project_store.dart';

// The engine refuses a clear spacing below the minimum — `test/aggregate_engine_test.dart`
// asserts the two failures. This is the other half: the screen a man reads must
// say so in red, not compute a refusal and print a calm row. An engine that
// refuses and a screen that shrugs is the same defect as a limit that is printed
// and never compared.

Future<void> _pump(WidgetTester tester, Map<String, dynamic> values) async {
  final p = Project(
    name: 'aggregate',
    modules: {
      'app': {'language': 'ar', 'theme': 'light'},
      'aggregate': values,
    },
  );
  AppState.instance.project = p;
  AppState.instance.revision.value++;
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => SheetScope(
        palette: SheetPalette.light,
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
      home: const AggregateScreen(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a clear spacing under the minimum is red on the screen', (
    tester,
  ) async {
    await _pump(tester, {
      'nominalMaxMm': 25,
      'kind': 'carbonate',
      'member': 'beam',
      'formwork': 250,
      'clearSpacing': 30,
      'largestBar': 16,
    });
    // The chip says راسب at 25 mm, and the two failed limits are named.
    expect(find.textContaining('راسب'), findsWidgets);
    expect(find.textContaining('مطابق · 25'), findsNothing);
  });

  testWidgets('the same screen with a clear spacing above the minimum is not', (
    tester,
  ) async {
    await _pump(tester, {
      'nominalMaxMm': 20,
      'kind': 'carbonate',
      'member': 'beam',
      'formwork': 250,
      'clearSpacing': 45,
      'largestBar': 16,
    });
    expect(find.textContaining('راسب'), findsNothing);
  });
}
