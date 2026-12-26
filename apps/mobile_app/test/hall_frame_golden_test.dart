@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/influence/influence_screen.dart';
import 'package:astruct/app_state.dart';

import 'app_frame.dart';

Future<void> _loadFonts() async {
  // The icon face as well as the two text faces: without it every Icon in the
  // app bar and the bottom bar draws as an empty square, and a master recorded
  // that way closes the gap into the picture.
  const files = {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons': 'test/fixtures/fonts/MaterialIcons-Regular.otf',
  };
  for (final entry in files.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

Widget _wrap(Widget child) {
  final p = Palette.dark;
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['NotoSansArabic'],
      colorScheme: ColorScheme.fromSeed(
        seedColor: p.brand,
        brightness: Brightness.dark,
        surface: p.surface,
      ),
    ),
    home: Directionality(textDirection: TextDirection.rtl, child: child),
  );
}

/// The screen's words are translated, and this file wraps it in a right-to-left
/// tree without setting a language, so the face on screen and the face in the
/// finder need not agree. Tap whichever of the two the screen is actually
/// drawing rather than a word that is only right in one language.
Future<void> _tapEither(
  WidgetTester tester,
  String english,
  String arabic,
) async {
  var target = find.text(arabic);
  if (target.evaluate().isEmpty) target = find.text(english);
  expect(
    target,
    findsWidgets,
    reason: 'neither "$english" nor "$arabic" is on the screen',
  );
  await tester.tap(target.first);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(_loadFonts);

  // The hall frame tab draws its pickers only when the project carries the two
  // strengths it needs; without them it says "The detail needs fcu and fy from
  // the project" and there is nothing to pick. The tests below tap those
  // pickers, so the project has to be there first.
  setUp(() {
    final p = AppState.instance.startProjectIfNone('hall frame');
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('slab', 'fy', 400.0);
    // And the loads, or the analysis block on this tab draws a screenful of
    // zeros: the tab computes from the beam's load, and a project with no load
    // is a beam carrying nothing. A refusal would be better than zeros; until
    // the screen says so, the harness enters what the numbers come from.
    enterLoads();
  });

  testWidgets('hall frame tab: two hinged, no soil data', (tester) async {
    tester.view.physicalSize = const Size(1080, 2700);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const InfluenceScreen(initialTab: 4)));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(InfluenceScreen),
      matchesGoldenFile('goldens/influence_hall_frame.png'),
    );
  });

  testWidgets('hall frame tab: weak soil, three hinged, inclined', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const InfluenceScreen(initialTab: 4)));
    await tester.pumpAndSettle();
    await _tapEither(tester, 'weak (clay)', 'ضعيفة (طفلة)');
    await _tapEither(tester, 'three-hinged', '3 مفاصل');
    await _tapEither(tester, 'sloping', 'مايل');
    await expectLater(
      find.byType(InfluenceScreen),
      matchesGoldenFile('goldens/influence_hall_frame_weak.png'),
    );
  });

  testWidgets('hall frame tab: rigid monolithic portal', (tester) async {
    tester.view.physicalSize = const Size(1080, 5600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const InfluenceScreen(initialTab: 4)));
    await tester.pumpAndSettle();
    await _tapEither(
      tester,
      'independent rigid frame (monolithic)',
      'جاسئ مستقل (مونوليث)',
    );
    await expectLater(
      find.byType(InfluenceScreen),
      matchesGoldenFile('goldens/influence_hall_frame_monolithic.png'),
    );
  });
}
