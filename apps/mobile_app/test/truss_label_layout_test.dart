// ليبلات رسم الجمالون: مسافة محسوبة بين النصوص، ومفيش نص فوق سهم الحمل.
//
// الشرط من المستخدم: مسافة بين أي نصين ≥ ٢ مم، ومفيش نص فوق سهم الحمل،
// والسالب بعلامة ناقص حقيقية (U+2212) مش شرطة.
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/influence/label_layout.dart';

/// نفس هندسة الجمالون الحر الافتراضي: ٦ عقد، ٩ أعضاء، بحر ٨ m وارتفاع ٣ m.
/// (0,0) (4,0) (8,0) / (0,3) (4,3) (8,3)
const joints = <(double, double)>[
  (0, 0),
  (4, 0),
  (8, 0),
  (0, 3),
  (4, 3),
  (8, 3),
];

/// الأعضاء زي ما الشاشة بترسمها: M1..M9.
const members = <(String, int, int)>[
  ('M1', 0, 1),
  ('M2', 1, 2),
  ('M3', 3, 4),
  ('M4', 4, 5),
  ('M5', 0, 3),
  ('M6', 1, 4),
  ('M7', 2, 5),
  ('M8', 0, 4),
  ('M9', 1, 5),
];

/// نفس أرقام الشاشة الافتراضية (kN).
const forces = <double>[6.67, 6.67, 0, 0, 0, 10.00, 0, -8.33, -8.33];

const panel = Size(468, 250); // عرض اللوحة على الشاشة
const paperWidthMm = 186.0; // عرض الورقة المطبوع داخل الهوامش

void main() {
  // نفس تحويل الإحداثيات اللي في TrussPainter
  const pad = 46.0;
  final scale = (panel.width - 2 * pad) / 8.0; // البحر ٨ m
  Offset px((double, double) j) =>
      Offset(pad + j.$1 * scale, panel.height - pad - j.$2 * scale);

  const textHeight = 12.0;
  double textWidth(String s) => s.length * 5.6;

  final loadJoint = 1; // الحمل على العقدة الوسطى زي الشاشة
  final loadP = px(joints[loadJoint]);
  final loadRect = Rect.fromLTRB(
    loadP.dx - 8,
    loadP.dy - 42,
    loadP.dx + 8,
    loadP.dy - 2,
  );

  final labels = <LabelRequest>[
    for (var i = 0; i < members.length; i++)
      LabelRequest(
        text: memberLabelText(members[i].$1, forces[i]),
        anchor: () {
          final a = px(joints[members[i].$2]), b = px(joints[members[i].$3]);
          return Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
        }(),
        direction: () {
          final a = px(joints[members[i].$2]), b = px(joints[members[i].$3]);
          return b - a;
        }(),
        size: Size(
          textWidth(memberLabelText(members[i].$1, forces[i])),
          textHeight,
        ),
      ),
  ];

  final obstacles = <Rect>[
    loadRect,
    for (final j in joints) Rect.fromCircle(center: px(j), radius: 5),
  ];

  final placed = layoutLabels(
    labels: labels,
    obstacles: obstacles,
    bounds: panel,
    minGap: defaultMinGapPx,
  );

  group('تخطيط الليبلات', () {
    test('كل الليبلات اتحطت، واحد لكل عضو', () {
      expect(placed.length, members.length);
      for (var i = 0; i < members.length; i++) {
        expect(placed[i].text, memberLabelText(members[i].$1, forces[i]));
      }
    });

    test('مسافة بين أي نصين ≥ ٢ مم على الورق', () {
      final mmPerPx = paperWidthMm / panel.width;
      final needPx = 2.0 / mmPerPx;
      for (var i = 0; i < placed.length; i++) {
        for (var j = i + 1; j < placed.length; j++) {
          final gap = rectGap(placed[i].rect, placed[j].rect);
          expect(
            gap,
            greaterThanOrEqualTo(needPx - 1e-6),
            reason:
                '${placed[i].text} و${placed[j].text} المسافة بينهم '
                '${(gap * mmPerPx).toStringAsFixed(2)} مم',
          );
        }
      }
    });

    test('مفيش نص فوق سهم الحمل', () {
      for (final p in placed) {
        expect(
          p.rect.overlaps(loadRect),
          isFalse,
          reason: '${p.text} واقع على سهم الحمل',
        );
        expect(
          rectGap(p.rect, loadRect),
          greaterThan(0),
          reason: '${p.text} لازق في سهم الحمل',
        );
      }
    });

    test('كل النصوص جوه اللوحة', () {
      for (final p in placed) {
        expect(p.rect.left, greaterThanOrEqualTo(0));
        expect(p.rect.top, greaterThanOrEqualTo(0));
        expect(p.rect.right, lessThanOrEqualTo(panel.width));
        expect(p.rect.bottom, lessThanOrEqualTo(panel.height));
      }
    });

    test('الليبل بعيد عن العضو بمسافة محسوبة', () {
      for (var i = 0; i < placed.length; i++) {
        final anchor = labels[i].anchor;
        final r = placed[i].rect;
        final dx = math.max(
          0.0,
          math.max(r.left - anchor.dx, anchor.dx - r.right),
        );
        final dy = math.max(
          0.0,
          math.max(r.top - anchor.dy, anchor.dy - r.bottom),
        );
        // النص مش مغطي نقطة منتصف العضو
        expect(
          math.max(dx, dy),
          greaterThan(0),
          reason: '${placed[i].text} rect=${placed[i].rect} anchor=$anchor',
        );
      }
    });
  });

  group('علامة الناقص', () {
    test('سالب بعلامة U+2212 مش شرطة', () {
      final t = memberLabelText('M8', -8.333);
      expect(t, 'M8 −8.33');
      expect(t.contains('-'), isFalse);
      expect(t.contains('\u2212'), isTrue);
    });

    test('موجب بلا علامة', () {
      expect(memberLabelText('M6', 10.0), 'M6 10.00');
      expect(memberLabelText('M3', 0.0), 'M3 0.00');
    });
  });
}
