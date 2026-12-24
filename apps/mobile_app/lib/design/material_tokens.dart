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

/// One material card: a colour, the material's name, a large number and its
/// unit. A value nobody entered prints as a dash, never as zero.
class MaterialCard extends StatelessWidget {
  const MaterialCard({
    super.key,
    required this.name,
    required this.colour,
    required this.value,
    required this.unit,
    this.note,
    this.width = 148,
  });

  final String name;
  final Color colour;

  /// Null when the project has no number for it: the card says so.
  final double? value;
  final String unit;
  final String? note;

  /// The card's width. The screen passes one value for all six so the grid is
  /// even: four and two of the same width read as a layout that lost two cards.
  final double width;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    // A missing number is a thin dash in the caption's colour at a smaller
    // size: a large glyph in the number's place reads as a bar still loading,
    // and "not computed" must not look like "wait".
    final printed = value == null
        ? '–'
        : (value! >= 100
              ? value!.toStringAsFixed(0)
              : value!.toStringAsFixed(1));
    return Container(
      width: width,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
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
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: colour,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                name,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 9.5,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                  color: p.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            printed,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: value == null ? 20 : 30,
              height: 1,
              fontWeight: value == null ? FontWeight.w400 : FontWeight.w700,
              color: value == null ? p.mutedDeep : p.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            unit,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 9.5,
              color: p.muted,
            ),
          ),
          if (note != null) ...[
            const SizedBox(height: 6),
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
