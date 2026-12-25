import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/design/site_geometry.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/design/tokens.dart';

const _dark = SheetPalette.light;

class _SitePainter extends CustomPainter {
  _SitePainter(this.g, this.model);
  final SiteGeometry g;
  final BuildingModel model;

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 44.0;
    final w = g.widthM, d = g.depthM;
    final s = (size.width - 2 * pad) / w < (size.height - 2 * pad) / d
        ? (size.width - 2 * pad) / w
        : (size.height - 2 * pad) / d;
    Offset at(double x, double y) =>
        Offset(pad + (x - g.minX) * s, pad + (y - g.minY) * s);
    // his ground
    final site = Path();
    for (var i = 0; i < g.outline.length; i++) {
      final p = at(g.outline[i].x, g.outline[i].y);
      i == 0 ? site.moveTo(p.dx, p.dy) : site.lineTo(p.dx, p.dy);
    }
    site.close();
    canvas.drawPath(site, Paint()..color = const Color(0xFFF2F4F7));
    canvas.drawPath(
      site,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = _dark.muted,
    );
    // the buildable polygon
    final build = Path();
    for (var i = 0; i < g.buildable.length; i++) {
      final p = at(g.buildable[i].x, g.buildable[i].y);
      i == 0 ? build.moveTo(p.dx, p.dy) : build.lineTo(p.dx, p.dy);
    }
    build.close();
    canvas.drawPath(
      build,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = _dark.ink,
    );
    // the grid, only where the building is
    final grid = Paint()
      ..strokeWidth = 0.8
      ..color = _dark.muted.withValues(alpha: 0.55);
    for (final x in model.xLines) {
      for (var i = 0; i < g.buildable.length; i++) {
        final a = g.buildable[i];
        final b = g.buildable[(i + 1) % g.buildable.length];
        // a short sample along the line, drawn only inside the polygon
        for (var y = g.minY; y < g.maxY; y += 0.25) {
          if (g.contains(x, y) && g.contains(x, y + 0.25)) {
            canvas.drawLine(at(x, y), at(x, y + 0.25), grid);
          }
        }
        if (a.x == b.x) {}
      }
    }
    for (final y in model.yLines) {
      for (var x = g.minX; x < g.maxX; x += 0.25) {
        if (g.contains(x, y) && g.contains(x + 0.25, y)) {
          canvas.drawLine(at(x, y), at(x + 0.25, y), grid);
        }
      }
    }
    // the columns that are inside, with their footing level. A column on the
    // boundary is drawn hollow: `contains` counts the edge as inside, so a
    // column there has half of itself in the setback, and the picture has to
    // say so instead of pretending it is an ordinary one.
    final placed = <Rect>[];
    for (final c in model.columns) {
      if (!g.contains(c.xM, c.yM)) continue;
      final p = at(c.xM, c.yM);
      final onEdge =
          g.buildable.any((_) => false) || _onBoundary(g, c.xM, c.yM);
      final dot = Paint()
        ..color = _dark.ink
        ..style = onEdge ? PaintingStyle.stroke : PaintingStyle.fill
        ..strokeWidth = onEdge ? 1.6 : 1.0;
      canvas.drawCircle(p, onEdge ? 3.4 : 2.6, dot);

      final z = g.zAt(c.xM, c.yM)!;
      final one = TextPainter(
        text: TextSpan(
          text: '${c.id} ${z.toStringAsFixed(2)}',
          style: const TextStyle(
            color: Color(0xFF0B1220),
            fontSize: 7.0,
            fontFamily: 'Manrope',
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      const gap = 5.0;
      final spots = <Offset>[
        Offset(p.dx + gap, p.dy - one.height / 2),
        Offset(p.dx - gap - one.width, p.dy - one.height / 2),
        Offset(p.dx - one.width / 2, p.dy - gap - one.height),
        Offset(p.dx - one.width / 2, p.dy + gap),
      ];
      void plate(Rect r) {
        canvas.drawRect(
          r.inflate(1.2),
          Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.88),
        );
      }

      var put = false;
      for (final at0 in spots) {
        final r = at0 & one.size;
        if (r.left < 2 ||
            r.top < 2 ||
            r.right > size.width - 2 ||
            r.bottom > size.height - 2) {
          continue;
        }
        if (placed.any((q) => q.overlaps(r.inflate(1.5)))) continue;
        plate(r);
        one.paint(canvas, at0);
        placed.add(r);
        put = true;
        break;
      }
      if (!put) {
        // Two lines, above the point: the name over the level.
        final two = TextPainter(
          text: TextSpan(
            text: '${c.id}\n${z.toStringAsFixed(2)}',
            style: const TextStyle(
              color: Color(0xFF0B1220),
              fontSize: 6.6,
              height: 1.05,
              fontFamily: 'Manrope',
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final at0 = Offset(p.dx - two.width / 2, p.dy - gap - two.height);
        plate(at0 & two.size);
        two.paint(canvas, at0);
        placed.add(at0 & two.size);
      }
    }
  }

  /// Whether a point sits on the buildable polygon's own boundary.
  bool _onBoundary(SiteGeometry g, double x, double y) {
    for (var i = 0; i < g.buildable.length; i++) {
      final a = g.buildable[i];
      final b = g.buildable[(i + 1) % g.buildable.length];
      final dx = b.x - a.x, dy = b.y - a.y;
      final len2 = dx * dx + dy * dy;
      if (len2 < 1e-12) continue;
      var t = ((x - a.x) * dx + (y - a.y) * dy) / len2;
      t = t < 0 ? 0 : (t > 1 ? 1 : t);
      final px = a.x + t * dx, py = a.y + t * dy;
      final d = ((x - px) * (x - px) + (y - py) * (y - py));
      if (d < 1e-9) return true;
    }
    return false;
  }

  @override
  bool shouldRepaint(covariant _SitePainter old) => false;
}

void main() {
  setUpAll(() async {
    for (final e in {
      'Manrope': 'assets/fonts/Manrope-w400.ttf',
      'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    }.entries) {
      final f = File(e.value);
      if (!f.existsSync()) continue;
      final l = FontLoader(e.key);
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      await l.load();
    }
  });

  // The picture the site work had to produce: his six-vertex outline, the
  // buildable polygon inside the setbacks, the grid clipped to it, and every
  // column that survives carrying its own footing level from zAt.
  testWidgets(
    'the six-vertex site, with the grid clipped to what he can build on',
    (t) async {
      final site = SiteModel(
        outline: const [
          SitePoint(0, 0, 0.00),
          SitePoint(18, 0, 0.35),
          SitePoint(18, 12, 0.35),
          SitePoint(11, 12, 0.20),
          SitePoint(11, 20, 0.20),
          SitePoint(0, 20, 0.00),
        ],
        setbacks: const [SiteSetback(0, 3.0), SiteSetback(2, 1.5)],
      );
      final model = BuildingModel(
        xSpans: const [4, 4, 4, 3, 3],
        ySpans: const [4, 4, 4, 4, 4],
        site: site,
      );
      final g = model.siteGeometry!;
      // ignore: avoid_print
      print(
        'SITE area ${g.areaM2.toStringAsFixed(2)} buildable '
        '${g.buildableAreaM2.toStringAsFixed(2)} edges ${g.edges.length}',
      );
      var inside = 0, outside = 0;
      for (final c in model.columns) {
        if (g.contains(c.xM, c.yM)) {
          inside++;
        } else {
          outside++;
        }
      }
      // ignore: avoid_print
      print('COLS inside $inside outside $outside');
      t.view.physicalSize = const Size(900, 1000);
      t.view.devicePixelRatio = 2.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildAstructTheme(Brightness.light),
          home: Scaffold(
            backgroundColor: const Color(0xFFFFFFFF),
            body: RepaintBoundary(
              child: CustomPaint(
                painter: _SitePainter(g, model),
                size: const Size(450, 500),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await expectLater(
        find.byType(RepaintBoundary).last,
        matchesGoldenFile('goldens/site_6_vertices.png'),
      );
    },
  );
}
