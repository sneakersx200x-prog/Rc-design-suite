@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/guide_steps.dart';

import 'app_frame.dart';

Widget footingGuide() => GuideStepsScreen(
  title: 'Footing guide',
  subtitle: 'ECP 203/2025',
  steps: footingGuideStepData(),
  gaps: footingGuideGapData(),
  moves: footingGuideMoveData(),
);

// The goldens are drawn in the app's own fonts. A run that does not load them
// draws every glyph in the test font, so the picture differs from the recording
// in every pixel and the failure says nothing about the screen. aggregate_shots
// loads them for the same reason.
Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons': 'test/fixtures/fonts/MaterialIcons-Regular.otf',
  }.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

void main() {
  setUpAll(_loadFonts);

  Future<void> pump(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appFrame(child));
    await tester.pumpAndSettle();
  }

  Future<void> shot(WidgetTester tester, String name) async {
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('footings guide top', (tester) async {
    await pump(tester, footingGuide());
    await shot(tester, 'x_footing_guide_top');
  });

  testWidgets('pile cap guide top', (tester) async {
    await pump(
      tester,
      GuideStepsScreen(
        title: 'Pile cap guide',
        subtitle: 'ECP 203/2025',
        steps: capGuideStepData(),
        gaps: footingGuideGapData(),
        moves: footingGuideMoveData(),
      ),
    );
    await shot(tester, 'x_cap_guide_top');
  });

  testWidgets('the gaps, in the real screen', (tester) async {
    await pump(tester, footingGuide());
    await tester.scrollUntilVisible(
      find.text('نواقص لسه في التطبيق'),
      600,
      maxScrolls: 80,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -60));
    await tester.pumpAndSettle();
    await shot(tester, 'x_footing_guide_gaps');
  });

  testWidgets('the moved citations, in the real screen', (tester) async {
    await pump(tester, footingGuide());
    await tester.scrollUntilVisible(
      find.text('إحالات اتصلحت من الورق'),
      600,
      maxScrolls: 80,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -60));
    await tester.pumpAndSettle();
    await shot(tester, 'x_footing_guide_moves');
  });
}
