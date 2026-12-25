@Tags(['golden'])
library;

// The combined footing screen as it is now: designed from the app's own numbers,
// on the engine, with no workbook anywhere. Two renders - the design and the
// inputs it came from.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'app_frame.dart';

import 'package:astruct/combined_footing_project.dart';
import 'package:astruct/combined_footing_screen.dart';
import 'package:astruct/footings_project.dart';

Future<void> _loadFonts() async {
  for (final e in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'NotoSansMath': 'assets/fonts/NotoSansMath-Regular.ttf',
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
  // Both shared stores, or a golden's picture depends on which test ran first.
  setUp(() {
    CombinedFootingProject.resetShared();
    FootingsProject.resetShared();
  });
  setUpAll(_loadFonts);

  Future<void> pump(WidgetTester t, String tab) async {
    t.view.physicalSize = const Size(360, 1400);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    // The app's own frame, not a bare MaterialApp: a bare one publishes no
    // palette scope, so every sheet screen paints the default dark palette
    // whatever theme it was handed (app_frame.dart records the trap).
    await t.pumpWidget(appFrame(const CombinedFootingScreen()));
    await t.pumpAndSettle();
    if (tab != 'DESIGN') {
      await t.tap(find.text(tab));
      await t.pumpAndSettle();
    }
  }

  testWidgets('combined footing, designed here', (t) async {
    await pump(t, 'DESIGN');
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('goldens/x_combined_design.png'),
    );
  });

  testWidgets('combined footing, the inputs', (t) async {
    await pump(t, 'INPUTS');
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('goldens/x_combined_inputs.png'),
    );
  });
}
