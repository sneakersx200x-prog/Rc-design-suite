import 'package:flutter/material.dart';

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

/// One material card: an icon in the material's colour, the number and its unit
/// on one line, a thin bar for the material's share of the six, and a caption.
///
/// A value nobody entered prints a thin dash and an empty bar - "not computed"
/// must not look like "zero" and must not look like a bar still loading.
class MaterialCard extends StatelessWidget {
  const MaterialCard({
    super.key,
    required this.name,
    required this.colour,
    required this.icon,
    required this.value,
    required this.unit,
    this.share,
    this.note,
    this.width = 200,
  });

  final String name;
  final Color colour;
  final IconData icon;

  /// Null when the project has no number for it.
  final double? value;
  final String unit;

  /// This material's part of the six, 0..1. Null when the value is unknown.
  final double? share;
  final String? note;

  /// One width for all six: four and two of the same width read as a layout
  /// that lost two cards.
  final double width;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final printed = value == null
        ? '–'
        : (value! >= 100
              ? value!.toStringAsFixed(0)
              : value!.toStringAsFixed(1));
    return Container(
      width: width,
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
      decoration: BoxDecoration(
        color: p.card,
        border: Border.all(color: p.hairline),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: colour),
              const SizedBox(width: 7),
              Text(
                name,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 10,
                  letterSpacing: 1.1,
                  fontWeight: FontWeight.w700,
                  color: p.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                printed,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: value == null ? 22 : 30,
                  height: 1,
                  fontWeight: value == null ? FontWeight.w400 : FontWeight.w700,
                  color: value == null ? p.mutedDeep : p.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 4),
              Text(
                unit,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 11,
                  color: p.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          // The share of the six, as a bar. No number is invented: an unknown
          // value leaves the bar empty rather than drawing a zero-length one.
          SizedBox(
            height: 3,
            child: Row(
              children: [
                Expanded(
                  flex: ((share ?? 0) * 1000).round(),
                  child: Container(
                    decoration: BoxDecoration(
                      color: colour,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Expanded(
                  flex: 1000 - ((share ?? 0) * 1000).round(),
                  child: const SizedBox.shrink(),
                ),
              ],
            ),
          ),
          if (note != null) ...[
            const SizedBox(height: 9),
            Text(
              note!,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 8.5,
                color: p.mutedDeep,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
