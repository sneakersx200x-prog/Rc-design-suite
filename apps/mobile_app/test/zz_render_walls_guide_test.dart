@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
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
  for (final c in [('ar', 'light', 'guide'), ('ar', 'light', 'walls')]) {
    testWidgets('walls ${c.$3} ${c.$1} ${c.$2}', (t) async {
      AppState.instance.project = Project(
        name: 'r',
        modules: {
          'app': {'language': c.$1, 'theme': c.$2},
        },
      );
      AppState.instance.revision.value++;
      t.view.physicalSize = Size(360, c.$3 == 'guide' ? 6000 : 800);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: c.$3 == 'guide'
              ? WallGuideScreen(
                  input: const WallInput(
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
                    qU: 120,
                    exposureClass: 2,
                    fireMin: 60,
                  ),
                )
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
