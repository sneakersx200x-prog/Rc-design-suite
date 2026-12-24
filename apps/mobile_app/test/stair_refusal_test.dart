import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_space.dart';

StairSpaceResult spaceOf(StairSpaceInput i) => StairSpaceSolver.solve(i);

void main() {
  test('a stair the space refused is refused, not a crash', () {
    // The building's own storey height with the default opening: the parent's
    // case. Whatever the solver says about it, detailing it must answer.
    final space = spaceOf(
      const StairSpaceInput(floorHeightMm: 3100, openingLengthMm: 3600),
    );
    final d = StairDetailer.detail(
      spaceInput: const StairSpaceInput(
        floorHeightMm: 3100,
        openingLengthMm: 3600,
      ),
      base: const StairInput(fcu: 25, coverMm: 20),
      space: space,
    );
    // ignore: avoid_print
    print('fits=${space.fits} verdict=${space.verdict}');
    if (!space.fits) {
      expect(d.refused, isTrue);
      expect(d.marks, isEmpty);
      expect(d.flights, isEmpty);
      expect(d.refusal, contains('refused'));
      // The refusal names the number the opening has to reach.
      expect(space.verdict, contains('3.9'));
    } else {
      expect(d.refused, isFalse);
      expect(d.marks, isNotEmpty);
    }
  });

  test('every refused space answers instead of throwing', () {
    for (final height in [2400.0, 3100.0, 4000.0, 5200.0]) {
      for (final opening in [2400.0, 3000.0, 3600.0, 4800.0]) {
        final i = StairSpaceInput(
          floorHeightMm: height,
          openingLengthMm: opening,
        );
        final space = spaceOf(i);
        final d = StairDetailer.detail(
          spaceInput: i,
          base: const StairInput(fcu: 25, coverMm: 20),
          space: space,
        );
        expect(
          d.refused,
          !space.fits,
          reason: 'height $height opening $opening',
        );
        if (d.refused) expect(d.marks, isEmpty);
      }
    }
  });

  test('the engine prints its own Arabic, not the screen around it', () {
    // The sheet is built from the engine's words, so a translation wrapped
    // around the screen would leave the paper in English. The engine has to
    // speak Arabic itself.
    AppState.instance.project = Project(
      name: 'ar',
      modules: {
        'app': {'language': 'ar'},
      },
    );
    const i = StairSpaceInput(floorHeightMm: 3100, openingLengthMm: 3600);
    final space = spaceOf(i);
    final d = StairDetailer.detail(
      spaceInput: i,
      base: const StairInput(fcu: 25, coverMm: 20),
      space: space,
    );
    // ignore: avoid_print
    print('ar verdict=${space.verdict}');
    // ignore: avoid_print
    print('ar refusal=${d.refusal}');
    expect(space.verdict, contains('مش بيدخل'));
    expect(space.refusals.first.message, contains('الفتحة بتدي'));
    expect(d.refusal, contains('مش مفصّل'));
    AppState.instance.project = null;
  });
}
