// The aggregate picker: the grains drawn in isometric beside a cube of known
// size, so the choice is made by looking at a proportion rather than reading a
// number.
//
// What the picture claims, and only this: a grain of this size against a cube
// of this size, and a crushed grain against a rounded one. It does not claim a
// grading curve, and the size is still the engineer's to type - the code prints
// no grade list.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'aggregate_engine.dart';
import 'aggregate_iso_geometry.dart';
import 'app_state.dart';
import 'design/tokens.dart';

/// The drawing itself. [sizeMm] is the nominal maximum size, [angular] says
/// whether the grains are crushed (sharp, uneven) or rounded (gravel).
class AggregateIsoPainter extends CustomPainter {
  AggregateIsoPainter({
    required this.sizeMm,
    required this.angular,
    required this.ink,
    required this.soft,
    required this.fill,
    required this.accent,
  });

  final double sizeMm;
  final bool angular;
  final Color ink, soft, fill, accent;

  /// The reference cube's side, in mm. It is the same size as a 20 mm grain on
  /// purpose: one glance says whether the grain is bigger or smaller than the
  /// common size.
  static const double referenceMm = 20;

  @override
  void paint(Canvas canvas, Size size) {
    final cubePx = math.min(size.height * 0.46, size.width * 0.22);
    final scale = cubePx / referenceMm;

    // The ground line, so the cube and the grains stand on the same plane.
    final floor = Paint()
      ..color = soft.withValues(alpha: 0.45)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(size.width * 0.08, size.height * 0.82),
      Offset(size.width * 0.92, size.height * 0.82),
      floor,
    );

    _drawCube(canvas, size, scale);
    _drawGrains(canvas, size, scale);

    _label(
      canvas,
      size,
      'مكعب مرجعي ${referenceMm.toStringAsFixed(0)} مم',
      Offset(size.width * 0.16, size.height * 0.90),
    );
    _label(
      canvas,
      size,
      'حبيبة ${sizeMm.toStringAsFixed(0)} مم',
      Offset(size.width * 0.62, size.height * 0.90),
    );
  }

  void _drawCube(Canvas canvas, Size size, double scale) {
    // The cube's lowest corner lands on the floor line, not its back corner.
    final origin = IsoPoint(
      size.width * 0.66,
      size.height * 0.80 - referenceMm * scale,
    );
    final corners = [
      for (final c in cubeCorners(referenceMm))
        project(c, scale: scale, origin: origin),
    ];

    final facePaint = Paint()..color = fill;
    final edge = Paint()
      ..color = ink.withValues(alpha: 0.65)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    for (final f in cubeVisibleFaces) {
      final path = Path()..moveTo(corners[f.first].x, corners[f.first].y);
      for (final i in f.skip(1)) {
        path.lineTo(corners[i].x, corners[i].y);
      }
      path.close();
      canvas.drawPath(path, facePaint);
      canvas.drawPath(path, edge);
    }
    for (final e in cubeEdges) {
      canvas.drawLine(
        Offset(corners[e[0]].x, corners[e[0]].y),
        Offset(corners[e[1]].x, corners[e[1]].y),
        edge,
      );
    }
  }

  void _drawGrains(Canvas canvas, Size size, double scale) {
    final count = grainCountFor(sizeMm, referenceMm: referenceMm);
    if (count <= 0) return;
    // A heap laid out in near-equal rows: every grain is drawn, because the
    // count is the point - a smaller size means more grains in the same volume.
    final rows = math.max(1, math.sqrt(count * 0.8).ceil());
    final perRow = (count / rows).ceil();
    final cx = size.width * 0.34;
    final baseY = size.height * 0.80;
    var placed = 0;
    for (var row = 0; row < rows && placed < count; row++) {
      final inRow = math.min(count - placed, perRow);
      for (var i = 0; i < inRow; i++) {
        final dx = (i - (inRow - 1) / 2) * sizeMm * 1.15 * scale;
        final dy = -row * sizeMm * 0.78 * scale;
        final at = Offset(cx + dx, baseY + dy);
        _drawGrain(canvas, at, scale);
        placed++;
      }
    }
  }

  void _drawGrain(Canvas canvas, Offset at, double scale) {
    final g = grain(
      sizeMm: sizeMm,
      at: IsoVec(0, 0, 0),
      angular: angular,
      seed: _seed++,
    );
    final path = Path();
    for (var k = 0; k < g.outline.length; k++) {
      final p = project(
        IsoVec(g.outline[k].x, g.outline[k].y, 0),
        scale: scale,
        origin: IsoPoint(at.dx, at.dy),
      );
      if (k == 0) {
        path.moveTo(p.x, p.y);
      } else {
        path.lineTo(p.x, p.y);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = accent.withValues(alpha: 0.16));
    canvas.drawPath(
      path,
      Paint()
        ..color = ink.withValues(alpha: 0.75)
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke,
    );
    final facet = Path();
    for (var k = 0; k < g.facet.length; k++) {
      final p = project(
        g.facet[k],
        scale: scale,
        origin: IsoPoint(at.dx, at.dy),
      );
      if (k == 0) {
        facet.moveTo(p.x, p.y);
      } else {
        facet.lineTo(p.x, p.y);
      }
    }
    facet.close();
    canvas.drawPath(facet, Paint()..color = accent.withValues(alpha: 0.30));
  }

  int _seed = 1;

  void _label(Canvas canvas, Size size, String text, Offset at) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: soft,
          fontSize: 10,
          // The app's own face, as `app_theme` sets for every other label.
          // Without it the label has no family at all: in the app it lands on
          // the platform default, and in a golden it lands on the test face,
          // which draws one solid box per glyph - so `حبيبة 20 مم` was cut as
          // `حبيبة ▮ مم`, a size rendered as a box on a drawing that prints
          // sizes.
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout(maxWidth: size.width * 0.45);
    tp.paint(canvas, at);
  }

  @override
  bool shouldRepaint(covariant AggregateIsoPainter old) =>
      old.sizeMm != sizeMm || old.angular != angular;
}

/// The picker: the size the engineer types, the market type, and the picture of
/// what that choice looks like.
class AggregateIsoSheet extends StatefulWidget {
  const AggregateIsoSheet({super.key});

  @override
  State<AggregateIsoSheet> createState() => _AggregateIsoSheetState();
}

class _AggregateIsoSheetState extends State<AggregateIsoSheet> {
  late final TextEditingController _size = TextEditingController(
    text: AppState.instance
        .number('aggregate', 'nominalMaxMm', kDefaultNominalMaxMm)
        .toStringAsFixed(0),
  );
  late MarketAggregate _market = switch (AppState.instance.text(
    'aggregate',
    'market',
    'crushedStone',
  )) {
    'gravel' => MarketAggregate.gravel,
    'manufactured' => MarketAggregate.manufactured,
    _ => MarketAggregate.crushedStone,
  };
  double _sizeMm = kDefaultNominalMaxMm;

  @override
  void initState() {
    super.initState();
    _sizeMm = double.tryParse(_size.text) ?? kDefaultNominalMaxMm;
  }

  @override
  void dispose() {
    _size.dispose();
    super.dispose();
  }

  bool get _angular => _market != MarketAggregate.gravel;

  void _commit() {
    final a = AppState.instance;
    a.touch('aggregate', 'nominalMaxMm', _sizeMm);
    a.touch('aggregate', 'sizeConfirmed', 'true');
    a.touch('aggregate', 'market', _market.name);
    a.flush();
    Navigator.of(context).pop(_sizeMm);
  }

  @override
  Widget build(BuildContext context) {
    final p = SheetPalette.of(context);
    final type = MTypeSheet.of(context);
    return Container(
      padding: EdgeInsets.fromLTRB(
        MSpace.lg,
        MSpace.lg,
        MSpace.lg,
        MSpace.lg + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: p.ground,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(MRadius.lg),
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'الركام — الشكل والمقاس',
              style: type.item.copyWith(
                color: p.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: MSpace.sm),
            Text(
              'الحبيبة جنب مكعب ٢٠ مم بنفس المقياس. المقاس مش درجة من الكود — '
              'الكود مبيديش قايمة مقاسات، فالمقاس مكتوب بإيدك.',
              style: type.meta.copyWith(color: p.muted, height: 1.5),
            ),
            const SizedBox(height: MSpace.md),
            SizedBox(
              height: 220,
              child: CustomPaint(
                painter: AggregateIsoPainter(
                  sizeMm: _sizeMm,
                  angular: _angular,
                  ink: p.ink,
                  soft: p.muted,
                  // A wash, not the solid token: a cube filled with the sheet's
                  // white covered the two grains behind it, and a reference box
                  // that hides what it is measuring is not a reference.
                  fill: p.ink.withValues(alpha: 0.07),
                  accent: p.brand,
                ),
                child: const SizedBox.expand(),
              ),
            ),
            const SizedBox(height: MSpace.md),
            Row(
              children: [
                for (final m in MarketAggregate.values) ...[
                  GestureDetector(
                    key: ValueKey('iso-market-${m.name}'),
                    onTap: () => setState(() => _market = m),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: MSpace.md,
                        vertical: MSpace.sm,
                      ),
                      margin: const EdgeInsets.only(left: MSpace.sm),
                      decoration: BoxDecoration(
                        color: m == _market
                            ? p.brand
                            : p.fill.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(MSpace.xl),
                        border: Border.all(
                          color: m == _market ? p.brand : p.hairline,
                        ),
                      ),
                      child: Text(
                        m.labelAr,
                        style: type.item.copyWith(
                          color: m == _market ? Colors.white : p.ink,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: MSpace.sm),
            Text(_market.noteAr, style: type.meta.copyWith(color: p.muted)),
            const SizedBox(height: MSpace.md),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'أكبر مقاس اسمي (مم)',
                    style: type.item.copyWith(color: p.ink),
                  ),
                ),
                SizedBox(
                  width: 90,
                  child: TextField(
                    key: const ValueKey('iso-size'),
                    controller: _size,
                    textAlign: TextAlign.center,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: type.item.copyWith(color: p.ink),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(MRadius.sm),
                      ),
                    ),
                    onChanged: (v) => setState(
                      () => _sizeMm = double.tryParse(v.trim()) ?? _sizeMm,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: MSpace.md),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const ValueKey('iso-commit'),
                onPressed: _commit,
                child: const Text('استخدم الاختيار'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens the picker and returns the size it settled on, or null.
Future<double?> showAggregateIsoSheet(BuildContext context) =>
    showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AggregateIsoSheet(),
    );
