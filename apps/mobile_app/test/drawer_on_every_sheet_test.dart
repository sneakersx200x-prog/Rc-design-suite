import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/design/module_drawer.dart';
import 'package:astruct/design/tokens.dart' as palette;
import 'package:astruct/inputs_screen.dart';

// The drawer is on every sheet, and it is only on the sheet while it is open.
//
// Two failures this guards. A panel that stays in the tree after it closes is
// an invisible layer over the fields: the reader taps an input and the tap
// lands on nothing, which reads as a dead field and not as a closed drawer.
// And a panel that cannot be closed except by picking a module makes the
// drawer a trap on a screen where the reader only wanted to look.
//
// The tap that closes it is made at the panel's far side, the way a thumb does
// it: anywhere on the sheet outside the panel.

Future<void> _pumpSheet(WidgetTester t) async {
  AppState.instance.project = null;
  final p = AppState.instance.startProjectIfNone('drawer test');
  p.setValue('slab', 'fcu', 30.0);
  p.setValue('slab', 'fy', 400.0);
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
  await t.pumpAndSettle();
}

void main() {
  testWidgets('the sheet opens with no drawer in the tree', (t) async {
    await _pumpSheet(t);
    expect(find.byKey(const ValueKey('sheet-drawer-button')), findsOneWidget);
    expect(find.byType(ModuleDrawerPanel), findsNothing);
    expect(find.byKey(const ValueKey('drawer-beams')), findsNothing);
  });

  testWidgets('the bar opens it, a tap beside it closes it', (t) async {
    await _pumpSheet(t);
    await t.tap(find.byKey(const ValueKey('sheet-drawer-button')));
    await t.pumpAndSettle();
    expect(find.byType(ModuleDrawerPanel), findsOneWidget);
    expect(find.byKey(const ValueKey('drawer-beams')), findsOneWidget);
    // The modules page is not behind the drawer any more: the drawer is the
    // module list, and its rows are the doors.
    expect(find.byKey(const ValueKey('drawer-modules-page')), findsNothing);
    expect(find.byKey(const ValueKey('drawer-beams')), findsOneWidget);

    // Beside the panel, on the sheet itself.
    await t.tapAt(const Offset(340, 400));
    await t.pumpAndSettle();
    expect(find.byType(ModuleDrawerPanel), findsNothing);
    expect(find.byKey(const ValueKey('drawer-beams')), findsNothing);
    // And the bar is still there to open it again.
    expect(find.byKey(const ValueKey('sheet-drawer-button')), findsOneWidget);
  });

  testWidgets('it opens again after closing', (t) async {
    await _pumpSheet(t);
    await t.tap(find.byKey(const ValueKey('sheet-drawer-button')));
    await t.pumpAndSettle();
    await t.tapAt(const Offset(340, 400));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('sheet-drawer-button')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('drawer-beams')), findsOneWidget);
  });
}
