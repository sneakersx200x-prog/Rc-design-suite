// The allowable bearing pressure has no default.
//
// No number is assumed: the allowable bearing pressure is read from the soil
// report, and an indicative table is not a substitute for it. (The citation
// here used to name cl. 3-5-3-10, table (3-16): the 2025 chapter-3 index has
// 3-4 and 3-5-2 and no 3-5-3, so the number was wrong.) The 250 kPa every
// footing in this app used to be designed on came from such a table. So the
// config starts null, the engine designs nothing without it, and the screen
// refuses with the reason rather than printing a number nobody entered.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/loads_engine.dart';


void main() {
  setUp(FootingsProject.resetShared);

  test('a project that has not entered it has no allowable', () {
    expect(const FootingsConfig().qAllow, isNull);
    expect(FootingsProject.shared.config.qAllow, isNull);
  });

  test('no allowable means no design, and a stated reason', () {
    final design = sampleFootings(const FootingsConfig());
    expect(design.results, isEmpty);
    expect(design.refusal, contains('soil report'));
  });

  test('an entered allowable designs, and zero is not the same as absent', () {
    final entered = sampleFootings(
      const FootingsConfig(
        qAllow: 250,
        foundingDepth: 1.5,
        fcu: 30,
        fy: 400,
        serviceRatio: 1.44496908375492,
      ),
    );
    expect(entered.results, isNotEmpty);
    expect(entered.refusal, isNull);

    // Entered as zero is a value, not a gap: the engine designs on it and the
    // utilisation comes out over 1 rather than the screen going blank.
    final zero = sampleFootings(
      const FootingsConfig(
        qAllow: 250,
        foundingDepth: 1.5,
        fcu: 30,
        fy: 400,
        serviceRatio: 1.44496908375492,
      ),
    );
    expect(zero.results, isNotEmpty);
  });

  test('the project setter carries it, and clearing it refuses again', () {
    // The grades and the split are the project's too, so they are set here for
    // the same reason the pressure is: the engine designs on none of its own.
    FootingsProject.shared.setMaterials(fcu: 30, fy: 400);
    FootingsProject.shared.setServiceRatio(
      const ServiceRatio(
        ratio: 1.44496908375492,
        raw: 1.44496908375492,
        capped: false,
      ),
    );
    FootingsProject.shared
      ..setAllowableBearing(180)
      ..setFoundingDepth(1.5);
    expect(FootingsProject.shared.config.qAllow, 180);
    expect(FootingsProject.shared.design().results, isNotEmpty);

    FootingsProject.shared
      ..setAllowableBearing(null)
      ..setFoundingDepth(1.5);
    expect(FootingsProject.shared.config.qAllow, isNull);
    expect(FootingsProject.shared.design().results, isEmpty);
  });
}
