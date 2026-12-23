/// The frame as a section drawing: every member drawn with its own b×h, the
/// joints cast (a beam runs into a column, not through it), and the dimensions
/// written on it. The line model the engine solved is the same data.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'frame_model.dart';
import 'influence_painters.dart';

class FrameBox {
  FrameBox(this.origin, this.scale, this.width, this.height);
  final Offset origin;
  final double scale;
  final double width, height;

  Offset at(double x, double y) =>
      Offset(origin.dx + x * scale, origin.dy - y * scale);
  (double, double) model(double dx, double dy) =>
      ((dx - origin.dx) / scale, (origin.dy - dy) / scale);
}

/// Fit the model inside the canvas with a margin, keeping the aspect ratio.
FrameBox fitFrame(
  List<FrameNode> nodes,
  Size size, {
  double margin = 34,
  double marginTop = 66,
  double marginBottom = 44,
}) {
  if (nodes.isEmpty)
    return FrameBox(
      Offset(margin, size.height - margin),
      20,
      size.width,
      size.height,
    );
  var minX = double.infinity, maxX = -double.infinity;
  var minY = double.infinity, maxY = -double.infinity;
  for (final n in nodes) {
    minX = math.min(minX, n.x);
    maxX = math.max(maxX, n.x);
    minY = math.min(minY, n.y);
    maxY = math.max(maxY, n.y);
  }
  final w = math.max(maxX - minX, 1.0);
  final h = math.max(maxY - minY, 1.0);
  final sx = (size.width - 2 * margin) / w;
  final sy = (size.height - marginTop - marginBottom) / h;
  final scale = math.min(sx, sy);
  final originX =
      margin + (size.width - 2 * margin - w * scale) / 2 - minX * scale;
  // the top margin is the room the load labels need above the frame
  final originY =
      size.height -
      marginBottom -
      (size.height - marginTop - marginBottom - h * scale) / 2 +
      minY * scale;
  return FrameBox(Offset(originX, originY), scale, size.width, size.height);
}

class FramePainter extends CustomPainter {
  FramePainter({
    required this.model,
    required this.sections,
    required this.selectedNode,
    required this.selectedMember,
    required this.colors,
    required this.background,
    required this.slab,
    required this.showLineModel,
  });

  final FrameModel model;

  /// b and h of every member, in metres.
  final List<(double, double)> sections;

  final int? selectedNode;
  final int? selectedMember;
  final InfluenceColors colors;
  final Color background;
  final double slab;

  /// Draws the thin line model beside the section drawing (same geometry).
  final bool showLineModel;

  @override
  void paint(Canvas canvas, Size size) {
    final box = fitFrame(model.nodes, size);

    // the slab line over the top beams
    final topY = model.nodes.isEmpty
        ? 0.0
        : model.nodes.map((n) => n.y).reduce(math.max);
    if (slab > 0 && model.nodes.isNotEmpty) {
      final xs = model.nodes
          .where((n) => (n.y - topY).abs() < 1e-9)
          .map((n) => n.x);
      if (xs.length > 1) {
        final a = box.at(xs.reduce(math.min), topY);
        final b = box.at(xs.reduce(math.max), topY);
        final slabH = math.max(4.0, slab * box.scale);
        canvas.drawRect(
          Rect.fromLTRB(a.dx, a.dy - slabH, b.dx, b.dy),
          Paint()..color = colors.dim.withValues(alpha: 0.25),
        );
        drawLabel(
          canvas,
          'بلاطة ${fmt(slab)} m',
          Offset(6, size.height - 10),
          color: colors.dim,
          size: 9.5,
          bounds: size,
        );
      }
    }

    // members, each with its own thickness
    for (var i = 0; i < model.members.length; i++) {
      final m = model.members[i];
      final a = model.nodes[m.i], b = model.nodes[m.j];
      final vertical = (b.y - a.y).abs() > (b.x - a.x).abs();
      final (bw, bh) = i < sections.length ? sections[i] : (0.3, 0.6);
      final thickness = (vertical ? bw : bh) * box.scale;
      final pa = box.at(a.x, a.y), pb = box.at(b.x, b.y);
      final dir = (pb - pa);
      final len = dir.distance;
      if (len < 1e-6) continue;
      final normal =
          Offset(-dir.dy / len, dir.dx / len) * (math.max(thickness, 3) / 2);
      final path = Path()
        ..moveTo(pa.dx + normal.dx, pa.dy + normal.dy)
        ..lineTo(pb.dx + normal.dx, pb.dy + normal.dy)
        ..lineTo(pb.dx - normal.dx, pb.dy - normal.dy)
        ..lineTo(pa.dx - normal.dx, pa.dy - normal.dy)
        ..close();
      final selected = i == selectedMember;
      canvas.drawPath(
        path,
        Paint()
          ..color = selected
              ? colors.accent.withValues(alpha: 0.55)
              : colors.line.withValues(alpha: 0.30),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = selected ? colors.accent : colors.line
          ..strokeWidth = selected ? 2.0 : 1.0
          ..style = PaintingStyle.stroke,
      );

      // b×h on the member: written along a column, above a beam, so a section
      // can never be mistaken for the panel it sits in
      final mid = Offset((pa.dx + pb.dx) / 2, (pa.dy + pb.dy) / 2);
      final label = '${fmt(bw)}×${fmt(bh)}';
      if (vertical) {
        canvas.save();
        canvas.translate(mid.dx - math.max(thickness, 3) / 2 - 4, mid.dy);
        canvas.rotate(-math.pi / 2);
        drawLabel(
          canvas,
          label,
          Offset(0, 0),
          color: selected ? colors.accent : colors.dim,
          size: 9,
          align: TextAlign.center,
        );
        canvas.restore();
      } else {
        drawLabel(
          canvas,
          label,
          Offset(mid.dx, mid.dy - math.max(thickness, 3) / 2 - 4),
          color: selected ? colors.accent : colors.dim,
          size: 9,
          align: TextAlign.center,
          bounds: size,
        );
      }
    }

    // cast joints: a filled square the size of the widest member meeting there
    for (var i = 0; i < model.nodes.length; i++) {
      final p = box.at(model.nodes[i].x, model.nodes[i].y);
      var widest = 0.25;
      for (var k = 0; k < model.members.length; k++) {
        final m = model.members[k];
        if (m.i != i && m.j != i) continue;
        final (bw, bh) = k < sections.length ? sections[k] : (0.3, 0.6);
        widest = math.max(widest, math.max(bw, bh));
      }
      final s = math.max(6.0, widest * box.scale);
      canvas.drawRect(
        Rect.fromCenter(center: p, width: s, height: s),
        Paint()..color = i == selectedNode ? colors.accent : colors.line,
      );

      // supports under the joint
      final kind = model.supports[i];
      if (kind != null) _support(canvas, p, kind);
    }

    // nodal loads
    model.nodalLoads.forEach((node, load) {
      if (load.$2.abs() < 1e-9 && load.$1.abs() < 1e-9) return;
      final p = box.at(model.nodes[node].x, model.nodes[node].y);
      final top = p.dy - 44;
      canvas.drawLine(
        Offset(p.dx, top),
        Offset(p.dx, p.dy - 6),
        Paint()
          ..color = colors.load
          ..strokeWidth = 2.2,
      );
      final head = Path()
        ..moveTo(p.dx, p.dy - 4)
        ..lineTo(p.dx - 5, p.dy - 14)
        ..lineTo(p.dx + 5, p.dy - 14)
        ..close();
      canvas.drawPath(head, Paint()..color = colors.load);
      drawLabel(
        canvas,
        '${fmt(load.$2)} kN',
        Offset(p.dx, top - 13),
        color: colors.load,
        size: 9.5,
        align: TextAlign.center,
        bounds: size,
      );
    });

    // dimensions: the width and the height of the frame
    if (model.nodes.isNotEmpty) {
      final xs = model.nodes.map((n) => n.x);
      final ys = model.nodes.map((n) => n.y);
      final minX = xs.reduce(math.min), maxX = xs.reduce(math.max);
      final minY = ys.reduce(math.min), maxY = ys.reduce(math.max);
      final a = box.at(minX, minY), b = box.at(maxX, minY);
      final dimY = b.dy + 30;
      canvas.drawLine(
        Offset(a.dx, dimY),
        Offset(b.dx, dimY),
        Paint()
          ..color = colors.dim
          ..strokeWidth = 1,
      );
      drawLabel(
        canvas,
        '${fmt(maxX - minX)} m',
        Offset((a.dx + b.dx) / 2, dimY + 4),
        color: colors.dim,
        size: 9.5,
        align: TextAlign.center,
        bounds: size,
      );
      final c = box.at(minX, maxY);
      canvas.drawLine(
        Offset(c.dx - 30, c.dy),
        Offset(c.dx - 30, a.dy),
        Paint()
          ..color = colors.dim
          ..strokeWidth = 1,
      );
      drawLabel(
        canvas,
        '${fmt(maxY - minY)} m',
        Offset(c.dx - 34, (c.dy + a.dy) / 2),
        color: colors.dim,
        size: 9.5,
        align: TextAlign.right,
        bounds: size,
      );
    }
  }

  void _support(Canvas canvas, Offset p, FrameSupport kind) {
    final paint = Paint()..color = colors.line;
    if (kind == FrameSupport.fixed) {
      canvas.drawRect(Rect.fromLTWH(p.dx - 4, p.dy + 2, 8, 16), paint);
      final h = Paint()
        ..color = colors.dim
        ..strokeWidth = 1;
      for (var i = -6; i < 18; i += 6) {
        canvas.drawLine(
          Offset(p.dx - 10, p.dy + 2 + i.toDouble()),
          Offset(p.dx - 4, p.dy + 8 + i.toDouble()),
          h,
        );
      }
      return;
    }
    final path = Path()
      ..moveTo(p.dx, p.dy + 2)
      ..lineTo(p.dx - 9, p.dy + 18)
      ..lineTo(p.dx + 9, p.dy + 18)
      ..close();
    canvas.drawPath(path, paint);
    if (kind == FrameSupport.roller) {
      canvas.drawCircle(Offset(p.dx - 4, p.dy + 21), 2.6, paint);
      canvas.drawCircle(Offset(p.dx + 4, p.dy + 21), 2.6, paint);
    }
  }

  @override
  bool shouldRepaint(covariant FramePainter old) => true;
}
