/// عربة أحمال متحركة: أكتر من حمل بيمشي مع بعض بمسافات ثابتة.
///
/// الطريقة: خط التأثير هو استجابة حمل وحدة واحد. عربة فيها محاور P₁..P_n
/// بمسافات s₁..s_n₋₁، وموضعها بيتحدد بمحورها الأول t. استجابة العربية عند
/// موضع t = Σ Pᵢ · IL(t + المسافة التراكمية). ده **تركيب خطي** — صح لأنه
/// مبني على خط تأثير محسوب من تحليل خطي، وطريقة التحقق مكتوبة مع الرقم.
library;

import 'influence_line.dart';

/// نتيجة مسح العربية على طول البحر.
({
  List<double> positions,
  List<double> values,
  double maxValue,
  double maxAtM,
  double minValue,
  double minAtM,
  double trainLengthM,
  String method,
})
trainSweep({
  required InfluenceLine il,
  required double spanM,
  required int axles,
  required double spacingM,
  required double axleKN,
  int steps = 240,
}) {
  final n = axles < 1 ? 1 : axles;
  final trainLength = (n - 1) * spacingM;
  final positions = <double>[];
  final values = <double>[];
  // The extremes start at the first value the sweep actually computes, not at
  // zero: a line that is negative everywhere has a negative maximum, and a
  // zero start reported it as 0.000 - a number the line never takes.
  var maxValue = double.negativeInfinity, maxAt = 0.0;
  var minValue = double.infinity, minAt = 0.0;
  final last = spanM - trainLength;
  final count = last <= 0 ? 0 : steps;
  for (var k = 0; k <= count; k++) {
    final t = last <= 0 ? 0.0 : last * k / count;
    var sum = 0.0;
    for (var i = 0; i < n; i++) {
      sum += axleKN * il.at(t + i * spacingM);
    }
    positions.add(t);
    values.add(sum);
    if (sum > maxValue) {
      maxValue = sum;
      maxAt = t;
    }
    if (sum < minValue) {
      minValue = sum;
      minAt = t;
    }
  }
  return (
    positions: positions,
    values: values,
    maxValue: maxValue,
    maxAtM: maxAt,
    minValue: minValue,
    minAtM: minAt,
    trainLengthM: trainLength,
    method: last <= 0
        ? 'طول العربية أكبر من البحر — مفيش مواضع للمسح'
        : 'تركيب خطي على خط التأثير ($n محور × ${axleKN.toStringAsFixed(1)} kN، مسافة '
              '${spacingM.toStringAsFixed(2)} م) — مسح ${count + 1} موضع',
  );
}

/// استجابة عربية في موضع واحد (للعرض على الرسمة).
double trainResponseAt({
  required InfluenceLine il,
  required int axles,
  required double spacingM,
  required double axleKN,
  required double firstAxleAtM,
}) {
  var sum = 0.0;
  for (var i = 0; i < (axles < 1 ? 1 : axles); i++) {
    sum += axleKN * il.at(firstAxleAtM + i * spacingM);
  }
  return sum;
}
