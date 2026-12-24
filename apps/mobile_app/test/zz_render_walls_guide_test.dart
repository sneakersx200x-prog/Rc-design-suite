@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/walls_screen.dart';
import 'package:astruct/wall_guide_screen.dart';
import 'package:astruct/walls_engine.dart';

Future<void> _loadFonts() async {
  String pick(String a, String b) => File(a).existsSync() ? a : b;
  final latin = pick(
    'test/fixtures/fonts/DejaVuSans.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
  );
  final naskh = pick(
    'test/fixtures/fonts/NotoNaskhArabic-Regular.ttf',
    '/usr/share/fonts/truetype/noto/NotoNaskhArabic-Regular.ttf',
  );
  final roboto = FontLoader('Roboto');
  for (final path in [latin, naskh]) {
    final f = File(path);
    if (!f.existsSync()) continue;
    roboto.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
  }
  await roboto.load();
  for (final e in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons': pick(
      'test/fixtures/fonts/MaterialIcons-Regular.otf',
      '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ),
  }.entries) {
    final f = File(e.value);
    if (!f.existsSync()) continue;
    final l = FontLoader(e.key);
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await l.load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);
  for (final c in [
    ('ar', 'light', 'guide'),
    ('ar', 'light', 'walls'),
    ('ar', 'light', 'guide-empty'),
  ]) {
    testWidgets('walls ${c.$3} ${c.$1} ${c.$2}', (t) async {
      AppState.instance.project = Project(
        name: 'r',
        modules: {
          'app': {'language': c.$1, 'theme': c.$2},
        },
      );
      AppState.instance.revision.value++;
      t.view.physicalSize = Size(360, c.$3.startsWith('guide') ? 7600 : 800);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      final filled = c.$3 == 'guide';
      final guideInput = WallInput(
        t: 200,
        hw: 3000,
        lw: 4000,
        lf: 4000,
        braced: true,
        support: Support.multiple,
        n: 1500,
        m: 150,
        rho: 0.5,
        fcu: 30,
        fy: 360,
        qU: filled ? 120 : null,
        exposureClass: filled ? 2 : null,
        fireMin: filled ? 60 : null,
      );
      // The palette is published above the navigator, as main.dart does it. A
      // screen read out of the Material theme's brightness instead, and a
      // golden pumped without its theme drew the dark palette for a case whose
      // name says light: a card whose text is dark ink on a dark ground came
      // out empty and the golden enshrined it.
      final palette = c.$2 == 'light' ? SheetPalette.light : SheetPalette.dark;
      await t.pumpWidget(
        MaterialApp(
          builder: (context, child) => SheetScope(
            palette: palette,
            child: Directionality(
              textDirection: c.$1 == 'ar'
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
          home: c.$3.startsWith('guide')
              ? WallGuideScreen(input: guideInput)
              : const WallsScreen(),
        ),
      );
      await t.pumpAndSettle();
      await expectLater(
        find.byType(Scaffold).first,
        matchesGoldenFile('goldens/zz_walls_${c.$3}_${c.$1}_${c.$2}.png'),
      );
    });
  }
}
