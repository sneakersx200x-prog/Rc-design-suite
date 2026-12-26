import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/footings_project.dart';

import 'full_project_fixture.dart';

void main() {
  test('the footings seed themselves the moment the loads exist', () {
    clearFullProject();
    FootingsProject.resetShared();
    AppState.instance.project = null;
    AppState.instance.startProjectIfNone('seed order');
    expect(
      FootingsProject.shared.seededFromModel,
      isFalse,
      reason: 'a project opens with no loads, so there is nothing to seed',
    );
    for (final e in <String, double>{
      'finishes': 1.995,
      'plaster': 0.4,
      'partitions': 1,
      'extra': 0,
      'roofFinishes': 2,
      'live': 2,
      'roofLive': 2,
    }.entries) {
      AppState.instance.setLoad(e.key, e.value);
    }
    expect(FootingsProject.shared.seededFromModel, isTrue);
    expect(
      FootingsProject.shared.columns.length,
      AppState.instance.model.columns.length,
    );
    final before = FootingsProject.shared.columns.first.puKN;
    expect(before, greaterThan(0));

    // An edit the engineer made by hand on one row.
    FootingsProject.shared.columns.first.mxKNm = 77;
    FootingsProject.shared.columns.first.momentsEntered = true;

    // A load that changes afterwards: the pad's axial load follows it, and the
    // moment he typed is still there.
    AppState.instance.setLoad('live', 3);
    final after = FootingsProject.shared.columns.first;
    expect(after.puKN, greaterThan(before));
    expect(after.mxKNm, 77);
    expect(after.momentsEntered, isTrue);
    clearFullProject();
  });
}
