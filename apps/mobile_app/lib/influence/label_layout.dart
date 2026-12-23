/// تخطيط ليبلات الرسم: مستطيلات نص مش مواضع ثابتة.
///
/// الليبل اللي بيقع فوق سهم الحمل أو فوق ليبل تاني بيخلي الرسمة تقرا رقم غلط —
/// `M8 −8.33` وسهم الحمل فوق الـ`−8` بيبقى `M8 0.33`. عشان كده التخطيط هنا
/// بيشتغل على مستطيلات النص: بيقيس كل ليبل، ويجرب أوضاع بديلة بعيد عن العضو
/// وبعيد عن التصادم، وبيختار أول وضع فاضي.
library;

import 'dart:math' as math;
import 'dart:ui';

/// ليبل مطلوب رسمه: النص، النقطة اللي بيتكلم عنها على العضو، اتجاه العضو، ومقاسه.
class LabelRequest {
  const LabelRequest({
    required this.text,
    required this.anchor,
    required this.direction,
    required this.size,
  });

  final String text;

  /// نقطة على العضو (منتصفه عادةً).
  final Offset anchor;

  /// اتجاه العضو (مش لازم يكون وحدة — بيتطبع).
  final Offset direction;

  /// مقاس النص بعد القياس، بالبكسل.
  final Size size;
}

/// نتيجة تخطيط ليبل: مكانه النهائي والنص.
class PlacedLabel {
  const PlacedLabel(this.text, this.rect);
  final String text;
  final Rect rect;

  Offset get center => rect.center;
}

/// مسافة الأمان الافتراضية بين أي نصين (٢ مم على ورق A4 بمقياس ٤٦٨ بكسل للصفحة).
const double defaultMinGapPx = 6.0;

/// يرتّب الليبلات: كل ليبل بيتحط على الجنب الأنسب للعضو، وأي تصادم بيتزحزح.
///
/// [obstacles] مستطيلات ممنوعة (سهم الحمل، العقد، مفتاح الألوان).
/// [bounds] حدود اللوحة.
/// [clearance] المسافة الأساسية بين النص والعضو.
List<PlacedLabel> layoutLabels({
  required List<LabelRequest> labels,
  required List<Rect> obstacles,
  required Size bounds,
  double minGap = defaultMinGapPx,
  double clearance = 6.0,
}) {
  final placed = <PlacedLabel>[];
  final blocked = <Rect>[...obstacles];

  // الأطول الأول: النص الطويل مالوش أوضاع كتير، فياخد مكانه قبل القصير.
  final order = List<int>.generate(labels.length, (i) => i)
    ..sort((a, b) => labels[b].text.length.compareTo(labels[a].text.length));

  final result = List<PlacedLabel?>.filled(labels.length, null);

  for (final i in order) {
    final l = labels[i];
    final w = l.size.width, h = l.size.height;
    final d = l.direction.distance < 1e-9 ? const Offset(1, 0) : l.direction;
    final len = d.distance;
    final ux = d.dx / len, uy = d.dy / len;
    // العمودي على العضو: أفقي ⇒ لفوق، رأسي ⇒ للشمال، مايل ⇒ لفوق-جنب.
    final nx = uy, ny = -ux;

    // مرشحات: على طول العضو (٣ مواضع) × الجنبين × ٣ مسافات، وبعدها محاذاة صريحة
    final candidates = <Offset>[];
    for (final t in const [0.5, 0.35, 0.65]) {
      final base = Offset(
        l.anchor.dx + ux * (t - 0.5) * len,
        l.anchor.dy + uy * (t - 0.5) * len,
      );
      for (var k = 0; k < 3; k++) {
        // نصف امتداد النص في اتجاه الزحزحة: أفقي ⇒ نصف العرض، رأسي ⇒ نصف الارتفاع
        final halfExtent = nx.abs() * w / 2 + ny.abs() * h / 2;
        final gap = clearance + halfExtent + k * (h + minGap);
        candidates.add(
          Offset(base.dx + nx * gap - w / 2, base.dy + ny * gap - h / 2),
        );
        candidates.add(
          Offset(base.dx - nx * gap - w / 2, base.dy - ny * gap - h / 2),
        );
      }
    }
    candidates.addAll([
      Offset(l.anchor.dx - w / 2, l.anchor.dy - clearance - h), // فوق
      Offset(l.anchor.dx - w / 2, l.anchor.dy + clearance), // تحت
      Offset(l.anchor.dx + clearance, l.anchor.dy - h / 2), // يمين
      Offset(l.anchor.dx - clearance - w, l.anchor.dy - h / 2), // شمال
    ]);

    bool inside(Rect r) =>
        r.left >= 2 &&
        r.top >= 2 &&
        r.right <= bounds.width - 2 &&
        r.bottom <= bounds.height - 2;

    // ١) فاضي وجوه اللوحة  ٢) جوه اللوحة بأقل تصادم  ٣) مقصوص على اللوحة
    Rect? best;
    for (final pass in const [0, 1, 2]) {
      var bestClearance = -1e9;
      for (final c in candidates) {
        var r = Rect.fromLTWH(c.dx, c.dy, w, h);
        if (pass < 2 && !inside(r)) continue;
        if (pass == 2) {
          final dx = r.left < 2
              ? 2 - r.left
              : (r.right > bounds.width - 2 ? bounds.width - 2 - r.right : 0.0);
          final dy = r.top < 2
              ? 2 - r.top
              : (r.bottom > bounds.height - 2
                    ? bounds.height - 2 - r.bottom
                    : 0.0);
          if (dx != 0 || dy != 0) r = r.shift(Offset(dx, dy));
        }
        var worst = double.infinity;
        for (final b in blocked) {
          worst = math.min(worst, _rectGap(r, b));
        }
        if (pass == 0 && worst >= minGap) {
          best = r;
          break;
        }
        if (worst > bestClearance) {
          bestClearance = worst;
          best = r;
        }
      }
      if (pass == 0 && best != null) break;
      if (pass == 1 && best != null) break;
    }

    final chosen = best ?? Rect.fromLTWH(l.anchor.dx, l.anchor.dy, w, h);
    blocked.add(chosen);
    result[i] = PlacedLabel(l.text, chosen);
  }

  for (var i = 0; i < labels.length; i++) {
    placed.add(
      result[i] ??
          PlacedLabel(
            labels[i].text,
            Rect.fromLTWH(
              labels[i].anchor.dx,
              labels[i].anchor.dy,
              labels[i].size.width,
              labels[i].size.height,
            ),
          ),
    );
  }
  return placed;
}

/// المسافة بين مستطيلين (صفر لو متقاطعين) — مقياس التصادم.
double _rectGap(Rect a, Rect b) {
  final dx = math.max(0.0, math.max(a.left - b.right, b.left - a.right));
  final dy = math.max(0.0, math.max(a.top - b.bottom, b.top - a.bottom));
  if (dx == 0 && dy == 0) return 0;
  return math.sqrt(dx * dx + dy * dy);
}

/// نص ليبل العضو: علامة ناقص حقيقية (U+2212) مش شرطة `-`.
///
/// `M8 -8.33` بسهم الحمل فوق الشرطة بيتقري `M8 0.33` — رقم غلط، مش شكل وحش.
String memberLabelText(String label, double force, {int digits = 2}) {
  final number = force.toStringAsFixed(digits).replaceAll('-', '\u2212');
  return '$label $number';
}

/// المسافة بين مستطيلين — للاختبارات وللتقارير.
double rectGap(Rect a, Rect b) => _rectGap(a, b);
