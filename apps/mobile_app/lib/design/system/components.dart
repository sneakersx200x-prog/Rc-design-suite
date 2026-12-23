import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

// The component set the screens are built from, so two screens cannot drift
// apart in padding, radius or type. Every component takes its colours from the
// palette, so the same widget is correct in both themes without a second
// definition.

class AstructCard extends StatelessWidget {
  const AstructCard({super.key, required this.child, this.padding, this.onTap});
  final Widget child;
  final EdgeInsets? padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final body = Container(
      padding: padding ?? const EdgeInsets.all(Space.lg),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: p.border),
        boxShadow: Elevation.card(p),
      ),
      child: child,
    );
    if (onTap == null) return body;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: body,
    );
  }
}

/// A label and its value, the shape every engineering card is made of. The
/// value is tabular and the unit sits beside it without moving the number.
class AstructValueRow extends StatelessWidget {
  const AstructValueRow({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.tone,
    this.note,
  });
  final String label;
  final String value;
  final String? unit;

  /// The value's colour when it carries a state: REVIEW, FAIL, or a stated
  /// comparison. Null means the ordinary text colour.
  final Color? tone;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xs + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: Type.body(p).copyWith(color: p.textSecondary),
                ),
              ),
              Text(
                value,
                style: Type.value(p).copyWith(color: tone ?? p.textPrimary),
              ),
              if (unit != null) ...[
                const SizedBox(width: Space.xs),
                Text(unit!, style: Type.unit(p)),
              ],
            ],
          ),
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(note!, style: Type.caption(p)),
            ),
        ],
      ),
    );
  }
}

/// A status word with its colour. The word is the information; the colour only
/// repeats it, so the state is readable without colour vision.
class AstructStatusChip extends StatelessWidget {
  const AstructStatusChip({super.key, required this.word, required this.tone});
  final String word;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.sm + 2,
        vertical: Space.xs,
      ),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(color: tone.withValues(alpha: 0.45)),
      ),
      child: Text(
        word,
        style: Type.label(p).copyWith(color: tone, letterSpacing: 1.2),
      ),
    );
  }
}

/// A section heading: the small label above a block of values.
class AstructSectionLabel extends StatelessWidget {
  const AstructSectionLabel({super.key, required this.text, this.trailing});
  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return Row(
      children: [
        Expanded(child: Text(text.toUpperCase(), style: Type.label(p))),
        if (trailing != null) Text(trailing!, style: Type.caption(p)),
      ],
    );
  }
}

/// The one big number a screen is about, with its state word under it.
class AstructMetric extends StatelessWidget {
  const AstructMetric({
    super.key,
    required this.label,
    required this.value,
    required this.state,
    required this.tone,
  });
  final String label;
  final String value;
  final String state;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return AstructCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AstructSectionLabel(text: label),
          const SizedBox(height: Space.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: Type.valueLarge(p).copyWith(fontSize: 38, color: tone),
              ),
              const SizedBox(width: Space.sm),
              Text(state, style: Type.body(p).copyWith(color: p.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }
}
