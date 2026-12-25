// The drawer on a sheet: the longest title with it closed, a screen of fields
// with it open over them.
@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/design/tokens.dart' as palette;
import 'package:astruct/influence/influence_screen.dart';
import 'package:astruct/inputs_screen.dart';

Future<void> _loadFonts() async {
  for (final e in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons': 'test/fixtures/fonts/MaterialIcons-Regular.otf',
  }.entries) {
    final f = File(e.value);
    if (!f.existsSync()) continue;
    final l = FontLoader(e.key);
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await l.load();
  }
}

void main() {
  setUpAll(_loadFonts);

  void project() {
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('drawer everywhere shot');
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('slab', 'fy', 400.0);
  }

  Future<void> pump(WidgetTester t, Widget screen, Brightness b) async {
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appTheme(b),
        darkTheme: appTheme(b),
        themeMode: b == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
        builder: (context, child) => palette.SheetScope(
          palette: b == Brightness.dark
              ? palette.SheetPalette.dark
              : palette.SheetPalette.light,
          child: child ?? const SizedBox.shrink(),
        ),
        home: screen,
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> shot(WidgetTester t, String name) async {
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
    await t.pump(const Duration(seconds: 1));
  }

  testWidgets('longest title, drawer closed, dark', (t) async {
    project();
    await pump(t, const InfluenceScreen(), Brightness.dark);
    await shot(t, 'drawerbar_long_dark');
  });

  testWidgets('longest title, drawer closed, light', (t) async {
    project();
    await pump(t, const InfluenceScreen(), Brightness.light);
    await shot(t, 'drawerbar_long_light');
  });

  testWidgets('fields, drawer open, light', (t) async {
    project();
    await pump(t, const InputsScreen(), Brightness.light);
    await t.tap(find.byKey(const ValueKey('sheet-drawer-button')));
    await t.pumpAndSettle();
    await shot(t, 'drawerbar_fields_light');
  });

  testWidgets('fields, drawer open, dark', (t) async {
    project();
    await pump(t, const InputsScreen(), Brightness.dark);
    await t.tap(find.byKey(const ValueKey('sheet-drawer-button')));
    await t.pumpAndSettle();
    await shot(t, 'drawerbar_fields_dark');
  });

  testWidgets('the panel closes again and the sheet keeps its fields', (
    t,
  ) async {
    project();
    await pump(t, const InputsScreen(), Brightness.light);
    await t.tap(find.byKey(const ValueKey('sheet-drawer-button')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('drawer-beams')), findsOneWidget);
    // A tap beside the panel closes it, and nothing of it is left in the tree.
    await t.tapAt(const Offset(340, 400));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('drawer-beams')), findsNothing);
    expect(find.byKey(const ValueKey('sheet-drawer-button')), findsOneWidget);
  });
}
