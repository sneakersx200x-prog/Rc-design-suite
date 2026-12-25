import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/design/app_bottom_bar.dart';
import 'package:astruct/design/project_data_screen.dart';
import 'package:astruct/design/tokens.dart' as palette;
import 'package:astruct/inputs_screen.dart';

// The bar is on every screen, the drawer is on every screen, and neither is the
// other's substitute: the drawer moves sideways from where the reader is, the
// bar moves between the main places the app is made of.

Future<void> _pumpSheet(WidgetTester t) async {
  AppState.instance.project = null;
  final p = AppState.instance.startProjectIfNone('bar test');
  p.setValue('slab', 'fcu', 30.0);
  p.setValue('slab', 'fy', 400.0);
  AppState.instance.setLanguage('en');
  t.view.physicalSize = const Size(360, 780);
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
      home: const InputsScreen(),
    ),
  );
  await t.pump(const Duration(milliseconds: 400));
  await t.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('a sheet carries the bar and the drawer together', (t) async {
    await _pumpSheet(t);
    expect(find.byType(AppBottomBar), findsOneWidget);
    expect(find.byKey(const ValueKey('sheet-drawer-button')), findsOneWidget);
    for (final key in [
      'bar-results',
      'bar-projects',
      'bar-project-data',
      'bar-tools',
      'bar-settings',
    ]) {
      expect(find.byKey(ValueKey(key)), findsOneWidget, reason: key);
    }
  });

  // The results board took the modules page's slot: second in the bar, the
  // same Expanded item the modules page had. The page itself is not a bar
  // destination any more, so the bar has no modules control at all.
  testWidgets('the results board holds the slot the modules page had', (
    t,
  ) async {
    await _pumpSheet(t);
    final results = find.byKey(const ValueKey('bar-results'));
    expect(results, findsOneWidget);
    expect(find.byKey(const ValueKey('bar-modules')), findsNothing);
    // Second of six, in the same order the bar was read in: home, the results
    // board, then projects.
    final home = t.getCenter(find.byIcon(Icons.home_rounded));
    final here = t.getCenter(results);
    final projects = t.getCenter(find.byKey(const ValueKey('bar-projects')));
    expect(here.dx, greaterThan(home.dx));
    expect(here.dx, lessThan(projects.dx));
  });

  testWidgets('Project Data is one tap away and is selected on its sheet', (
    t,
  ) async {
    await _pumpSheet(t);
    final destination = find.byKey(const ValueKey('bar-project-data'));
    await t.tap(destination);
    await t.pumpAndSettle();
    expect(find.byType(ProjectDataScreen), findsOneWidget);
    expect(t.widget<AppBottomBarItem>(destination).active, isTrue);
    await t.tap(destination);
    await t.pumpAndSettle();
    Navigator.of(t.element(find.byType(ProjectDataScreen))).pop();
    await t.pumpAndSettle();
    expect(find.byType(InputsScreen), findsOneWidget);
  });
}
