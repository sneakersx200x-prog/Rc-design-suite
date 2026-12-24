import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/bar_schedule.dart';

void main() {
  test('the chosen bars always carry the required area', () {
    for (final a in [200.0, 586.0, 900.0, 1500.0, 2400.0]) {
      final b = chooseBars(
        widthMm: 250,
        coverMm: 25,
        nominalMaxAggMm: 20,
        requiredMm2: a,
        lengthM: 5,
        position: 'bottom',
        mark: 'X-B1',
      );
      expect(b.areaMm2, greaterThanOrEqualTo(a - 1e-6), reason: 'area $a');
      expect(b.count, greaterThanOrEqualTo(2));
    }
  });

  test('the smallest diameter that does the job is chosen', () {
    final b = chooseBars(
      widthMm: 250,
      coverMm: 25,
      nominalMaxAggMm: 20,
      requiredMm2: 586,
      lengthM: 5,
      position: 'bottom',
      mark: 'X-B1',
    );
    // 3 T16 = 603 mm2 is the lightest layout that reaches 586.
    expect(b.diameterMm, 16);
    expect(b.count, 3);
  });

  test('weight comes from the diameter, d^2/162.2', () {
    final b = chooseBars(
      widthMm: 250,
      coverMm: 25,
      nominalMaxAggMm: 20,
      requiredMm2: 586,
      lengthM: 5,
      position: 'bottom',
      mark: 'X-B1',
    );
    expect(b.weightKg, closeTo(3 * 5 * 16 * 16 / 162.2, 1e-9));
  });

  test('an impossible area is reported, not invented', () {
    final b = chooseBars(
      widthMm: 250,
      coverMm: 25,
      nominalMaxAggMm: 20,
      requiredMm2: 9000,
      lengthM: 5,
      position: 'bottom',
      mark: 'X-B1',
    );
    expect(b.count, 0);
    expect(b.diameterMm, 0);
  });
}
