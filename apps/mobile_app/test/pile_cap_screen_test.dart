// The pile cap screen designs from the app's own numbers. There is no workbook
// in this path any more: the screen opens with the starter cap, designs it on
// the engine, and the INPUTS tab edits it.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/pile_cap_engine.dart';
import 'package:astruct/pile_cap_project.dart';
import 'package:astruct/pile_cap_screen.dart';

Future<void> _loadManrope() async {
  final file = File('assets/fonts/Manrope.ttf');
  if (!file.existsSync()) return;
  final loader = FontLoader('Manrope');
  loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  await loader.load();
}

void main() {
  // The screen designs the cap the project holds, and a cap has no grades of
  // its own: these tests are about the screen, so they give it the reference
  // grades the engine's expected numbers were computed at.
  setUp(() {
    PileCapProject.resetShared();
    PileCapProject.shared.update(
      const PileCapInput(fcu: 30, fy: 400, maxAggregateMm: 20),
    );
  });
  setUpAll(_loadManrope);

  Future<void> open(WidgetTester tester) async {
    // The screen designs whatever the shared project holds, so the test states
    // that project instead of inheriting it: the starter cap carries no grades,
    // and a screen opened on it shows the refusal panel rather than a design.
    PileCapProject.resetShared();
    PileCapProject.shared.update(
      PileCapProject.shared.input.copyWith(fcu: 30, fy: 400),
    );
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: PileCapScreen()));
    await tester.pumpAndSettle();
  }

  testWidgets('opens on the engine design of the starter cap', (tester) async {
    final design = designPileCap(
      const PileCapInput(fcu: 30, fy: 400, maxAggregateMm: 20),
    )!;
    await open(tester);

    // The screen shows the engine's own answers, not a table read from a file.
    // It counts the checks in the header's own row - «Over limit n of N» - and
    // no longer prints a bare «13 CHECKS», which is what this test used to
    // look for while the screen had already stopped printing it.
    expect(find.textContaining('of ${design.checks.length}'), findsWidgets);
    expect(
      find.textContaining(design.pileLoadMaxKn.toStringAsFixed(1)),
      findsWidgets,
    );
    expect(find.textContaining('REVIEW'), findsWidgets);
  });

  testWidgets('the inputs tab carries the cap the design came from', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('INPUTS'));
    await tester.pumpAndSettle();

    final input = const PileCapInput(fcu: 30, fy: 400, maxAggregateMm: 20);
    expect(find.text('${input.lengthMm.toStringAsFixed(0)}'), findsWidgets);
    expect(find.text('${input.puKn.toStringAsFixed(0)}'), findsWidgets);
  });

  testWidgets('editing the load redesigns the cap', (tester) async {
    await open(tester);
    await tester.tap(find.text('INPUTS'));
    await tester.pumpAndSettle();

    // 6000 kN typed with Arabic-Indic digits, because that is his keyboard.
    final field = find.text('6000').first;
    await tester.enterText(field, '١٢٠٠٠');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    final before = designPileCap(
      const PileCapInput(fcu: 30, fy: 400, maxAggregateMm: 20),
    )!.pileLoadMaxKn;
    final after = designPileCap(
      const PileCapInput(
        fcu: 30,
        fy: 400,
        maxAggregateMm: 20,
      ).copyWith(puKn: 12000),
    )!.pileLoadMaxKn;
    expect(after, greaterThan(before));

    // The redesign is what the cap tab now shows.
    await tester.tap(find.text('CAP'));
    await tester.pumpAndSettle();
    expect(find.textContaining(after.toStringAsFixed(1)), findsWidgets);
  });
}
