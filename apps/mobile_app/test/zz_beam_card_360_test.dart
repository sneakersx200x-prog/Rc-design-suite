@Tags(['diagnostic'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/beam_line_screen.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';

// The beam line card on the phone it is read on: 360 px wide.
//
// It writes what it renders to /downloads so the layout can be looked at, and
// it fails on any block the renderer reports as overflowing, with the file and
// line that built it. The width is the phone's, the project has the grades and
// the fire period, so the page reaches the design block rather than the
// refusal.

Future<void> _load(String family, String path) async {
  final file = File(path);
  if (!file.existsSync()) return;
  final loader = FontLoader(family);
  loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  await loader.load();
}

void main() {
  setUpAll(() async {
    await _load('Manrope', 'assets/fonts/Manrope.ttf');
    await _load('NotoSansArabic', 'assets/fonts/NotoSansArabic-Regular.ttf');
  });

  Future<void> shot(
    WidgetTester tester,
    String name, {
    double ratio = 1.0,
  }) async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('shot')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: ratio);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      Directory('/downloads').createSync(recursive: true);
      File('/downloads/$name').writeAsBytesSync(data!.buffer.asUint8List());
      // ignore: avoid_print
      print('shot $name ${image.width}x${image.height}');
    });
  }

  /// Pumps the page and returns every overflow the renderer reported, with the
  /// line of the app that built the offending row.
  Future<List<String>> pumpIt(
    WidgetTester tester, {
    required double width,
    required double height,
    double textScale = 1.0,
  }) async {
    AppState.instance.project = Project(
      name: 'beam card 360',
      modules: {
        'app': {'language': 'en', 'theme': 'dark'},
        'beams': {'seismic': 'not stated'},
        'slab': {'fcu': 30, 'fy': 400},
      },
    );
    enterLoads();
    enterCover(fireHours: 2);
    final model = BuildingModel();
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final overflowed = <String>[];
    final previous = FlutterError.onError;
    FlutterError.onError = (details) => overflowed.add(details.toString());
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('shot'),
        child: appFrame(
          BeamLineScreen(line: model.beamLines.first, model: model),
        ),
      ),
    );
    await tester.pumpAndSettle();
    FlutterError.onError = previous;
    return overflowed;
  }

  void expectNoOverflow(List<String> overflowed, String where) {
    expect(
      overflowed,
      isEmpty,
      reason:
          'the card must fit the width it is read at: $where\n'
          '${overflowed.join('\n')}',
    );
  }

  testWidgets('the card at the phone\'s 360, text 1.0', (tester) async {
    final overflowed = await pumpIt(tester, width: 360, height: 2900);
    expectNoOverflow(overflowed, '360 px, text 1.0');
    expect(find.text('DESIGN'), findsOneWidget);
    expect(find.textContaining('Steel, sagging'), findsOneWidget);
    await shot(tester, 'beam-card-360-proof.png');
    await tester.pump(const Duration(milliseconds: 600));
  });

  testWidgets('the card at 360 with the reader\'s text at 2.0', (tester) async {
    final overflowed = await pumpIt(
      tester,
      width: 360,
      height: 4600,
      textScale: 2.0,
    );
    expectNoOverflow(overflowed, '360 px, text 2.0');
    expect(find.text('DESIGN'), findsOneWidget);
    await shot(tester, 'beam-card-360-proof-large-text.png');
    await tester.pump(const Duration(milliseconds: 600));
  });

  testWidgets('the card at 320 and 180, the narrow cases', (tester) async {
    for (final width in <double>[320, 180]) {
      final overflowed = await pumpIt(tester, width: width, height: 2400);
      expectNoOverflow(overflowed, '$width px');
      if (width == 180) {
        // The surface the broken screenshot was taken on: 360 px of image at
        // devicePixelRatio 2, which is half the width of a phone.
        await shot(tester, 'beam-card-360px-surface.png', ratio: 2.0);
      }
      await tester.pump(const Duration(milliseconds: 600));
    }
  });
}
