/// تفصيلة الوصلة المونوليث: الكمرة قاعدة على العمود، وسيخ العمود بيكمل جوه
/// الكمرة مسافة تماسك Ld، ولو المتاح على استقامة أقل من Ld السيخ بيعمل خطاف.
///
/// **مقياس واحد لكل الرسمة.** المقياس بيتحسب من الأبعاد الحقيقية
/// (`min(المتاح أفقي/العرض الحقيقي، المتاح رأسي/الارتفاع الحقيقي)`) وكل خط،
/// وكل سيخ، وكل خط بعد بيرسم بيه. مفيش حاجة بتترسم بمقياس تاني.
///
/// الأرقام المكتوبة على الرسمة هي الأرقام المحسوبة، وكل خط بعد سهامه على
/// الطرفين والرقم على الخط نفسه. الملاحظات كلها في شريط تحت الرسمة، مش فوق
/// أي خط.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'influence_painters.dart';

class JointDetailPainter extends CustomPainter {
  JointDetailPainter({
    required this.beamDepthMm,
    required this.beamWidthMm,
    required this.columnDepthMm,
    required this.ldMm,
    required this.straightOk,
    this.stirrupMm = 0,
    this.ldhMm = 0,
    required this.colors,
    required this.background,
  });

  final double beamDepthMm;
  final double beamWidthMm;
  final double columnDepthMm;
  final double ldMm;
  final bool straightOk;

  /// تباعد كانات المنطقة الحرجة s5 (مم) — بيتكتب على الرسمة بمصدره.
  final double stirrupMm;

  /// l_dh لخطاف الكمرة النهائية (Eq 6-64، PDF p. 283).
  final double ldhMm;
  final InfluenceColors colors;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);

    final w = size.width;
    final h = size.height;

    // ---- المقياس الوحيد ----
    const topDimH = 30.0;
    const bottomDimH = 30.0;
    const legendH = 74.0;
    const leftM = 58.0;
    const rightM = 62.0;

    final stubReal = columnDepthMm * 0.45; // الجزء الظاهر من العمود تحت الكمرة
    final realW = math.max(columnDepthMm, beamWidthMm);
    final realH = beamDepthMm + stubReal;
    final availW = math.max(40.0, w - leftM - rightM);
    final availH = math.max(40.0, h - topDimH - bottomDimH - legendH);
    final s = math.min(availW / realW, availH / realH);

    final beamW = beamWidthMm * s;
    final beamH = beamDepthMm * s;
    final colW = columnDepthMm * s;
    final colH = stubReal * s;

    final cx = leftM + availW / 2;
    final yTop = topDimH;
    final yJoint = yTop + beamH;
    final yBottom = yJoint + colH;

    final beamRect = Rect.fromLTWH(cx - beamW / 2, yTop, beamW, beamH);
    final colRect = Rect.fromLTWH(cx - colW / 2, yJoint, colW, colH);

    // ---- الخرسانة: الكمرة أفتح، العمود أغمق ----
    final beamFill = Paint()..color = colors.dim.withValues(alpha: 0.20);
    final colFill = Paint()..color = colors.dim.withValues(alpha: 0.32);
    final outline = Paint()
      ..color = colors.line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawRect(beamRect, beamFill);
    canvas.drawRect(colRect, colFill);
    canvas.drawRect(beamRect, outline);
    canvas.drawRect(colRect, outline);

    // ---- خط الكسر: العمود مقطوع، ومقاسه الحقيقي مكتوب ----
    final breakPaint = Paint()
      ..color = colors.line
      ..strokeWidth = 1.2;
    for (final x in [colRect.left, colRect.right]) {
      canvas.drawLine(
        Offset(x - 5, yBottom - 4),
        Offset(x + 5, yBottom + 4),
        breakPaint,
      );
    }
    canvas.drawLine(
      Offset(colRect.left + 10, yBottom),
      Offset(colRect.right - 10, yBottom),
      Paint()
        ..color = colors.dim.withValues(alpha: 0.5)
        ..strokeWidth = 0.8,
    );

    // ---- محور العمود ----
    canvas.drawLine(
      Offset(cx, yTop - 8),
      Offset(cx, yBottom - 6),
      Paint()
        ..color = colors.dim.withValues(alpha: 0.55)
        ..strokeWidth = 0.8,
    );

    // ---- الكانات ----
    final stirrup = Paint()
      ..color = colors.load
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    // كانات العمود تحت الوصلة
    for (var y = yJoint + 7; y < yBottom - 8; y += 13) {
      canvas.drawRect(
        Rect.fromLTWH(colRect.left + 4, y, colRect.width - 8, 3.5),
        stirrup,
      );
    }
    // كانات مكثفة جوه الكمرة عند الوصلة
    final densifiedTo = yJoint - math.min(beamH * 0.20, 44.0);
    for (var y = yJoint - 6; y > densifiedTo; y -= 11) {
      canvas.drawRect(
        Rect.fromLTWH(beamRect.left + 3, y, beamRect.width - 6, 2.5),
        stirrup,
      );
    }

    // ---- السيخ المستمر ----
    final available = columnDepthMm / 2; // افتراض المحرك: نصف عمق العمود
    final ld = ldMm > 0 ? ldMm : available;
    final straight = math.min(ld, available);
    final hookLen = math.max(0.0, ld - straight);
    final barX = cx - beamW * 0.28;
    final yStraightEnd = yJoint - straight * s;
    const cos45 = 0.7071067811865476;

    final barPaint = Paint()
      ..color = colors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    final path = Path()..moveTo(barX, yBottom - 5);
    path.lineTo(barX, yStraightEnd);
    final hookTip = hookLen > 0
        ? Offset(barX + hookLen * s * cos45, yStraightEnd - hookLen * s * cos45)
        : Offset(barX, yStraightEnd);
    if (hookLen > 0) path.lineTo(hookTip.dx, hookTip.dy);
    canvas.drawPath(path, barPaint);

    // ---- خطوط البعد: سهام على الطرفين والرقم على الخط ----
    final dimPaint = Paint()
      ..color = colors.dim
      ..strokeWidth = 0.9;
    final dimAccent = Paint()
      ..color = colors.accent
      ..strokeWidth = 0.9;

    // عرض الكمرة (فوق)
    final widthDimY = yTop - 14;
    _dimH(canvas, beamRect.left, beamRect.right, widthDimY, dimPaint);
    drawLabel(
      canvas,
      '${beamWidthMm.round()}',
      Offset((beamRect.left + beamRect.right) / 2, widthDimY - 13),
      color: colors.dim,
      size: 9,
      align: TextAlign.center,
    );

    // عمق الكمرة (يمين)
    final depthDimX = beamRect.right + 26;
    _dimV(canvas, depthDimX, yTop, yJoint, dimPaint);
    drawLabel(
      canvas,
      '${beamDepthMm.round()}',
      Offset(depthDimX + 4, (yTop + yJoint) / 2 - 6),
      color: colors.dim,
      size: 9,
    );

    // عرض العمود (تحت)
    final colDimY = yBottom + 16;
    _dimH(canvas, colRect.left, colRect.right, colDimY, dimPaint);
    drawLabel(
      canvas,
      '${columnDepthMm.round()}',
      Offset(cx, colDimY + 3),
      color: colors.dim,
      size: 9,
      align: TextAlign.center,
    );

    // استقامة التماسك (شمال السيخ) — على المسار
    final ldDimX = barX - 22;
    _dimV(canvas, ldDimX, yStraightEnd, yJoint, dimAccent);
    drawLabel(
      canvas,
      '${straight.round()}',
      Offset(ldDimX - 4, (yStraightEnd + yJoint) / 2 - 6),
      color: colors.accent,
      size: 9,
      align: TextAlign.right,
    );

    if (hookLen > 0) {
      // الخطاف: خط بعد موازي للخطاف، وسهام على الطرفين
      final ox = hookLen * s * cos45;
      final px = 9 * cos45;
      final py = 9 * cos45;
      final a = Offset(barX + px, yStraightEnd + py);
      final b = Offset(hookTip.dx + px, hookTip.dy + py);
      canvas.drawLine(a, b, dimAccent);
      _arrow(canvas, a, -math.pi / 2 - math.pi / 4 + math.pi, dimAccent);
      _arrow(canvas, b, math.pi / 2 - math.pi / 4, dimAccent);
      drawLabel(
        canvas,
        '${hookLen.round()}',
        Offset(ox > 0 ? barX + ox / 2 + 8 : barX, hookTip.dy - 12),
        color: colors.accent,
        size: 9,
        align: TextAlign.center,
      );
    }

    // الفراغ فوق نهاية التثبيت لحد وش الكمرة العلوي — مكتوب عشان مايفضلش فراغ بلا تفسير
    final restMm = math.max(0.0, beamDepthMm - (straight + hookLen * cos45));
    if (restMm > 1) {
      final restX = depthDimX + 20;
      _dimV(canvas, restX, yTop, hookTip.dy, dimPaint);
      drawLabel(
        canvas,
        '${restMm.round()}',
        Offset(restX + 4, (yTop + hookTip.dy) / 2 - 6),
        color: colors.dim,
        size: 9,
      );
    }

    // ---- الملاحظات: شريط تحت الرسمة، مش فوق أي خط ----
    final legendTop = h - legendH - 4;
    final legend = <String>[
      'مقياس واحد للرسمة كلها · كمرة ${beamWidthMm.round()}×${beamDepthMm.round()} · '
          'عمود ${columnDepthMm.round()}×${columnDepthMm.round()} مقطوع (المقاس الحقيقي على خط البعد)',
      'Ld = ${ld.round()} (Table 4-9، PDF p. 133) = استقامة ${straight.round()} + خطاف ${hookLen.round()} '
          '(٤٥° — تفصيل الكود لم يُراجع)',
      'المتاح ${available.round()} = نصف عمق العمود (افتراض المحرك، مش بند كود) · '
          'كانات المنطقة الحرجة s5 = ${stirrupMm.round()} مم (PDF p. 282)',
      'سيخ واحد ممثَّل · فراغ ${restMm.round()} مم فوق التثبيت · '
          'الخطاف ${hookLen.round()} مم ${ldhMm <= 0 ? '' : (hookLen >= ldhMm ? '≥' : '<')} '
          'l_dh = ${ldhMm.round()} مم (Eq 6-64، ورأسي ≥ ١٩٢ مم)',
    ];
    for (var i = 0; i < legend.length; i++) {
      drawLabel(
        canvas,
        legend[i],
        Offset(6, legendTop + i * 13.0),
        color: i == 2 ? colors.accent : colors.dim,
        size: 8.5,
        bounds: Size(w, h),
      );
    }
  }

  void _dimH(Canvas canvas, double x1, double x2, double y, Paint p) {
    canvas.drawLine(Offset(x1, y), Offset(x2, y), p);
    canvas.drawLine(Offset(x1, y - 3), Offset(x1, y + 3), p);
    canvas.drawLine(Offset(x2, y - 3), Offset(x2, y + 3), p);
    _arrow(canvas, Offset(x1, y), 0, p);
    _arrow(canvas, Offset(x2, y), math.pi, p);
  }

  void _dimV(Canvas canvas, double x, double y1, double y2, Paint p) {
    canvas.drawLine(Offset(x, y1), Offset(x, y2), p);
    canvas.drawLine(Offset(x - 3, y1), Offset(x + 3, y1), p);
    canvas.drawLine(Offset(x - 3, y2), Offset(x + 3, y2), p);
    _arrow(canvas, Offset(x, y1), math.pi / 2, p);
    _arrow(canvas, Offset(x, y2), -math.pi / 2, p);
  }

  /// سهم رأسه عند [tip] ومتجه اتجاهه [dir] (راديان، 0 = يمين، pi/2 = تحت).
  void _arrow(Canvas canvas, Offset tip, double dir, Paint p) {
    const len = 4.5;
    const spread = 0.42;
    for (final sign in [-1.0, 1.0]) {
      final a = dir + sign * spread;
      canvas.drawLine(
        tip,
        Offset(tip.dx + len * math.cos(a), tip.dy + len * math.sin(a)),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(JointDetailPainter old) =>
      old.beamDepthMm != beamDepthMm ||
      old.beamWidthMm != beamWidthMm ||
      old.columnDepthMm != columnDepthMm ||
      old.ldMm != ldMm ||
      old.straightOk != straightOk ||
      old.stirrupMm != stirrupMm ||
      old.ldhMm != ldhMm;
}
