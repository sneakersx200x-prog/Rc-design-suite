// The allowable bearing pressure has no default.
//
// cl. 3-5-3-10, table (3-16), p.12 is the table of indicative bearing
// pressures: a preliminary design table, refused by the number register, and
// the origin of the 250 kPa every footing in this app used to be designed on.
// So the config starts null, the engine designs nothing without it, and the
// screen refuses with the reason rather than printing a number nobody entered.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/footings_project.dart';

void main() {
  setUp(FootingsProject.resetShared);

  test('a project that has not entered it has no allowable', () {
    expect(const FootingsConfig().qAllow, isNull);
    expect(FootingsProject.shared.config.qAllow, isNull);
  });

  test('no allowable means no design, and a stated reason', () {
    final design = sampleFootings(const FootingsConfig());
    expect(design.results, isEmpty);
    expect(design.refusal, contains('3-16'));
  });

  test('an entered allowable designs, and zero is not the same as absent', () {
    final entered = sampleFootings(const FootingsConfig(qAllow: 250));
    expect(entered.results, isNotEmpty);
    expect(entered.refusal, isNull);

    // Entered as zero is a value, not a gap: the engine designs on it and the
    // utilisation comes out over 1 rather than the screen going blank.
    final zero = sampleFootings(const FootingsConfig(qAllow: 0));
    expect(zero.results, isNotEmpty);
  });

  test('the project setter carries it, and clearing it refuses again', () {
    FootingsProject.shared.setAllowableBearing(180);
    expect(FootingsProject.shared.config.qAllow, 180);
    expect(FootingsProject.shared.design().results, isNotEmpty);

    FootingsProject.shared.setAllowableBearing(null);
    expect(FootingsProject.shared.config.qAllow, isNull);
    expect(FootingsProject.shared.design().results, isEmpty);
  });
}
