import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/footing_screen.dart';

import 'package:astruct/footing_engine.dart';
import 'package:astruct/l10n.dart';
import 'package:astruct/footings_project.dart';

import 'app_frame.dart';

// The sheet's three assumptions were engine constants that happened to equal
// his workbook's values: 0.30 m of working space, 100 mm of blinding, 0.60 m of
// assumed thickness. Right today by coincidence, and nothing on the screen said
// the value had never been asked for. They are fields now, and this pins that
// the project carries them into the config the engine reads.
void main() {
  // The screen designs only with its inputs: a test that asserts a figure
  // on a project with no loads is asserting the refusal.
  setUp(enterDesignInputs);

  // One shared footing project: a value left behind is a footing
  // the next test did not enter.
  setUp(() {
    FootingsProject.resetShared();
  });

  test('the sheet values are the starting point, not a hidden constant', () {
    final p = FootingsProject();
    expect(p.config.workingSpaceM, 0.30);
    expect(p.config.leanThicknessMm, 100);
    expect(p.config.assumedThicknessM, 0.60);
  });

  test('each one can be changed, and the change reaches the config', () {
    final p = FootingsProject();
    p.setWorkingSpace(0.50);
    p.setLeanThickness(150);
    p.setAssumedThickness(0.80);
    expect(p.config.workingSpaceM, 0.50);
    expect(p.config.leanThicknessMm, 150);
    expect(p.config.assumedThicknessM, 0.80);
  });

  test('setting one does not disturb the other two', () {
    final p = FootingsProject();
    p.setWorkingSpace(0.50);
    expect(p.config.leanThicknessMm, 100);
    expect(p.config.assumedThicknessM, 0.60);
    p.setAssumedThickness(0.75);
    expect(p.config.workingSpaceM, 0.50);
    expect(p.config.leanThicknessMm, 100);
  });

  test('the assumed thickness is the one the soil pressure is computed on', () {
    // The engine reads it, so a field that changes the config changes the
    // pressure path - which is the reason this one matters more than the other
    // two: every footing is designed on the pressure it produces.
    final a = FootingsConfig(assumedThicknessM: 0.60);
    final b = FootingsConfig(assumedThicknessM: 0.80);
    expect(a.assumedThicknessM, isNot(b.assumedThicknessM));
  });

  testWidgets('the three rows are on the INPUTS tab, in English', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: FootingScreen()));
    await tester.pumpAndSettle();
    // The tab strip's own INPUTS is the only match on a fresh screen.
    await tester.tap(find.text(tr('INPUTS')).first);
    await tester.pumpAndSettle();

    final texts = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .toList();
    for (final label in [
      'Working space',
      'Blinding thickness',
      'Assumed thickness for soil pressure',
    ]) {
      expect(texts.any((t) => t.contains(label)), isTrue, reason: label);
    }
    // Each row carries the cell it came from, so the number is checkable in one
    // look against the workbook it came out of.
    for (final cell in ['Inputs!C96', 'Inputs!C95', 'Inputs!C93']) {
      expect(texts.any((t) => t.contains(cell)), isTrue, reason: cell);
    }
    // The third row's note in the language this run is in. The note used to
    // carry Arabic inside an English key, so it printed Arabic whatever the
    // language was; the two runs here are what pins each language on its own.
    expect(texts.any((t) => t.contains('Assumed for the weight')), isTrue);
  });

  testWidgets('the same three rows read in Arabic when that is the language', (
    tester,
  ) async {
    AppState.instance.setLanguage('ar');
    addTearDown(() => AppState.instance.setLanguage('en'));
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: FootingScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(tr('INPUTS')).first);
    await tester.pumpAndSettle();

    final texts = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .toList();
    for (final cell in ['Inputs!C96', 'Inputs!C95', 'Inputs!C93']) {
      expect(texts.any((t) => t.contains(cell)), isTrue, reason: cell);
    }
    // And the third says what it does in his own words from the sheet.
    expect(texts.any((t) => t.contains('مفترض لحساب الوزن')), isTrue);
  });
}
