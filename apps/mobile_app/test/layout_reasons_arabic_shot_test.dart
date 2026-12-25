@Tags(['golden'])
library;

// The Arabic site-layout page as a picture, so the reason and warning blocks can
// be looked at and not only asserted on. Written to /downloads/layout-ar/.
//   flutter test test/layout_reasons_arabic_shot_test.dart

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/l10n.dart';
import 'package:astruct/layout_screen.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';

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
  for (final dir in ['/tmp/flutter', '/tmp/tc/flutter']) {
    final iconFile = File(
      '$dir/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (!iconFile.existsSync()) continue;
    final loader = FontLoader('MaterialIcons');
    loader.addFont(
      Future.value(ByteData.sublistView(iconFile.readAsBytesSync())),
    );
    await loader.load();
    break;
  }
}

void main() {
  setUpAll(_loadFonts);

  setUp(() {
    AppState.instance.project = Project(
      name: 'Site',
      modules: {
        'app': {'language': 'ar'},
        'layout': {
          'floors': 5,
          'thickness': 140.0,
          'fy': 400.0,
          'live': 5.0,
          'slope': 3.0,
          'slopeDir': 0.0,
          'minBay': 5.0,
          'appliedBoundary': '0,0; 18,0; 18,12; 0,12',
        },
        'slab': {'fcu': 30.0, 'thickness': 140.0, 'fy': 400.0},
        'loads': {'live': 5.0},
      },
    );
  });

  testWidgets('the Arabic page, reasons and warnings, as pictures', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 4200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('page'),
        child: appFrame(const LayoutScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('page')),
    );
    // The tab strip is a scrollable too, and it does not move vertically: the
    // page is the one that scrolls down.
    final page = find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .first;

    Future<void> picture(String name) async {
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1.5);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        expect(bytes, isNotNull);
        final dir = Directory('/downloads/layout-ar');
        if (!dir.existsSync()) dir.createSync(recursive: true);
        final path = '${dir.path}/$name';
        File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
        // ignore: avoid_print
        print('layout arabic render: $path ${image.width}x${image.height}');
        expect(File(path).lengthSync(), greaterThan(20000));
      });
    }

    // The warning block on the plan tab.
    await tester.scrollUntilVisible(
      find.text(tr('WHAT DOES NOT HOLD')),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await picture('warnings.png');

    // The reason block on the WHY tab. The page is scrolled back to its top
    // first: the plan tab above left it part way down.
    await tester.tap(find.text(tr('WHY')));
    await tester.pumpAndSettle();
    tester.state<ScrollableState>(page).position.jumpTo(0);
    await tester.pumpAndSettle();
    await picture('reasons.png');
  });
}
