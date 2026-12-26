// The round trip he described: type a thickness, leave the screen, come back.
// It is driven on the real screen against the real store, so it covers the
// store path and the field's own sync; the platform keyboard is the
// framework's business, not this app's.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/slab_screen.dart';

import 'app_frame.dart';

Finder _field(String text) => find.byWidgetPredicate(
  (w) =>
      w is TextField &&
      w.controller != null &&
      w.controller!.text.replaceAll('.0', '') == text,
);

Future<void> _pump(WidgetTester t, Widget home) async {
  await t.pumpWidget(MaterialApp(home: home));
  await t.pumpAndSettle();
}

void main() {
  // The screen designs only with its inputs: a test that asserts a figure
  // on a project with no loads is asserting the refusal.
  setUp(enterDesignInputs);

  testWidgets('a thickness typed in Arabic-Indic digits is still there on '
      'return', (t) async {
    AppState.instance.project = Project(name: 'T');
    AppState.instance.setSlabThicknessMm(140);
    await _pump(t, const SlabScreen());
    final c = t.widget<TextField>(_field('140').first).controller!;
    await t.enterText(_field('140').first, '١٦٠');
    await t.pumpAndSettle();
    // The field writes the model's one thickness, which is the number the
    // loads compute the slab's self weight from.
    expect(AppState.instance.slabThicknessMmEntered, closeTo(160, 1e-9));
    expect(c.text, '160');
    await _pump(t, const SizedBox());
    await _pump(t, const SlabScreen());
    expect(t.widget<TextField>(_field('160').first).controller!.text, '160');
    expect(AppState.instance.slabThicknessMmEntered, closeTo(160, 1e-9));
  });

  // Opening a module with nothing open starts a project, so the number he
  // types has somewhere to go. Before this, touch() returned at once and the
  // edit was dropped: the screen looked alive and saved nothing.
  testWidgets('with no project open, opening the module starts one and the '
      'edit is kept', (t) async {
    AppState.instance.project = null;
    AppState.instance.startedOnOpen = false;
    final p = AppState.instance.startProjectIfNone('مشروع بدون اسم');
    expect(AppState.instance.startedOnOpen, isTrue);
    expect(p.modules['model']!['xSpans'], <double>[5, 5, 5]);
    expect(p.modules['model']!['ySpans'], <double>[6, 6]);
    expect(p.modules['model']!['floors'], 5);
    expect(p.modules['model']!['storeyHeightM'], 3.1);
    // A new project no longer carries a design load: 00947690 took it off the
    // new-project form, because a design load is now the loads' own factored
    // result and a project that stored a number beside them would hold two
    // answers to one question. What it carries is the loads. Do not put the
    // field back.
    expect(p.modules['model']!.containsKey('designLoadKnm2'), isFalse);
    // And nothing stands in its place: until he enters the loads there is no
    // design load, and the elements say so instead of sizing on one.

    await _pump(t, const SlabScreen());
    await t.enterText(_field('140').first, '١٦٠');
    await t.pumpAndSettle();
    expect(AppState.instance.slabThicknessMmEntered, closeTo(160, 1e-9));
    await _pump(t, const SizedBox());
    await _pump(t, const SlabScreen());
    expect(t.widget<TextField>(_field('160').first).controller!.text, '160');
  });

  // A second open must not start a second project.
  testWidgets('an open project is not replaced', (t) async {
    final first = AppState.instance.project!;
    expect(identical(AppState.instance.startProjectIfNone('x'), first), isTrue);
  });
}
