// The parts every screen is built from, so a screen cannot invent its own.

import 'package:material_ui/material_ui.dart';
import '../design/tokens.dart';

import 'system/tokens.dart';
import 'tokens.dart';

class MCard extends StatelessWidget {
  const MCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(MSpace.lg),
    this.onTap,
  });
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // The palette in force, not the light one.
    //
    // This card used to paint MColors.card and MColors.line, which are the
    // content palette's white and pale grey, unconditionally. The app's
    // default theme is dark, so the first screen to use a card would have got
    // a white panel on a black page - the same defect the goldens once had -
    // and nothing here would have said why. It had no callers at the time, so
    // it was fixed before it could become one screen's private mystery.
    final palette = Palette.of(Theme.of(context).brightness);
    final body = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(MRadius.lg),
        border: Border.all(color: palette.border),
      ),
      child: child,
    );
    if (onTap == null) return body;
    return InkWell(
      borderRadius: BorderRadius.circular(MRadius.lg),
      onTap: onTap,
      child: body,
    );
  }
}

class MPrimaryButton extends StatelessWidget {
  const MPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: icon == null ? const SizedBox.shrink() : Icon(icon, size: 20),
        label: Text(
          label,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: MColors.blue600,
          foregroundColor: context.palette.ink,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(MRadius.md),
          ),
        ),
      ),
    );
  }
}

/// A status line is the sheet's sentence. The colour is chosen from what the
/// sentence says, never from what a screen hopes it says.
///
/// Four verdicts and an empty, and one rule above them: the verdict of a row is
/// the worst thing on it.
enum MStatusKind {
  /// An affirmative pass with nothing held back: no disclaimer, no review ask.
  clean,

  /// A pass that disclaims its own model, so it is a pass about something
  /// narrower than it looks.
  open,

  /// REVIEW with neither a failure nor a warning in it.
  review,

  /// FAIL anywhere in the sentence, or a warning sign with no FAIL in it.
  fail,

  /// Nothing was said. This is not a clean row, and a count of clean rows must
  /// never swallow it.
  none,
}

MStatusKind statusKindOf(String text) {
  final s = text.toUpperCase();
  if (s.trim().isEmpty) return MStatusKind.none;
  // FAIL anywhere in the sentence, not only at its start, and a warning sign is
  // a failure even when the word FAIL is missing. A row that carries both a
  // REVIEW and a FAIL is a FAIL, because the worst thing on a row is what the
  // row is.
  if (s.contains('FAIL') || s.contains('\u26A0') || s.contains('WARNING')) {
    return MStatusKind.fail;
  }
  if (s.contains('REVIEW')) return MStatusKind.review;
  // A sentence that passes a check and then disclaims the model behind it is
  // OPEN, not CLEAN. "Not otherwise verified" is the wording his footings use,
  // and it slipped past this list once already: the twelve footings read as
  // checked while every one of them disclaimed its model.
  final disclaims =
      s.contains('UNVERIFIED') ||
      s.contains('NOT VERIFIED') ||
      s.contains('NOT OTHERWISE VERIFIED') ||
      s.contains('OTHERWISE VERIFIED') ||
      s.contains('NOT EVALUATED') ||
      s.contains('NOT CHECKED') ||
      s.contains('DISCLAIM') ||
      s.contains('NO IDENTIFIED SOURCE') ||
      s.contains('NOT IDENTIFIED') ||
      s.contains('ASSUMED');
  final affirms =
      s.contains('OK') ||
      s.contains('PASS') ||
      s.contains('ACCEPT') ||
      s.contains('CLEAN');
  if (affirms) return disclaims ? MStatusKind.open : MStatusKind.clean;
  // A sentence that neither affirms nor fails has not passed anything.
  return MStatusKind.open;
}

class MStatusChip extends StatelessWidget {
  const MStatusChip({super.key, required this.text, this.kind});
  final String text;
  final MStatusKind? kind;

  @override
  Widget build(BuildContext context) {
    final k = kind ?? statusKindOf(text);
    final (bg, fg, label) = switch (k) {
      MStatusKind.fail => (MColors.failSoft, context.palette.fail, 'FAIL'),
      MStatusKind.review => (
        MColors.reviewSoft,
        context.palette.review,
        'REVIEW',
      ),
      MStatusKind.open => (MColors.page, MColors.muted, 'OPEN'),
      MStatusKind.clean => (MColors.passSoft, context.palette.pass, 'CLEAN'),
      MStatusKind.none => (MColors.page, MColors.muted, ''),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(MRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (label.isNotEmpty) ...[
            Text(
              label,
              style: TextStyle(
                color: fg,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: track(0.4),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              text,
              style: TextStyle(color: fg, fontSize: 12, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }
}

/// A labelled number, the unit beside it, and the cell it came from.
class MValueTile extends StatelessWidget {
  const MValueTile({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.source,
  });
  final String label;
  final String value;
  final String? unit;
  final String? source;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: MType.label),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: Text(value, style: MType.mono.copyWith(fontSize: 20)),
            ),
            if (unit != null) ...[
              const SizedBox(width: 4),
              Text(unit!, style: MType.caption),
            ],
          ],
        ),
        if (source != null) ...[
          const SizedBox(height: 2),
          Text(source!, style: MType.caption.copyWith(fontSize: 11)),
        ],
      ],
    );
  }
}

/// A number and its unit, in that order, whatever direction the page runs in.
///
/// In an Arabic paragraph a Latin unit is laid out in front of the digits it
/// belongs to, and a row prints «kN·m 112.5» where it means 112.5 kN·m: the
/// same figure, read as another one. The run is set left to right and wrapped
/// in an isolate, so neither the paragraph's direction nor the text around it
/// can reorder it. [inText] is the same rule for a figure inside a sentence,
/// so a screen that has to keep a number in its prose does not write the rule
/// again.
class MNumberUnit extends StatelessWidget {
  const MNumberUnit(
    this.number, {
    super.key,
    this.unit = '',
    this.style,
    this.textAlign,
  });

  final String number;
  final String unit;
  final TextStyle? style;
  final TextAlign? textAlign;

  /// The figure and the unit that follows it, taken from a cell that may hold
  /// words instead. Null when the cell does not start with a figure: «مش
  /// محسوب» is not a number, and a cell of words keeps the page's direction.
  static (String, String)? split(String cell) {
    final m = RegExp(r'^\s*([-+]?\d[\d.,]*)\s*(.*)$').firstMatch(cell);
    if (m == null) return null;
    return (m.group(1)!, m.group(2)!.trim());
  }

  /// Every figure with its unit inside a sentence, isolated so the sentence
  /// cannot lay the unit out in front of its digits.
  static String inText(String text) =>
      text.replaceAllMapped(_run, (m) => '\u2066${m[0]}\u2069');

  // Longest first, so a figure with «kN·m» is one run and not «kN» with an
  // «·m» left outside it: a unit that is only half inside the isolate is a
  // unit the paragraph can still move.
  static final RegExp _run = RegExp(
    r'[-+]?\d[\d,]*(?:\.\d+)?\s?'
    r'(?:kN·m|kN\.m|kN/m²|kN/m2|kN/m|kNm|kN|kPa|MPa|mm²|mm2|mm|m³|m3|m²|m2|m|%|°|kg|طن|كجم)',
  );

  @override
  Widget build(BuildContext context) => Text(
    inText(unit.isEmpty ? number : '$number $unit'),
    textDirection: TextDirection.ltr,
    textAlign: textAlign,
    style: style,
  );
}
