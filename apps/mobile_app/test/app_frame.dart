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
Widget appFrame(Widget home, {Brightness brightness = Brightness.dark}) {
  return MaterialApp(
    title: 'ASTRUCT',
    debugShowCheckedModeBanner: false,
    theme: appTheme(Brightness.light),
    darkTheme: appTheme(Brightness.dark),
    themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
    builder: (context, child) {
      // The app root publishes the tree's brightness so every sheet screen
      // paints the palette it is actually drawn in. A test that skips it leaves
      // the sheet on the project setting while the tree is something else.
      sheet.Sheet.follow(Theme.of(context).brightness);
      return child ?? const SizedBox.shrink();
    },
    home: home,
  );
}
