// One renderer for every law in the app.
//
// The rule from the user: a law is written as a numerator over a denominator,
// with a real fraction bar, and the symbols are the code's own letters with
// their subscripts. A slash is a defect, not a fallback. The same widget draws
// the equation on a phone card, in a guide step and on the A4 report page, so a
// fraction cannot look like one thing on a screen and another in the PDF.
//
// Three rules it keeps:
//  - the bar is a drawn rule, and a fraction inside a numerator nests as a
//    fraction instead of being flattened into a longer line;
//  - a subscript is set as smaller type lowered, and a superscript as smaller
//    type raised, not as an underscore or a caret;
//  - the type size is never shrunk to make a wide equation fit. A card that
//    cannot hold the equation scrolls, because a 360 dp phone must show a
//    three-level fraction at the same size as everywhere else.
import 'package:material_ui/material_ui.dart';

import '../eq/eq_node.dart';

/// Draws one equation. [size] is the body size of the equation, in logical
/// pixels; the fraction bar and the sub/superscripts are derived from it so the
/// whole equation scales as one thing.
class EqView extends StatelessWidget {
  const EqView(
    this.node, {
    super.key,
    this.size = 15,
    this.color,
    this.textDirection,
  });

  final EqNode node;
  final double size;
  final Color? color;

  /// A law reads left to right even inside an Arabic card: the numerator of an
  /// Arabic sentence is still a Latin formula. Defaults to left to right.
  final TextDirection? textDirection;

  @override
  Widget build(BuildContext context) {
    final ink = color ?? const Color(0xFF11161C);
    final style = TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['NotoSansArabic'],
      fontSize: size,
      height: 1.25,
      color: ink,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Directionality(
      textDirection: textDirection ?? TextDirection.ltr,
      child: RichText(
        text: TextSpan(style: style, children: _spans(node, size, style)),
      ),
    );
  }

  List<InlineSpan> _spans(EqNode n, double size, TextStyle style) {
    switch (n) {
      case EqText(:final v):
        return [TextSpan(text: v)];
      case EqSym(:final v, :final sub, :final sup):
        return [
          TextSpan(text: v),
          if (sub != null) _script(sub, size, style, down: true),
          if (sup != null) _script(sup, size, style, down: false),
        ];
      case EqFrac(:final num, :final den):
        return [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: _Fraction(
              numerator: _inline(num, size, style),
              denominator: _inline(den, size, style),
              size: size,
              color: style.color ?? const Color(0xFF11161C),
            ),
          ),
        ];
      case EqSqrt(:final of):
        return [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: _Root(
              radicand: _inline(of, size, style),
              size: size,
              color: style.color ?? const Color(0xFF11161C),
            ),
          ),
        ];
      case EqSeq(:final items):
        return [for (final item in items) ..._spans(item, size, style)];
    }
  }

  /// A subscript or a superscript: smaller type, moved, and never a marker
  /// character. The baseline stays the parent's so the line height does not
  /// jump, and the glyph itself is what moves.
  InlineSpan _script(
    String text,
    double size,
    TextStyle style, {
    required bool down,
  }) {
    return WidgetSpan(
      alignment: PlaceholderAlignment.baseline,
      baseline: TextBaseline.alphabetic,
      child: Transform.translate(
        offset: Offset(0, down ? size * 0.22 : -size * 0.34),
        child: Text(
          text,
          style: style.copyWith(fontSize: size * 0.68, height: 1.0),
        ),
      ),
    );
  }

  /// A part drawn inside a fraction: the same node, as a widget, at the same
  /// size, so nesting does not change the type.
  Widget _inline(EqNode n, double size, TextStyle style) {
    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(style: style, children: _spans(n, size, style)),
    );
  }
}

class _Fraction extends StatelessWidget {
  const _Fraction({
    required this.numerator,
    required this.denominator,
    required this.size,
    required this.color,
  });

  final Widget numerator, denominator;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final bar = Container(
      height: size * 0.07 < 1.0 ? 1.0 : size * 0.07,
      color: color,
      margin: EdgeInsets.symmetric(vertical: size * 0.14),
    );
    return IntrinsicWidth(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: size * 0.18),
            child: Center(child: numerator),
          ),
          bar,
          Padding(
            padding: EdgeInsets.symmetric(horizontal: size * 0.18),
            child: Center(child: denominator),
          ),
        ],
      ),
    );
  }
}

class _Root extends StatelessWidget {
  const _Root({
    required this.radicand,
    required this.size,
    required this.color,
  });

  final Widget radicand;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Transform.scale(
          scaleY: 1.35,
          alignment: Alignment.bottomCenter,
          child: Text(
            '\u221A',
            style: TextStyle(fontSize: size, height: 1.0, color: color),
          ),
        ),
        Container(
          padding: EdgeInsets.only(top: size * 0.08, left: size * 0.06),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: color, width: 1.1)),
          ),
          child: radicand,
        ),
      ],
    );
  }
}

/// An equation on a card: the law, and the clause and page it was read from.
///
/// A card never shrinks the type to fit. If the equation is wider than the card,
/// the card scrolls sideways; that is the one case where the reader moves the
/// page instead of the page moving the law.
class EqCard extends StatelessWidget {
  const EqCard(
    this.eq, {
    super.key,
    this.size = 15,
    this.color,
    this.background,
    this.border,
    this.padding = const EdgeInsets.fromLTRB(14, 12, 14, 12),
    this.cite,
  });

  final EqRef eq;
  final double size;
  final Color? color;
  final Color? background;
  final Color? border;
  final EdgeInsets padding;

  /// 'clause · p page', already shaped for the card it sits in.
  final String? cite;

  @override
  Widget build(BuildContext context) {
    final ink = color ?? const Color(0xFF11161C);
    final citeText = cite ?? _cite();
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: border ?? ink.withValues(alpha: 0.16)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: EqView(eq.node, size: size, color: ink),
            ),
          ),
          if (citeText.isNotEmpty) ...[
            SizedBox(height: size * 0.5),
            Text(
              citeText,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: size * 0.72,
                height: 1.3,
                color: ink.withValues(alpha: 0.62),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _cite() {
    final ref = eq.ref.trim();
    final page = eq.page.trim();
    if (ref.isEmpty && page.isEmpty) return '';
    if (page.isEmpty) return ref;
    if (ref.isEmpty) return 'p $page';
    return '$ref \u00B7 p $page';
  }
}
