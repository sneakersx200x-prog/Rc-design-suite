// كمرة بسيطة بحمل مركّز متحرك: خط التأثير بالمعادلة المكتوبة = المحرك.
//
//   V_A = (L − x*)/L
//   V_B = x*/L
//   M(s) = x*(L − s)/L   (x* ≤ s)   ·   s(L − x*)/L   (x* ≥ s)
//
// التست بيحسب بالمعادلة هنا بنفسه ويقارن بخط التأثير اللي بيرسمه المحرك.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/influence/beam_model.dart';
import 'package:astruct/influence/beam_solver.dart';
import 'package:astruct/influence/influence_line.dart';

void main() {
  const L = 6.0;
  final model = BeamModel(
    spans: const [L],
    supports: const [SupportKind.pin, SupportKind.roller],
  );

  group('كمرة بسيطة — خط التأثير', () {
    test('V_A و V_B عند الحمل في النص', () {
      final il = influenceLines(model, sections: [3.0], steps: 60);
      expect(il.stable, isTrue);
      final x = 3.0;
      expect(il.reactions[0].at(x), closeTo((L - x) / L, 1e-9));
      expect(il.reactions[1].at(x), closeTo(x / L, 1e-9));
      expect(il.reactions[0].at(x), closeTo(0.5, 1e-9));
    });

    test('V_A عند الحمل على الركيزة نفسها = 1، وعلى التانية = 0', () {
      final il = influenceLines(model, sections: [3.0], steps: 60);
      expect(il.reactions[0].at(0), closeTo(1.0, 1e-9));
      expect(il.reactions[0].at(L), closeTo(0.0, 1e-9));
      expect(il.reactions[1].at(0), closeTo(0.0, 1e-9));
      expect(il.reactions[1].at(L), closeTo(1.0, 1e-9));
    });

    test('M عند المقطع: المعادلة تطابق المحرك على طول البحر', () {
      const s = 2.0;
      final il = influenceLines(model, sections: [s], steps: 120);
      for (final x in [0.0, 0.5, 1.0, 1.9, 2.0, 2.1, 3.0, 4.0, 5.0, 6.0]) {
        final closed = x <= s ? x * (L - s) / L : s * (L - x) / L;
        expect(
          il.moments.first.at(x),
          closeTo(closed, 1e-9),
          reason: 'x* = $x · s = $s',
        );
      }
    });

    test('أقصى عزم عند المنتصف = L/4 = 1.5 لحمل وحدة', () {
      final il = influenceLines(model, sections: [L / 2], steps: 120);
      expect(il.moments.first.maxValue, closeTo(L / 4, 1e-9));
      expect(il.moments.first.xAtMaxValue, closeTo(L / 2, 1e-9));
    });

    test('القص عند الركيزة A = R_A (كمرة بسيطة)', () {
      final il = influenceLines(model, sections: [3.0], steps: 60);
      for (final x in [0.0, 1.0, 3.0, 5.0, 6.0]) {
        expect(il.reactions[0].at(x), closeTo((L - x) / L, 1e-9));
      }
    });
  });
}
