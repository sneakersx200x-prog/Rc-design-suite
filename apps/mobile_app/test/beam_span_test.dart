// The beam's effective span, against cl. 6-3-1-2, p. 6-34.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_span.dart';

void main() {
  test('simply supported takes the least of three measures', () {
    // 5.00 m between centres, 4.73 m clear, 600 mm deep: 1.05 x clear is
    // 4.9665 m, clear plus depth is 5.33 m, so the 1.05 rule governs.
    expect(
      beamEffectiveSpanMm(
        support: BeamSupport.simple,
        centreToCentreMm: 5000,
        clearMm: 4730,
        depthMm: 600,
      ),
      closeTo(4966.5, 1e-9),
    );
    // A deep member makes clear plus depth the smaller of the three.
    expect(
      beamEffectiveSpanMm(
        support: BeamSupport.simple,
        centreToCentreMm: 5000,
        clearMm: 4730,
        depthMm: 900,
      ),
      closeTo(4966.5, 1e-9),
    );
    // A shallow member with small supports is bounded by the centres.
    expect(
      beamEffectiveSpanMm(
        support: BeamSupport.simple,
        centreToCentreMm: 5000,
        clearMm: 4900,
        depthMm: 300,
      ),
      closeTo(5000, 1e-9),
    );
  });

  test('continuous cast with its supports takes the least of two', () {
    expect(
      beamEffectiveSpanMm(
        support: BeamSupport.continuousCast,
        centreToCentreMm: 5000,
        clearMm: 4730,
        depthMm: 600,
      ),
      closeTo(4966.5, 1e-9),
    );
  });

  test('continuous on masonry takes the least of two, depth included', () {
    expect(
      beamEffectiveSpanMm(
        support: BeamSupport.continuousMasonry,
        centreToCentreMm: 5000,
        clearMm: 4730,
        depthMm: 300,
      ),
      closeTo(5000, 1e-9),
    );
    expect(
      beamEffectiveSpanMm(
        support: BeamSupport.continuousMasonry,
        centreToCentreMm: 5000,
        clearMm: 4500,
        depthMm: 300,
      ),
      closeTo(4800, 1e-9),
    );
  });

  test('a cantilever takes the least of the two', () {
    // 2.00 m from the support centre, 270 mm column, 400 mm deep: the clear
    // span is 1.73 m and clear plus depth is 2.13 m, so the centre governs.
    expect(
      beamEffectiveSpanMm(
        support: BeamSupport.cantilever,
        centreToCentreMm: 2000,
        clearMm: 1730,
        depthMm: 400,
      ),
      closeTo(2000, 1e-9),
    );
    // A shallow cantilever over a wide support is bounded by clear plus depth.
    expect(
      beamEffectiveSpanMm(
        support: BeamSupport.cantilever,
        centreToCentreMm: 2000,
        clearMm: 1500,
        depthMm: 300,
      ),
      closeTo(1800, 1e-9),
    );
  });

  test('the effect on the moment is the square of the span', () {
    const e = BeamSpanEffect(
      centreToCentreMm: 5000,
      effectiveMm: 4966.5,
      wKnm: 20,
    );
    expect(
      e.momentReduction,
      closeTo(1 - (4966.5 / 5000) * (4966.5 / 5000), 1e-12),
    );
    expect(e.line, contains('1.34% less'));
  });
}
