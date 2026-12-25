import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/design/app_bottom_bar.dart';
import 'package:astruct/design/home_deck.dart';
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
      'bar-modules',
      'bar-projects',
      'bar-project-data',
      'bar-tools',
      'bar-settings',
    ]) {
      expect(find.byKey(ValueKey(key)), findsOneWidget, reason: key);
    }
  });

  testWidgets('the bar opens the modules page from a sheet', (t) async {
    await _pumpSheet(t);
    await t.tap(find.byKey(const ValueKey('bar-modules')));
    await t.pumpAndSettle();
    // The modules door opens the deck's module grid, which is the modules page
    // now: the page it opened before was a second list of the same modules.
    expect(find.byType(HomeDeck), findsOneWidget);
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
