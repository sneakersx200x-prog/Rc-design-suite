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
import '../design/tokens.dart';

import '../eq/eq_node.dart';
import '../text/bidi.dart';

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
    this.breakAtBars = false,
  });

  final EqNode node;
  final double size;
  final Color? color;

  /// A law reads left to right even inside an Arabic card: the numerator of an
  /// Arabic sentence is still a Latin formula. Defaults to left to right.
  final TextDirection? textDirection;

  /// The guides write the branches of a piecewise law in one sequence, divided
  /// by a bar character: the six branches of k, the three bands of alpha_c. On a
  /// narrow card or on paper those branches are set one per line rather than run
  /// off the edge, which is how the page prints them too. The bar is the break;
  /// it is never shown to the reader.
  final bool breakAtBars;

  @override
  Widget build(BuildContext context) {
    final ink = color ?? const Color(0xFF11161C);
    final style = TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
      fontSize: size,
      height: lineHeight(1.25),
      color: ink,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    // Two splits, in this order: one row per law, then one line per branch
    // inside a law. A card that skipped the first split drew three different
    // laws as one line.
    final lines = <EqNode>[
      for (final row in _rows(node)) ...(breakAtBars ? _barLines(row) : [row]),
    ];
    Widget line(EqNode n) => RichText(
      text: TextSpan(style: style, children: _spans(n, size, style)),
    );
    return Directionality(
      textDirection: textDirection ?? TextDirection.ltr,
      child: lines.length == 1
          ? line(lines.single)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < lines.length; i++) ...[
                  if (i > 0) SizedBox(height: size * 0.42),
                  line(lines[i]),
                ],
              ],
            ),
    );
  }

  /// A step's equation can be several different laws: the stirrup stress
  /// ceiling, the residual shear, a minimum. They arrive as one sequence of
  /// sequences, and drawn as one row a reader cannot tell where one ends. Each
  /// sub-sequence is its own row.
  /// Two splits, in this order: one row per law, then one line per branch inside
  /// a law. A card that skipped the first split drew three different laws as one
  /// line.
  static List<EqNode> rowsOf(EqNode n, {bool breakAtBars = true}) => [
    for (final row in _rows(n)) ...(breakAtBars ? _barLines(row) : [row]),
  ];

  static List<EqNode> _rows(EqNode n) {
    var node = n;
    String ref = '', page = '';
    if (node is EqCited) {
      ref = node.ref;
      page = node.page;
      node = node.node;
    }
    final isLaw = (EqNode e) => e is EqSeq || e is EqCited;
    if (node is EqSeq && node.items.isNotEmpty && node.items.every(isLaw)) {
      return [
        for (final item in node.items)
          item is EqCited || (ref.isEmpty && page.isEmpty)
              ? item
              : EqCited(item, ref: ref, page: page),
      ];
    }
    return [n];
  }

  /// The clause and page a row carries, when the guide attached one to the law
  /// itself. A step with two laws from two pages must not print one citation.
  static String citeOf(EqNode n) {
    if (n is! EqCited) return '';
    final ref = n.ref.trim();
    final page = n.page.trim();
    if (ref.isEmpty && page.isEmpty) return '';
    if (page.isEmpty) return ref;
    if (ref.isEmpty) return 'p $page';
    return '$ref \u00B7 p $page';
  }

  /// Splits a sequence at the branch bars. A bar inside a fraction's numerator
  /// is left alone: only the top level is a list of branches.
  static List<EqNode> _barLines(EqNode n) {
    if (n is! EqSeq) return [n];
    final lines = <List<EqNode>>[[]];
    void add(EqNode x) => lines.last.add(x);
    for (final item in n.items) {
      if (item is EqText && item.v.contains('|')) {
        final parts = item.v.split('|');
        for (var i = 0; i < parts.length; i++) {
          if (i > 0) lines.add([]);
          final text = parts[i].trimRight();
          if (text.trim().isNotEmpty) add(EqText(text));
        }
      } else {
        add(item);
      }
    }
    final out = <EqNode>[];
    for (final l in lines) {
      if (l.isEmpty) continue;
      out.add(l.length == 1 ? l.single : EqSeq(l));
    }
    return out.isEmpty ? [n] : out;
  }

  List<InlineSpan> _spans(EqNode n, double size, TextStyle style) {
    switch (n) {
      case EqText(:final v):
        return [TextSpan(text: v)];
      case EqSym(:final v, :final sub, :final sup):
        // The symbol is set in the maths face and nothing else is: Manrope
        // stays the text face and Noto Naskh the Arabic face. A gamma drawn
        // like a Latin y is a law a reader cannot check against the page.
        final sym = style.copyWith(
          fontFamily: 'NotoSansMath',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
        );
        return [
          TextSpan(text: v, style: sym),
          if (sub != null) _script(sub, size, sym, down: true),
          if (sup != null) _script(sup, size, sym, down: false),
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
      case EqBrk():
        return [const TextSpan(text: '\n')];
      case EqCited(:final node):
        return _spans(node, size, style);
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
    // The radical is drawn, not typed. A font that lacks U+221A answers with a
    // filled box, which on a printed page reads as a corrupted law; a painter
    // cannot do that at any size.
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CustomPaint(
          size: Size(size * 0.62, size * 1.34),
          painter: _RadicalPainter(color, size * 0.09),
        ),
        // Flexible, not fixed: the radicand is text and its intrinsic width can
        // land a hair over the space left by the radical, which is a layout
        // error the reader would see as a clipped root.
        Flexible(
          child: Container(
            padding: EdgeInsets.only(top: size * 0.08, left: size * 0.06),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: color, width: 1.1)),
            ),
            child: radicand,
          ),
        ),
      ],
    );
  }
}

/// The radical sign: a short down stroke, a tick, and the riser that meets the
/// overline the radicand carries.
class _RadicalPainter extends CustomPainter {
  const _RadicalPainter(this.color, this.stroke);
  final Color color;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.square
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(size.width * 0.10, size.height * 0.62)
      ..lineTo(size.width * 0.34, size.height * 0.54)
      ..lineTo(size.width * 0.62, size.height * 0.98)
      ..lineTo(size.width * 0.98, size.height * 0.02);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(_RadicalPainter old) =>
      old.color != color || old.stroke != stroke;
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
    final rows = EqView.rowsOf(eq.node);
    final outer = cite ?? _cite();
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
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) SizedBox(height: size * 0.7),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: EqView(rows[i], size: size, color: ink),
              ),
            ),
            // A row that carries its own clause and page prints them under
            // itself: two laws from two pages never share one citation.
            if (EqView.citeOf(rows[i]).isNotEmpty) ...[
              SizedBox(height: size * 0.28),
              _citeText(EqView.citeOf(rows[i]), size, ink),
            ],
          ],
          if (outer.isNotEmpty &&
              !rows.any((r) => EqView.citeOf(r).isNotEmpty)) ...[
            SizedBox(height: size * 0.5),
            Text(
              outer,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: size * 0.72,
                height: lineHeight(1.3),
                color: ink.withValues(alpha: 0.62),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// A citation carries Arabic-Indic numbers and Arabic words, and at the size
  /// an equation card sets it, 6.8 pt on an A4 page, it is not type a reader can
  /// use. It keeps a floor, states its own direction, and isolates its runs.
  Widget _citeText(String text, double size, Color ink) {
    final dir = RegExp('[\u0600-\u06FF]').hasMatch(text)
        ? TextDirection.rtl
        : TextDirection.ltr;
    return Directionality(
      textDirection: dir,
      child: Text(
        isolateRuns(text),
        textAlign: dir == TextDirection.rtl ? TextAlign.right : null,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: size * 0.72 < 10 ? 10 : size * 0.72,
          height: lineHeight(1.6),
          color: ink.withValues(alpha: 0.72),
        ),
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
