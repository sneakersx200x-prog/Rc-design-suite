// The stairs screen prints the stair engine's numbers, and says when a number
// was not computed instead of printing a zero.
//
// There was no test for this screen at all. The two assertions that matter are
// here and nothing else: the figures on the screen are the engine's own, and a
// value the engine did not compute reads as "not arranged", not as 0.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/stairs_project.dart';
import 'package:astruct/stairs_screen.dart';

Future<void> _loadManrope() async {
  final file = File('assets/fonts/Manrope.ttf');
  if (!file.existsSync()) return;
  final loader = FontLoader('Manrope');
  loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  await loader.load();
}

Future<void> open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(home: StairsScreen()));
  await tester.pumpAndSettle();
}

void main() {
  setUp(StairsProject.resetShared);
  setUpAll(_loadManrope);

  testWidgets('the space tab carries the engine riser and going', (
    tester,
  ) async {
    final l = StairsProject.shared.layout;
    await open(tester);

    expect(
      find.textContaining(l.riserMm.toStringAsFixed(0)),
      findsWidgets,
      reason: 'the riser on the screen must be the engine number',
    );
    expect(
      find.textContaining(l.treadMm.toStringAsFixed(0)),
      findsWidgets,
      reason: 'the going on the screen must be the engine number',
    );
  });

  testWidgets('a value the engine did not compute reads as not arranged', (
    tester,
  ) async {
    final l = StairsProject.shared.layout;
    await open(tester);
    if (l.risersPerFlight.isEmpty) {
      expect(find.textContaining('not arranged'), findsWidgets);
    } else {
      // The engine arranged this flight, so the row prints the arrangement and
      // the words for an uncomputed value must not appear: a zero here would
      // read as "arranged into zero risers".
      expect(find.textContaining('not arranged'), findsNothing);
      expect(find.textContaining(l.risersPerFlight.join(' + ')), findsWidgets);
    }
  });
}
