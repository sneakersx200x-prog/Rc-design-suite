import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/project_store.dart';

import 'loads_fixture.dart';

// The element sheet and the cover card must print the same fire verdict.
//
// cover_drift_test holds the store to one reader. This one holds the screens to
// it: with a project whose column cover is 40 mm (the 2 h requirement) the
// column sheet has to say so, and with 25 mm it has to say the opposite. A
// sheet that builds its own defaults prints 25 in both cases and fails here.

Future<void> _loadManrope() async {
  final file = File('assets/fonts/Manrope.ttf');
  if (!file.existsSync()) return;
  final loader = FontLoader('Manrope');
  loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  await loader.load();
}

void main() {
  setUpAll(_loadManrope);

  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('mansha-cover-screens');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
    await AppState.instance.ensureLoaded();
    AppState.instance.setLanguage('en');
    // The screen reads the open project, and a project with no loads designs
    // no column: the design refuses by name instead of sizing on a number the
    // app supplied. The inputs here produce 30 kN/m2, which is a design load
    // the column engine will design on.
    final p = AppState.instance.startProjectIfNone('cover drift');
    putLoadsFor(p, 30.0);
    // The two grades are the project's, and neither the column nor the beam is
    // designed without them: the screens would print a refusal about the grade
    // instead of the fire verdict this file is about. 30/420 is his workbook's
    // pair, and it is stated here rather than supplied by the app.
    AppState.instance.touch('slab', 'fcu', 30.0);
    AppState.instance.touch('slab', 'fy', 420.0);
    // The two-hour building these screens are checked in. A project with no
    // fire period gets no fire verdict now, so the period is stated.
    AppState.instance.touch('cover', 'fireHours', 2);
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  Future<void> pumpColumn(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 9000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: ColumnScreen()));
    await tester.pumpAndSettle();
    // The fire block lives on the detail tab: open a column first.
    // A bare model has no loads, and the column design refuses on that now
    // rather than sizing on a number the app supplied. The screen itself runs
    // on the project's model; this is only how the test finds the first code.
    final design = modelColumnDesign(
      BuildingModel(loads: loadsFor(30)),
      columnsConfigFromAppState(),
    );
    await tester.tap(find.text(design.groups.first.code));
    await tester.pumpAndSettle();
  }

  String columnSentence() {
    final covers = coverInputsFromAppState();
    return covers.verdictLine(covers.column);
  }

  test('the project fire period reaches the engine: 3 h asks 45, not 40', () {
    // جدول 2-28 on p.2-41: 45 mm at three hours, 40 at two. Every column used to
    // be designed on the engine's two hours whatever the project stated, so a
    // three-hour project printed 40 and passed a column the code refuses.
    AppState.instance.touch('cover', 'fireHours', 3.0);
    final three = columnsConfigFromAppState();
    expect(three.fireHours, 3.0);
    expect(three.fireCoverRequired, 45);
    AppState.instance.touch('cover', 'fireHours', 1.5);
    expect(columnsConfigFromAppState().fireCoverRequired, 35);
    AppState.instance.touch('cover', 'fireHours', 2.0);
    expect(columnsConfigFromAppState().fireCoverRequired, 40);
  });

  testWidgets('the column sheet prints the cover the card holds, at 40 mm', (
    tester,
  ) async {
    AppState.instance.touch('cover', 'column', 40);
    final sentence = columnSentence();
    expect(
      sentence,
      contains('40'),
      reason: 'the card should be reading 40 mm',
    );

    await pumpColumn(tester);
    expect(
      find.textContaining(sentence),
      findsWidgets,
      reason: 'the column sheet does not print the cover the card shows',
    );
  });

  testWidgets('and it prints the short verdict when the store holds 25 mm', (
    tester,
  ) async {
    AppState.instance.touch('cover', 'column', 25);
    final sentence = columnSentence();
    expect(
      sentence,
      isNot(contains('meets the 40 mm')),
      reason: '25 mm cannot meet the 40 mm the table asks at 2 h',
    );

    await pumpColumn(tester);
    expect(
      find.textContaining(sentence),
      findsWidgets,
      reason: 'the column sheet does not print the short cover verdict',
    );
  });

  test('the beam sheet checks the stored beam cover, not a default', () {
    AppState.instance.touch('cover', 'beam', 25);
    final model = BuildingModel();
    final line = model.beamLines.first;
    final short = designBeamLineWithLoads(model, line)!.design.fireLine;
    expect(
      short,
      contains('below'),
      reason: '25 mm is below the 30 mm جدول ٢-٢٦ asks at 2 h, and the sheet must say so',
    );

    AppState.instance.touch('cover', 'beam', 30);
    final meets = designBeamLineWithLoads(model, line)!.design.fireLine;
    expect(
      meets,
      contains('meets'),
      reason: '30 mm meets the 30 mm the table asks, and the sheet must say so',
    );
  });

  test('the slab cover of 20 mm is below the 25 mm the table asks at 2 h', () {
    AppState.instance.touch('cover', 'slab', 20);
    final covers = coverInputsFromAppState();
    expect(
      covers.slab.belowFireMinimum,
      isTrue,
      reason: '20 mm is below the 25 mm جدول ٢-٢٥ asks at 2 h',
    );
  });
}
