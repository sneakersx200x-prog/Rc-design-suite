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
    expect(FootingsProject.shared.columns.first.puKN, greaterThan(0));
    clearFullProject();
  });
}
