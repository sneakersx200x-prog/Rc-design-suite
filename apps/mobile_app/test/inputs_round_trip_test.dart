import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/project_store.dart';

// The rule this holds: an input the engineer sets must be in the project file,
// or it must be absent after reopening - never a different number.
//
// He reported that a slab thickness edit reverts when he leaves the screen and
// comes back. The footings config was dying with the screen the same way, and
// the cause is one: an input that lives in a singleton and is never written into
// the project is lost on reopen, whichever screen set it.
void main() {
  tearDown(() {
    AppState.instance.project = null;
    FootingsProject.resetShared();
  });

  Project reopen() {
    final written = jsonEncode(AppState.instance.project!.toJson());
    AppState.instance.project = null;
    return Project.fromJson(jsonDecode(written) as Map<String, dynamic>);
  }

  test('a slab thickness he types is in the file after close and reopen', () {
    AppState.instance.startProjectIfNone('round trip');
    AppState.instance.touch('model', 'slabThicknessM', 0.16);
    AppState.instance.project = reopen();
    expect(
      AppState.instance.project!.modules['model']?['slabThicknessM'],
      0.16,
    );
  });

  test('a slab thickness he empties is absent after close and reopen', () {
    AppState.instance.startProjectIfNone('round trip');
    AppState.instance.touch('model', 'slabThicknessM', 0.16);
    AppState.instance.clearInput('model', 'slabThicknessM');
    AppState.instance.project = reopen();
    expect(
      AppState.instance.project!.modules['model']?.containsKey(
        'slabThicknessM',
      ),
      isFalse,
      reason: 'an emptied input is absent, not the app opening value',
    );
  });

  test('the survey he enters is in the file after close and reopen', () {
    AppState.instance.startProjectIfNone('round trip');
    AppState.instance.touch('levels', 'bmLevel', 12.5);
    AppState.instance.touch('levels', 'backsight', 1.42);
    AppState.instance.touch('levels', 'foundingDepth', 1.5);
    AppState.instance.project = reopen();
    final levels = AppState.instance.project!.modules['levels'];
    expect(levels?['bmLevel'], 12.5);
    expect(levels?['backsight'], 1.42);
    expect(levels?['foundingDepth'], 1.5);
  });

  test('the footings soil he enters is in the file after close and reopen', () {
    AppState.instance.startProjectIfNone('round trip');
    AppState.instance.adoptFootings();
    FootingsProject.shared
      ..setAllowableBearing(250)
      ..setFoundingDepth(1.5);
    AppState.instance.saveFootings();
    AppState.instance.project = reopen();
    AppState.instance.adoptFootings();
    expect(FootingsProject.shared.config.qAllow, 250);
  });
}
