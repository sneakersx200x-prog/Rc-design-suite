import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_redistribution.dart';
import 'package:astruct/continuous_beam.dart';

void main() {
  const three = [
    BeamSpan(lengthM: 5, wKnm: 40.9386),
    BeamSpan(lengthM: 5, wKnm: 40.9386),
    BeamSpan(lengthM: 5, wKnm: 40.9386),
  ];

  test('the wrapper hands on the engine\'s own moments', () {
    final solved = ContinuousBeam(three).solve();
    final wrapped = wrapForRedistribution(solved);

    // The elastic set is untouched: same length, same numbers, same order.
    expect(wrapped.elasticSupports.length, solved.supportMoments.length);
    expect(wrapped.elasticSupports, solved.supportMoments);
    expect(wrapped.elasticSpans.length, 3);
    expect(wrapped.applied, isTrue);

    // The interior supports drop, the end supports do not.
    final r = wrapped.redistributed!;
    expect(
      r.supportMoments.first,
      closeTo(solved.supportMoments.first.abs(), 1e-9),
    );
    expect(
      r.supportMoments.last,
      closeTo(solved.supportMoments.last.abs(), 1e-9),
    );
    expect(r.supportMoments[1], lessThan(solved.supportMoments[1].abs()));
  });

  test(
    'a section that allows less reaches the wrapper as the applied fraction',
    () {
      final wrapped = wrapForRedistribution(
        ContinuousBeam(three).solve(),
        permittedFraction: 0.05,
      );
      expect(wrapped.redistributed!.appliedFraction, 0.05);
      expect(wrapped.redistributed!.cappedBySection, isTrue);
    },
  );

  test('a single span has nothing to redistribute and keeps its moments', () {
    final wrapped = wrapForRedistribution(
      ContinuousBeam(const [BeamSpan(lengthM: 5, wKnm: 20)]).solve(),
    );
    expect(wrapped.applied, isTrue);
    expect(wrapped.redistributed!.supportMoments.first, 0);
    expect(wrapped.redistributed!.supportMoments.last, 0);
  });
}
