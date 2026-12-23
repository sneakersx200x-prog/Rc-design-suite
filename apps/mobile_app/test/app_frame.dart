import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_theme.dart';
import 'package:astruct/design/tokens.dart' as sheet;

/// The app, as the app builds it, for a golden.
///
/// A golden that pumps a bare `MaterialApp` renders Material's default light
/// theme, not the app's. That is how the 3D tab came out a white panel in a
/// black screen and three defects were chased that only existed here: the block
/// asked the theme for its brightness, the theme said light, and the sheet
/// chrome around it was still dark. Every golden now pumps through this, with
/// the app's own theme, its own fonts and its own palette publication, so a
/// recorded screen is the screen.
/// The palette published above the navigator, exactly as the app root does it.
///
/// A golden that pumps a bare MaterialApp has no scope above it and every
/// screen would paint the default dark palette, whatever theme the MaterialApp
/// was handed. This is the one line of the app root a test has to reproduce.
Widget appSheetScope(BuildContext context, Widget? child) =>
    sheetScopeFor(Theme.of(context).brightness, child);

/// A scope with an explicit brightness, for a test that deliberately hands the
/// sheet a palette the Material theme does not agree with.
Widget sheetScopeFor(Brightness brightness, Widget? child) => sheet.SheetScope(
  palette: brightness == Brightness.light
      ? sheet.SheetPalette.light
      : sheet.SheetPalette.dark,
  child: child ?? const SizedBox.shrink(),
);

Widget appFrame(Widget home, {Brightness brightness = Brightness.dark}) {
  return MaterialApp(
    title: 'ASTRUCT',
    debugShowCheckedModeBanner: false,
    theme: appTheme(Brightness.light),
    darkTheme: appTheme(Brightness.dark),
    themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
    // The app root publishes the tree's brightness so every sheet screen
    // paints the palette it is actually drawn in.
    builder: appSheetScope,
    home: home,
  );
}
