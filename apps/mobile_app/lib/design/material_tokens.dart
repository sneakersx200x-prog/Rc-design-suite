import 'package:flutter/material.dart';
import '../design/tokens.dart';

import 'tokens.dart';

/// One colour per material, and nothing else in colour.
///
/// The chrome is neutral - ground, ink, muted, hairline - and the only place a
/// hue is allowed is where it carries data: which material a quantity belongs
/// to. Six materials, six colours, taken from the spectrum of the direction he
/// sent rather than the ten it carried: a palette of ten hues is a palette
/// nobody can read, and two of them were pink and lime on a concrete sheet.
///
/// The values are fixed, not derived from the theme: a quantity of steel is the
/// same colour in the dark theme and on paper, so a printed sheet and the
/// screen agree.
class MaterialTokens {
  const MaterialTokens._();

  /// Concrete: the largest quantity on the sheet and the coolest colour, so the
  /// eye lands on the structure first.
  static const concrete = Color(0xFF7CB0FF);

  /// Steel: the one material that gets a warm, high-chroma colour, because a
  /// bar count is the number a reader checks.
  static const steel = Color(0xFFE0A458);

  /// Formwork: the timber tone, muted so it does not compete with steel.
  static const formwork = Color(0xFF9C8B72);

  /// Excavation: earth, dark and low chroma.
  static const excavation = Color(0xFF8A6E52);

  /// Aggregate: the only neutral of the six, because it is bulk.
  static const aggregate = Color(0xFF8C93A8);

  /// Cement: pale, the colour of the bag.
  static const cement = Color(0xFFB9B7A6);

  /// The six in the order the screen prints them.
  static const all = <(String, Color)>[
    ('Concrete', concrete),
    ('Steel', steel),
    ('Formwork', formwork),
    ('Excavation', excavation),
    ('Aggregate', aggregate),
    ('Cement', cement),
  ];
}

/// One material card, copied from the direction's own KPI tile: a coloured
/// icon in a tinted box, the figure with its unit, one line under it and a
/// composition bar at the foot. The measurements are the design's, not mine -
/// 16/14 padding, radius 16, a 26 box, the figure at 27.
///
/// A value nobody computed prints a thin dash and no bar: "not computed" must
/// not look like zero and must not look like a bar still loading.
class MaterialCard extends StatelessWidget {
  const MaterialCard({
    super.key,
    required this.name,
    required this.colour,
    required this.icon,
    required this.value,
    required this.unit,
    this.secondary,
    this.note,
    this.parts = const <double>[],
  });

  final String name;
  final Color colour;
  final IconData icon;

  /// Null when the project has no number for it.
  final double? value;
  final String unit;

  /// A second real number about this material, in its own unit.
  final String? secondary;
  final String? note;

  /// How this quantity splits, as the design's composition bar draws it. Empty
  /// when nothing is known about the split: an empty bar says so.
  final List<double> parts;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final printed = value == null
        ? '\u2013'
        : (value! >= 100
              ? value!.toStringAsFixed(0)
              : value!.toStringAsFixed(1));
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: colour.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: colour.withValues(alpha: 0.32)),
                ),
                child: Icon(icon, size: 15, color: colour),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: p.muted,
                  ),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text.rich(
                  TextSpan(
                    children: <InlineSpan>[
                      TextSpan(
                        text: printed,
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                          fontSize: 27,
                          height: lineHeight(1.1),
                          letterSpacing: track(-0.6),
                          fontWeight: value == null
                              ? FontWeight.w400
                              : FontWeight.w700,
                          color: value == null ? p.mutedDeep : p.ink,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      TextSpan(
                        text: ' $unit',
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: p.muted,
                        ),
                      ),
                    ],
                  ),
                  maxLines: 1,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                secondary ?? note ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 11.5,
                  color: p.mutedDeep,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          // A bar of one segment is a line, and a line says nothing: it reads
          // as a divider, not as a split. The bar appears only when there is a
          // split to show.
          SizedBox(
            height: 6,
            width: double.infinity,
            child: parts.length < 2
                ? null
                : CustomPaint(
                    painter: _PartsBar(
                      parts: parts,
                      colour: colour,
                      track: p.hairline,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// The composition bar: one segment per part, in the material's own colour at
/// falling opacity, on the card's hairline track. No parts, no bar.
class _PartsBar extends CustomPainter {
  _PartsBar({required this.parts, required this.colour, required this.track});

  final List<double> parts;
  final Color colour;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(3),
    );
    canvas.drawRRect(r, Paint()..color = track);
    final total = parts.fold<double>(0, (a, b) => a + b);
    if (total <= 0) return;
    canvas.save();
    canvas.clipRRect(r);
    var x = 0.0;
    for (var i = 0; i < parts.length; i++) {
      final w = size.width * parts[i] / total;
      final shade = parts.length == 1 ? 1.0 : 1.0 - (i / (parts.length * 1.6));
      canvas.drawRect(
        Rect.fromLTWH(x, 0, w, size.height),
        Paint()..color = colour.withValues(alpha: shade),
      );
      x += w;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PartsBar old) =>
      old.parts != parts || old.colour != colour || old.track != track;
}
