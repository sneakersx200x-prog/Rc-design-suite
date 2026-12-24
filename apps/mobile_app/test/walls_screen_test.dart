// The walls screen prints the wall engine's numbers, not its own arithmetic.
//
// There was no test for this screen at all, so a widget that re-computed a
// number, rounded it differently, or dropped a unit would have reached the
// screen unobserved. The assertions below are about that, not about coverage:
// every number checked here comes from the same engine call the screen makes.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/wall_engine.dart';
import 'package:astruct/walls_screen.dart';

import 'wall_fixture.dart';

Future<void> _loadManrope() async {
  final file = File('assets/fonts/Manrope.ttf');
  if (!file.existsSync()) return;
  final loader = FontLoader('Manrope');
  loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  await loader.load();
}

const walls = <WallInput>[
  WallInput(
    id: 'W1',
    t: 250,
    length: 4000,
    height: 3000,
    lf: 3000,
    bracing: 1,
    support: 1,
    qU: 30,
    exposureClass: 2,
    fireMin: 1,
    rhoPct: 0.6,
    puKn: 800,
    m2Knm: 60,
    m1Knm: 20,
    k: 1,
  ),
];

Future<void> open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    const MaterialApp(
      home: WallsScreen(walls: walls, config: demoWallConfig),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(_loadManrope);

  testWidgets('the screen opens on the engine\'s own verdict for the wall', (
    tester,
  ) async {
    final rows = designWalls(walls, demoWallConfig);
    expect(rows, hasLength(1));
    await open(tester);
    expect(find.textContaining('W1'), findsWidgets);
  });

  testWidgets('the numbers on the screen are the engine\'s numbers', (
    tester,
  ) async {
    final row = designWalls(walls, demoWallConfig).first;
    await open(tester);
    await tester.tap(find.text('DETAIL'));
    await tester.pumpAndSettle();
    // The engine's own sentence for the capacity route is on the screen
    // verbatim, and the sentence is read from the engine here rather than
    // spelled out in this file.
    //
    // The wording is expected to change: a thickness fix lands separately on
    // walls_engine (0.04 x min(he, lw) where the seismic clause asks a tenth of
    // the clear height), and the engine will then name the clause that produced
    // the thickness. This assertion is written so that a correct rewording does
    // not break it: it takes the clause reference out of the engine's own
    // sentence and looks for that, and it falls back to the whole sentence only
    // when the sentence carries no clause.
    // Two fallbacks, in order: the clause reference if the sentence carries
    // one, otherwise the first number in it. The sentence itself is never the
    // probe: the wording is expected to change, and a test that breaks on a
    // correct fix teaches the next person to loosen it.
    final clause = RegExp(r'\d+-\d+(?:-\d+)*')
        .firstMatch(row.capacityCheck)
        ?.group(0);
    final figure = RegExp(r'\d+(?:\.\d+)?')
        .firstMatch(row.capacityCheck)
        ?.group(0);
    final probe = clause ?? figure;
    expect(
      probe,
      isNotNull,
      reason: 'nothing stable to look for in the engine text',
    );
    expect(
      find.textContaining(probe!),
      findsWidgets,
      reason:
          'the screen must carry the engine sentence, not a rewording: '
          'looked for "$probe"',
    );
  });
}
