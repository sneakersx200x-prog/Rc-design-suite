@Tags(['golden'])
library;

// The Arabic stairs sheet as a picture, at the width the phone is: 360 dp.
// Written to /downloads/stairs-ar/.
//   flutter test test/stairs_arabic_shot_test.dart
//
// The render test says the screen prints Arabic; this one is so the sheet can
// be looked at - the rows, the states and the limits table, with the numbers
// and the clause references still Latin inside the Arabic.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/l10n.dart';
import 'package:astruct/stairs_screen.dart';

import 'app_frame.dart';
import 'full_project_fixture.dart';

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
    final p = fullFixtureProject();
    p.setValue('app', 'language', 'ar');
    AppState.instance.project = p;
  });

  testWidgets('the Arabic stairs sheet, as a picture', (tester) async {
    // 1080 by 3600 at 3x is a 360 dp phone, taller than the sheet.
    tester.view.physicalSize = const Size(1080, 3600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('page'),
        child: appFrame(const StairsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('page')),
    );

    Future<void> picture(String name) async {
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1.5);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        expect(bytes, isNotNull);
        final dir = Directory('/downloads/stairs-ar');
        if (!dir.existsSync()) dir.createSync(recursive: true);
        final path = '${dir.path}/$name';
        File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
        // ignore: avoid_print
        print('stairs arabic render: $path ${image.width}x${image.height}');
        expect(File(path).lengthSync(), greaterThan(20000));
      });
    }

    await picture('geometry.png');

    // The design tab: the flight's numbers, its states and the limits table.
    await tester.tap(find.text(tr('DESIGN')).first);
    await tester.pumpAndSettle();
    await picture('design.png');

    // The steel tab: the check names, their verdicts and the long notes, which
    // is where a paragraph that wraps badly shows at 360 dp.
    await tester.tap(find.text(tr('STEEL')).first);
    await tester.pumpAndSettle();
    await picture('steel.png');
  });
}
