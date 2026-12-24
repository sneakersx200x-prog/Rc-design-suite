import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/project_store.dart';

// The footings are the project's data. Before this they lived in one instance
// in memory, so closing the app and opening it again put the starter columns
// back under his building and the 3D drew pads he had not designed.

void main() {
  tearDown(() {
    AppState.instance.project = null;
    FootingsProject.resetShared();
  });

  test('save, close, open: the footings are the project\'s own', () {
    AppState.instance.project = Project(name: 'مشروع');
    AppState.instance.adoptFootings();
    // The soil's allowable bearing is his input, and the design refuses without
    // it. It is set before the save so the round trip this test is about has
    // something to carry: the inputs are saved with the columns now, and a
    // project that kept only the rows reopened on a design that refused.
    FootingsProject.shared.setAllowableBearing(250);
    FootingsProject.shared.setMaterials(fcu: 30, fy: 400);
    FootingsProject.shared.update(0, puKN: 2222, columnBMm: 500, mxKNm: 77);
    AppState.instance.saveFootings();

    // The file, as the store writes it and reads it back.
    final written = jsonEncode(AppState.instance.project!.toJson());
    AppState.instance.project = null;
    FootingsProject.resetShared();

    AppState.instance.project = Project.fromJson(
      jsonDecode(written) as Map<String, dynamic>,
    );
    AppState.instance.adoptFootings();

    // A footing is a design, and a design needs the allowable bearing pressure
    // from the soil report: without it there is no pad for the drawing.
    FootingsProject.shared.setAllowableBearing(250);
    FootingsProject.shared.setMaterials(fcu: 30, fy: 400);
    final first = FootingsProject.shared.columns.first;
    expect(first.puKN, 2222);
    expect(first.columnBMm, 500);
    expect(first.mxKNm, 77);
    expect(AppState.instance.projectHasFootings, isTrue);
    // And the drawing takes them: the model carries the pads of this design.
    expect(AppState.instance.model.footings, isNotNull);
  });

  test('a project with no footings of its own draws none', () {
    AppState.instance.project = Project(name: 'مشروع');
    AppState.instance.adoptFootings();
    expect(AppState.instance.projectHasFootings, isFalse);
    // The screen still has rows to open on; the drawing has nothing to show.
    expect(FootingsProject.shared.columns, isNotEmpty);
    expect(AppState.instance.model.footings, isNull);
  });

  test('a broken list is not a design: the project opens on the starters', () {
    final p = Project(name: 'مشروع');
    p.setValue('footings', 'list', '{"not":"a list"}');
    AppState.instance.project = p;
    AppState.instance.adoptFootings();
    expect(
      FootingsProject.shared.columns.length,
      FootingsProject().columns.length,
    );
    // A string that is not a readable list is not the project's footings, so
    // nothing is drawn from it either.
    expect(AppState.instance.projectHasFootings, isFalse);
  });
}
