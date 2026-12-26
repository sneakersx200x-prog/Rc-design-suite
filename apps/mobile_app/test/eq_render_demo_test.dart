@Tags(['golden'])
library;

// One renderer, three places: a guide step on a phone, the walls guide's own
// card, and the A4 report page. The two-level and the three-level equations are
// the guide data's own, not examples written for a screenshot: the beams guide's
// qcu step and the walls guide's k step.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/beam_guide.dart';
import 'package:astruct/guide_steps.dart';
import 'package:astruct/report/report_doc.dart';
import 'package:astruct/report/report_page.dart';
import 'package:astruct/wall_guide.dart';
import 'package:astruct/wall_guide_screen.dart';

import 'app_frame.dart';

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
    'NotoSansMath': 'assets/fonts/NotoSansMath-Regular.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons': pick(
      'test/fixtures/fonts/MaterialIcons-Regular.otf',
      'test/fixtures/fonts/MaterialIcons-Regular.otf',
    ),
  }.entries) {
    final f = File(e.value);
    if (!f.existsSync()) continue;
    final l = FontLoader(e.key);
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await l.load();
  }
}

const _wallInput = WallInput(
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
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  // The app's language, for the same reason `appFrame` sets it: this harness
  // builds its own MaterialApp and set nothing, so the guide's chrome came out
  // English under an Arabic card - the bottom bar read Home / Modules /
  // Projects / Tools / Settings while every step beside it was Arabic. The
  // guide's own title stays English because the app authors it in English.
  setUp(() => AppState.instance.setLanguage('ar'));

  testWidgets('beams guide, the qcu step: a two-level fraction', (t) async {
    t.view.physicalSize = const Size(360, 1600);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        // Pinned, not inherited: without the sheet scope these two screens
        // resolve the default palette, which is how x_eq_two_level came to be
        // recorded dark while x_eq_three_level was recorded light. The theme
        // and the scope are what the app actually runs in.
        theme: appTheme(Brightness.light),
        builder: appSheetScope,
        home: GuideStepsScreen(
          title: 'Beam guide',
          subtitle: 'ECP 203/2025',
          steps: beamGuideStepData(),
          gaps: const [],
          moves: const [],
          intro: beamGuideIntro,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.textContaining('مقاومة الخرسانة للقص'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('goldens/x_eq_two_level.png'),
    );
  });

  testWidgets('walls guide, the k step: three levels inside a denominator', (
    t,
  ) async {
    t.view.physicalSize = const Size(360, 1600);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appTheme(Brightness.light),
        builder: appSheetScope,
        home: WallGuideScreen(input: _wallInput),
      ),
    );
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.textContaining('معامل k'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('goldens/x_eq_three_level.png'),
    );
  });

  testWidgets('the report page carries the same two laws', (t) async {
    // The page is 595 by 842 logical points; at 2x that is 1190 by 1684
    // physical, and anything less overflows the page's own row widths.
    t.view.physicalSize = const Size(1190, 1684);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);
    final kStep = wallGuideSteps.firstWhere((s) => s.key == 'k');
    final qcuStep = beamGuideSteps.firstWhere((s) => s.key == 'qcu');
    final doc = ReportDoc(
      projectName: 'b498',
      title: 'BEAM B8',
      subtitle: 'flexure and shear',
      meta: const [
        ReportRow(label: 'b x h', value: '250 x 700', unit: 'mm'),
        ReportRow(label: 'fcu', value: '30', unit: 'N/mm2'),
      ],
      sections: [
        ReportSection(
          'DESIGN',
          const [
            ReportRow(label: 'As,min', value: '410', unit: 'mm2'),
            ReportRow(label: 'qcu', value: '0.96', unit: 'N/mm2'),
          ],
          note:
              'The laws these rows come from, drawn with the same renderer as '
              'the screens.',
          eqs: [qcuStep.eq!, kStep.eq!],
        ),
      ],
      verdictWord: 'OK',
      verdictNote: 'Arithmetic only on this page; no code check behind it.',
    );
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Center(child: ReportPage(doc: doc)),
      ),
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(ReportPage),
      matchesGoldenFile('goldens/x_eq_report_page.png'),
    );
  });
}
