import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/design/modules_page.dart';
import 'package:astruct/design/tokens.dart' as palette;

// The modules page says which project the modules belong to.
//
// The page is where a reader goes to work; a page of thirty-four doors with no
// word about the project behind them makes the reader go back to the home
// screen to check they are in the right one. The name, the date and the count
// are the project's own - `name`, `modified` and the modules map - and the page
// says so in one line rather than in a card that costs a screen's height.

Future<void> _pump(WidgetTester t, {required bool project}) async {
  AppState.instance.project = null;
  if (project) {
    final p = AppState.instance.startProjectIfNone('Riverside Tower');
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('loads', 'live', 2.5);
  }
  AppState.instance.setLanguage('en');
  t.view.physicalSize = const Size(360, 900);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: appTheme(Brightness.light),
      builder: (context, child) => palette.SheetScope(
        palette: palette.SheetPalette.light,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const ModulesPage(),
    ),
  );
  await t.pump(const Duration(milliseconds: 400));
  await t.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('an open project is named at the head of the page', (t) async {
    await _pump(t, project: true);
    expect(
      find.byKey(const ValueKey('modules-project-header')),
      findsOneWidget,
    );
    expect(find.text('Riverside Tower'), findsOneWidget);
    // The date and the count come from the project, not from the page.
    expect(find.textContaining('Last edited'), findsOneWidget);
    expect(
      find.textContaining(
        '${AppState.instance.project!.modules.length} modules',
      ),
      findsOneWidget,
    );
    // The header is above the first module card.
    expect(
      t.getTopLeft(find.byKey(const ValueKey('modules-project-header'))).dy,
      lessThan(
        t.getTopLeft(find.byKey(const ValueKey('module-card-beams'))).dy,
      ),
    );
  });

  testWidgets('no project: one line and the way to add one', (t) async {
    await _pump(t, project: false);
    expect(find.byKey(const ValueKey('modules-project-header')), findsNothing);
    expect(find.byKey(const ValueKey('modules-no-project')), findsOneWidget);
    expect(find.byKey(const ValueKey('modules-add-project')), findsOneWidget);
    expect(find.text('No project open'), findsOneWidget);
  });
}
