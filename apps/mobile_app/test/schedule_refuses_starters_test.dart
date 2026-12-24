import 'package:astruct/bar_schedules_screen.dart';
import 'package:astruct/combined_footing_engine.dart';
import 'package:astruct/combined_footing_project.dart';
import 'package:astruct/dxf/dxf_set_sources.dart';
import 'package:astruct/pile_cap_engine.dart';
import 'package:astruct/pile_cap_project.dart';
import 'package:flutter_test/flutter_test.dart';

import 'schedule_materials_fixture.dart';

// The schedule prints the project's cap and combined footing, or it says there
// is none. What it must never do is print the starter numbers an engineer never
// entered: a blank is obviously missing, and a plausible number is not.
//
// The proof is the same one the parent asked for on materials: a project
// without the element prints no steel row, the same project with it prints the
// rows.

List<String> _refusals(String kind) => [
  for (final e in scheduleElementsForTest())
    if (e.kind == kind)
      for (final r in e.rows)
        if (!r.counted) r.cannotCount ?? '',
];

List<bool> _counted(String kind) => [
  for (final e in scheduleElementsForTest())
    if (e.kind == kind)
      for (final r in e.rows) r.counted,
];

void main() {
  setUp(() {
    PileCapProject.resetShared();
    CombinedFootingProject.resetShared();
    // A project with grades: without them the page prints no steel at all, and
    // this test would pass for the wrong reason.
    projectWithMaterials();
  });

  test('an untouched starter cap and footing print no steel', () {
    expect(pileCapIsSet(), isFalse);
    expect(combinedFootingIsSet(), isFalse);

    expect(
      _refusals('Pile cap').join(' '),
      contains('no pile cap in the project'),
      reason: 'the refusal row, not a cap',
    );
    expect(
      _refusals('Combined footing').join(' '),
      contains('no combined footing in the project'),
    );
    expect(_counted('Pile cap').any((c) => c), isFalse);
    expect(_counted('Combined footing').any((c) => c), isFalse);
  });

  test('a cap the engineer set prints its rows, and the footing too', () {
    PileCapProject.shared.update(
      const PileCapInput(pileCount: 6, pileCapacityKn: 1800),
    );
    CombinedFootingProject.shared.update(
      const CombinedFootingInput(p1Kn: 1800, p2Kn: 1600),
    );
    expect(pileCapIsSet(), isTrue);
    expect(combinedFootingIsSet(), isTrue);

    expect(
      _refusals('Pile cap').join(' '),
      isNot(contains('no pile cap in the project')),
    );
    expect(
      _refusals('Combined footing').join(' '),
      isNot(contains('no combined footing in the project')),
    );
    expect(
      _counted('Pile cap').any((c) => c),
      isTrue,
      reason: 'a set cap has bars to print',
    );
    expect(_counted('Combined footing').any((c) => c), isTrue);
  });
}
