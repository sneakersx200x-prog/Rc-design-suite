// The Settings screen with the two allowances on it, rendered so the fields can
// be looked at before he is told they exist.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'app_fonts.dart';
import 'app_frame.dart';

import 'package:astruct/app_theme.dart';
import 'package:astruct/settings_screen.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final b in [Brightness.light, Brightness.dark]) {
    testWidgets('settings allowances ${b.name}', (t) async {
      t.view.physicalSize = const Size(360, 1500);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: appTheme(b),
          builder: appSheetScope,
          home: const SettingsScreen(),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await expectLater(
        find.byType(Scaffold).first,
        matchesGoldenFile('/downloads/settings_boq_${b.name}.png'),
      );
    });
  }
}
