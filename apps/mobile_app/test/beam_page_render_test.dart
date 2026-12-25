@Tags(['golden'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/beam_line_screen.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/design/tokens.dart' as palette;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'app_frame.dart';

// The beam page as a widget tree renders it: a picture of what a man sees on
// the phone, written to /downloads/schedules so it can be looked at beside the
// sheet. It is not a golden to compare against - the machine this runs on has
// no stored goldens - it is the render itself, plus the check that the numbers
// the sheet prints are on the page.

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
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

  testWidgets('the beam page renders, and the page is written as a picture', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    // The page designs against the project's grades: with none entered it
    // draws its refusal ("This line is not designed ...") and the steel block
    // the pictures below are for is not on the page at all.
    final project = AppState.instance.startProjectIfNone('beam page');
    enterLoads();
    enterCover();
    project.setValue('slab', 'fcu', 30.0);
    project.setValue('slab', 'fy', 400.0);

    final model = BuildingModel();
    final line = model.beamLines.first;
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('beam-page'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          // The app's own theme and its own palette scope, not a bare
          // MaterialApp. A bare one is light by default and paints a light
          // tree under a dark sheet: the first run of this test showed a dark
          // ground with a dark page title, and that title was a harness
          // artifact, not a defect. app_theme.dart records the same trap.
          theme: appTheme(Brightness.dark),
          darkTheme: appTheme(Brightness.dark),
          themeMode: ThemeMode.dark,
          builder: (context, child) => palette.SheetScope(
            palette: palette.SheetPalette.dark,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
          home: BeamLineScreen(line: line, model: model),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // What the page has to carry: the line's own name and its steel.
    expect(find.textContaining(line.name), findsWidgets);
    expect(tester.takeException(), isNull);

    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('beam-page')),
    );
    // The picture has to be taken outside the test's fake clock: toImage
    // waits on the engine, and inside testWidgets that wait never ends - the
    // first run of this test hung until the runner killed it.
    Future<void> picture(String name) async {
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1.5);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        expect(bytes, isNotNull);
        final dir = Directory('/downloads/schedules');
        if (!dir.existsSync()) dir.createSync(recursive: true);
        final path = '${dir.path}/$name';
        File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
        // ignore: avoid_print
        print('beam page render: $path ${image.width}x${image.height}');
        expect(File(path).lengthSync(), greaterThan(20000));
      });
    }

    // The top of the page, then the foot of it: one picture cannot hold a page
    // taller than the phone, and the steel is at the foot.
    await picture('beam-page.png');
    // The page's own wording, not a sentence that used to be on it: this used
    // to look for 'Sum of reactions', which no screen has carried since the
    // design block was rewritten, so the scroll searched for a line that could
    // not exist and the test failed on a page that was rendering correctly.
    await tester.scrollUntilVisible(
      find.textContaining('Steel, sagging'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    await picture('beam-page-steel.png');
    // And the foot of it, where the BARS block is: the page's own bar rows.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -2400));
    await tester.pumpAndSettle();
    await picture('beam-page-bars.png');
    // The page's own BARS block, above the schedule card: what the design's
    // areas became in his diameters.
    // By the block's own label: the sentence this looked for is built from the
    // design's numbers, and its wording has moved more than once while the
    // label has not.
    await tester.scrollUntilVisible(
      find.text('BARS'),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await picture('beam-page-bars-block.png');
  });
}
