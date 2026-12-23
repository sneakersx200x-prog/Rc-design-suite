// عربة أحمال: تركيب خطي على خط التأثير، مقابل حلول مغلقة.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/influence/influence_line.dart';
import 'package:astruct/influence/load_train.dart';

void main() {
  InfluenceLine midMomentIL() {
    final positions = <double>[];
    final values = <double>[];
    for (var i = 0; i <= 90; i++) {
      final x = 10.0 * i / 90;
      positions.add(x);
      values.add(x <= 5 ? x * (10 - 5) / 10 : (10 - x) * 5 / 10);
    }
    return InfluenceLine('M @ 5', positions, values);
  }

  test('محور واحد: أقصى عزم = P·L/4 (حل مغلق)', () {
    final s = trainSweep(
      il: midMomentIL(),
      spanM: 10,
      axles: 1,
      spacingM: 2,
      axleKN: 10,
    );
    expect(s.maxValue, closeTo(10 * 10 / 4, 0.02));
    expect(s.maxAtM, closeTo(5, 0.15));
    expect(s.minValue, closeTo(0, 1e-9));
  });

  test('محورين متساويين بمسافة s: أقصى عزم = P(L − s)/2 (حل مغلق)', () {
    final s = trainSweep(
      il: midMomentIL(),
      spanM: 10,
      axles: 2,
      spacingM: 2,
      axleKN: 10,
    );
    expect(s.maxValue, closeTo(10 * (10 - 2) / 2, 0.3));
    expect(s.trainLengthM, 2);

    final wider = trainSweep(
      il: midMomentIL(),
      spanM: 10,
      axles: 2,
      spacingM: 4,
      axleKN: 10,
    );
    expect(wider.maxValue, closeTo(10 * (10 - 4) / 2, 0.5));
  });

  test('عربة أطول من البحر: مفيش مواضع، والدالة بترجع سبب', () {
    final s = trainSweep(
      il: midMomentIL(),
      spanM: 10,
      axles: 4,
      spacingM: 4,
      axleKN: 10,
    );
    expect(s.trainLengthM, 12);
    expect(s.method, contains('أكبر من البحر'));
    expect(s.values.length, 1);
  });

  test('الاستجابة في موضع واحد = مجموع (P × IL)', () {
    final one = trainResponseAt(
      il: midMomentIL(),
      axles: 2,
      spacingM: 2,
      axleKN: 10,
      firstAxleAtM: 4,
    );
    expect(one, closeTo(40, 1e-9));
  });
}
