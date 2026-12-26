@Tags(['golden'])
library;

// The load chain screen in Arabic, as a picture, so every row it prints can be
// read and not only counted.
//
// The screen hands a label and a source sentence to each row as display
// parameters, and a display parameter prints as written: the English rows were
// invisible to the key test and visible to the reader. Written to
// /downloads/load-chain-ar/.
//   flutter test test/load_chain_arabic_shot_test.dart

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/l10n.dart';
import 'package:astruct/load_chain_screen.dart';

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
    // The same project the English golden uses, entered through the app's own
    // doors so the chain computes what the screen shows.
    AppState.instance.startProjectIfNone('load chain ar');
    enterSurvey();
    AppState.instance.touch('cover', 'exposure', 'carbonation');
    AppState.instance.touch('cover', 'aggregate', 'carbonate');
    for (final k in ['slab', 'beam', 'column', 'footing']) {
      AppState.instance.touch('cover', k, k == 'footing' ? 50.0 : 25.0);
    }
    AppState.instance.touch('cover', 'fireHours', 2.0);
    AppState.instance.touch('cover', 'slabThickness', 140.0);
    AppState.instance.touch('slab', 'fcu', 30.0);
    AppState.instance.touch('slab', 'fy', 400.0);
    AppState.instance.touch('footings', 'haunchSingle', 400.0);
    AppState.instance.touch('footings', 'haunchCombined', 300.0);
    enterLoads();
    enterFootingInputs();
  });

  Future<void> shoot(WidgetTester tester, String name) async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('page')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1.5);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      expect(bytes, isNotNull);
      final dir = Directory('/downloads/load-chain-ar');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      final path = '${dir.path}/$name';
      File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
      // ignore: avoid_print
      print('load chain render: $path ${image.width}x${image.height}');
      expect(File(path).lengthSync(), greaterThan(20000));
    });
  }

  testWidgets('the chain in Arabic: columns, panels, totals', (tester) async {
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('page'),
        child: appFrame(const LoadChainScreen(), language: 'ar'),
      ),
    );
    await tester.pumpAndSettle();
    await shoot(tester, 'columns.png');

    await tester.tap(find.text(tr('Panels')).last);
    await tester.pumpAndSettle();
    await shoot(tester, 'panels.png');

    await tester.tap(find.text(tr('Totals')).last);
    await tester.pumpAndSettle();
    await shoot(tester, 'totals.png');
  });
}
