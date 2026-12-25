@Tags(['diagnostic'])
library;

// The page-marker sweep, looked at rather than asserted on: the beam guide, the
// wall guide, and the seismic card an engine writes. Written to /downloads/notation.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/beam_line_screen.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/guide_steps.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/wall_guide_screen.dart';
import 'package:astruct/walls_engine.dart';

Future<void> _loadFonts() async {
  for (final e in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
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

  Future<void> shot(
    WidgetTester tester,
    Widget child,
    String name, {
    bool dark = true,
  }) async {
    tester.view.physicalSize = const Size(360, 1500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    // The palette is published above the navigator, as main.dart does it: a
    // screen pumped without its own scope draws the Material default and the
    // card comes out unreadable, which is a harness defect, not a screen one.
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('shot'),
        child: MaterialApp(
          theme: appTheme(dark ? Brightness.dark : Brightness.light),
          darkTheme: appTheme(dark ? Brightness.dark : Brightness.light),
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          debugShowCheckedModeBanner: false,
          builder: (context, c) => SheetScope(
            palette: dark ? SheetPalette.dark : SheetPalette.light,
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: c ?? const SizedBox.shrink(),
            ),
          ),
          home: child,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('shot')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2.0);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final dir = Directory('/downloads/notation');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      File('${dir.path}/$name').writeAsBytesSync(bytes!.buffer.asUint8List());
      // ignore: avoid_print
      print('notation shot: ${dir.path}/$name ${image.width}x${image.height}');
    });
  }

  setUp(() {
    AppState.instance.project = Project(
      name: 'p',
      modules: {
        'app': {'language': 'ar', 'theme': 'dark'},
      },
    );
  });

  testWidgets('the beam guide', (tester) async {
    await shot(
      tester,
      GuideStepsScreen(
        title: 'Beam guide',
        subtitle: 'ECP 203/2025',
        steps: beamGuideStepData(),
      ),
      'beam-guide.png',
    );
  });

  testWidgets('the wall guide', (tester) async {
    await shot(
      tester,
      WallGuideScreen(
        input: WallInput(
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
      ),
      'wall-guide.png',
      // The wall guide is drawn in the light palette, which is the one the
      // repository's own render of this screen uses.
      dark: false,
    );
  });

  testWidgets('the seismic card an engine writes', (tester) async {
    final model = BuildingModel();
    await shot(
      tester,
      BeamLineScreen(line: model.beamLines.first, model: model),
      'seismic-card.png',
    );
  });
}
