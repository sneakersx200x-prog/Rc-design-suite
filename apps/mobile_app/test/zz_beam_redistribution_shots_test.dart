@Tags(['diagnostic'])
library;

import 'dart:io';
import 'dart:typed_data';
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

// The redistribution on the card, at the phone's own width.
//
// Two pictures, because the finding is a pair: on a continuous line the moment
// drops ten per cent and the hogging steel stays where the minimum put it, and
// a single span has nothing to redistribute and says nothing at all. A shot of
// one without the other is not evidence of either.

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

  Future<void> shot(WidgetTester tester, String name) async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('shot')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1.0);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      Directory('/downloads').createSync(recursive: true);
      File('/downloads/$name').writeAsBytesSync(data!.buffer.asUint8List());
      // ignore: avoid_print
      print('shot $name ${image.width}x${image.height}');
    });
  }

  Future<List<String>> pumpIt(
    WidgetTester tester, {
    required List<double> xSpans,
    required double height,
  }) async {
    AppState.instance.project = Project(
      name: 'redistribution card',
      modules: {
        'app': {'language': 'en', 'theme': 'dark'},
        'beams': {'seismic': 'not stated'},
        'slab': {'fcu': 30, 'fy': 400},
      },
    );
    enterLoads();
    enterCover(fireHours: 2);
    final model = BuildingModel(xSpans: xSpans);
    tester.view.physicalSize = Size(360, height);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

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

  testWidgets(
    'a continuous line: the redistribution and the steel it did not move',
    (tester) async {
      final overflowed = await pumpIt(
        tester,
        xSpans: const [5, 5, 5],
        height: 2200,
      );
      expect(overflowed, isEmpty, reason: overflowed.join('\n'));

      // The two lines the picture has to hold at once.
      final redistribution = find.textContaining('% on the interior supports');
      expect(redistribution, findsOneWidget);
      // The hogging row is printed either way; which sentence it prints is the
      // finding, so it is read rather than required.
      final hogging = find.textContaining('Steel, hogging');
      final hogValue = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? '')
          .firstWhere(
            (s) => s.contains('mm2 for M-') || s.contains('As,min governs'),
            orElse: () => 'none',
          );
      // ignore: avoid_print
      print('HOGGING| $hogValue');

      final redTop = tester.getTopLeft(redistribution).dy;
      final hogTop = tester.getTopLeft(hogging).dy;
      final frameHeight = tester.view.physicalSize.height;
      // ignore: avoid_print
      print(
        'POSITIONS redistribution $redTop, hogging $hogTop, frame $frameHeight',
      );
      expect(redTop, lessThan(frameHeight));
      expect(hogTop, lessThan(frameHeight));

      for (final t in tester.widgetList<Text>(find.byType(Text))) {
        final s = t.data ?? '';
        if (s.contains('kN.m') || s.contains('mm2')) {
          // ignore: avoid_print
          print('ROW| $s');
        }
      }

      await shot(tester, 'beam-card-redistribution-360.png');
      await tester.pump(const Duration(milliseconds: 600));
    },
  );

  testWidgets('a single span: no redistribution line at all', (tester) async {
    final overflowed = await pumpIt(tester, xSpans: const [6], height: 2200);
    expect(overflowed, isEmpty, reason: overflowed.join('\n'));
    expect(find.textContaining('% on the interior supports'), findsNothing);
    expect(find.textContaining('Redistribution'), findsNothing);
    expect(find.text('DESIGN'), findsOneWidget);
    await shot(tester, 'beam-card-single-span-360.png');
    await tester.pump(const Duration(milliseconds: 600));
  });
}
