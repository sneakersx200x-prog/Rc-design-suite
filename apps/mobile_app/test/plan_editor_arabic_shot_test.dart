@Tags(['golden'])
library;

// The plan editor in Arabic, in the three states a reader actually meets:
// as it opens on a drawing, with a member picked, and with the pointer on a
// point the snap has caught.
//
// The sheet paints most of what it says, so a finder reads almost none of it
// and no key test sees it. The only honest measurement is the picture.
// Written to /downloads/plan-ar/.
//   flutter test test/plan_editor_arabic_shot_test.dart

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/l10n.dart';
import 'package:astruct/plan_editor/plan_canvas.dart';
import 'package:astruct/plan_editor/plan_doc.dart';
import 'package:astruct/plan_editor/plan_editor_screen.dart';
import 'package:astruct/plan_editor/plan_layers.dart';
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

/// One of every kind, so the key has every entry and the members list a row.
PlanDoc _fullDoc() => const PlanDoc(
  seq: 7,
  runs: [
    PlanRun(id: 'w1', a: Offset(0, 0), b: Offset(6, 0)),
    PlanRun(id: 'w2', a: Offset(6, 0), b: Offset(6, 4)),
    PlanRun(
      id: 'b1',
      a: Offset(0, 2),
      b: Offset(6, 2),
      thicknessM: 0.30,
      layer: PlanLayer.beams,
    ),
  ],
  columns: [
    PlanColumn(id: 'c1', at: Offset(0, 0)),
    PlanColumn(id: 'c2', at: Offset(6, 4)),
  ],
  openings: [PlanOpening(id: 'o1', a: Offset(2, 1), b: Offset(3, 2))],
);

void main() {
  setUpAll(_loadFonts);

  setUp(() {
    AppState.instance.project = Project(
      name: 'خطة',
      modules: {
        'model': {
          'xSpans': [3.0, 3.0],
          'ySpans': [4.0],
          'floors': 5,
        },
      },
    );
  });

  tearDown(() => AppState.instance.project = null);

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('page'),
        child: appFrame(
          PlanEditorScreen(initial: _fullDoc(), onChanged: (_) {}),
          language: 'ar',
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
  }

  Future<void> shoot(WidgetTester tester, String name) async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('page')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1.5);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      expect(bytes, isNotNull);
      final dir = Directory('/downloads/plan-ar');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      final path = '${dir.path}/$name';
      File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
      // ignore: avoid_print
      print('plan editor render: $path ${image.width}x${image.height}');
      expect(File(path).lengthSync(), greaterThan(20000));
    });
  }

  Offset screenOf(WidgetTester tester, Offset model) {
    final rect = tester.getRect(find.byType(PlanCanvas));
    final vp = tester.widget<PlanCanvas>(find.byType(PlanCanvas)).viewport;
    return rect.topLeft + vp.toScreen(model);
  }

  testWidgets('the editor as it opens on a drawing', (tester) async {
    await open(tester);
    await shoot(tester, 'editor-open-tall.png');
  });

  testWidgets('a wall picked: the strip of actions it offers', (tester) async {
    await open(tester);
    // The wall tool is the one the sheet opens on, so a tap on the drawing
    // starts a wall. Picking a member is the select tool's job.
    await tester.tap(find.text(tr('SELECT')));
    await tester.pump();
    // The wall runs from (0,0) to (6,0); its middle is a point on it.
    await tester.tapAt(screenOf(tester, const Offset(3, 0)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await shoot(tester, 'editor-picked-tall.png');
  });

  testWidgets('the pointer on a point the snap has caught', (tester) async {
    await open(tester);
    // One tap anchors a wall; dragging from there to the corner at (6,4) puts
    // the pointer on a wall end, which is what the snap reports.
    final start = screenOf(tester, const Offset(0, 0));
    final end = screenOf(tester, const Offset(6, 4));
    final g = await tester.startGesture(start);
    await tester.pump();
    await g.moveTo(end);
    await tester.pump();
    await shoot(tester, 'editor-snapped-tall.png');
    await g.up();
    await tester.pump();
  });
}
