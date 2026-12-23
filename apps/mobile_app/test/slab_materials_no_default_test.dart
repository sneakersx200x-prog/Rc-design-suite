// No design on a number nobody entered, and the numbers that are used are on
// the screen.
//
// The slab screen designed every project on f_cu 30, f_y 400, a 20 mm cover and
// a 10 mm bar, written inside the engine calls. Nothing on the screen or in the
// sheet said so, so a project that had entered f_cu 40 was designed on 30 and
// read as if it had not.
//
// Two rules, and the difference matters:
//   a project that has not set a value gets no design, and is told which value
//   is missing; the demo building, which is the app's own, states the values it
//   uses and that they are the app's.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/slab_screen.dart';

Future<List<String>> _texts(WidgetTester t) async {
  t.view.physicalSize = const Size(1080, 3000);
  t.view.devicePixelRatio = 3.0;
  addTearDown(t.view.reset);
  await t.pumpWidget(const MaterialApp(home: SlabScreen()));
  await t.pumpAndSettle();
  return t
      .widgetList<Text>(find.byType(Text))
      .map((x) => x.data ?? '')
      .toList();
}

void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('slabs-materials-test');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    AppState.instance.project = null;
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  testWidgets('the demo building states the values it designs on', (t) async {
    final texts = await _texts(t);
    // The values are on the screen...
    expect(texts.any((s) => s.contains('f_cu') && s.contains('30')), isTrue);
    expect(texts.any((s) => s.contains('f_y') && s.contains('400')), isTrue);
    // ...and the screen says they are the app's, not a project's.
    expect(
      texts.any((s) => s.contains("the app's demo values: no project is open")),
      isTrue,
    );
  });

  testWidgets('a project that has set its materials is designed on them', (
    t,
  ) async {
    AppState.instance.project = Project(name: 'P');
    AppState.instance.touch('slab', 'fcu', 40.0);
    AppState.instance.touch('slab', 'fy', 500.0);
    AppState.instance.touch('slab', 'cover', 25.0);
    AppState.instance.touch('slab', 'barDia', 12.0);

    final texts = await _texts(t);
    expect(texts.any((s) => s.contains('f_cu') && s.contains('40')), isTrue);
    expect(texts.any((s) => s.contains('f_y') && s.contains('500')), isTrue);
    expect(texts.any((s) => s.contains("the project's slab inputs")), isTrue);
    // And nothing says a value is missing.
    expect(texts.any((s) => s.contains('not entered')), isFalse);
  });

  testWidgets('a project missing f_cu gets no design, and is told why', (
    t,
  ) async {
    AppState.instance.project = Project(name: 'P');
    AppState.instance.touch('slab', 'fy', 400.0);
    AppState.instance.touch('slab', 'cover', 20.0);
    AppState.instance.touch('slab', 'barDia', 10.0);

    final texts = await _texts(t);
    // The strip names the value and the state it leaves the screen in.
    expect(
      texts.any((s) => s.contains('not entered') && s.contains('fcu')),
      isTrue,
    );
    // No panel is designed: no moment, no steel.
    expect(texts.any((s) => s.contains('not designed')), isTrue);
    expect(texts.any((s) => s.startsWith('M+')), isFalse);
    expect(texts.any((s) => s.startsWith('As ')), isFalse);
    // And the badge says the input is the reason, not the design.
    expect(texts.any((s) => s.contains('INVALID INPUT')), isTrue);
  });
}
