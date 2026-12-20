// The parts every screen is built from, so a screen cannot invent its own.

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

class MCard extends StatelessWidget {
  const MCard({super.key, required this.child, this.padding = const EdgeInsets.all(MSpace.lg), this.onTap});
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final body = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: MColors.card,
        borderRadius: BorderRadius.circular(MRadius.lg),
        border: Border.all(color: MColors.line),
      ),
      child: child,
    );
    if (onTap == null) return body;
    return InkWell(borderRadius: BorderRadius.circular(MRadius.lg), onTap: onTap, child: body);
  }
}

class MPrimaryButton extends StatelessWidget {
  const MPrimaryButton({super.key, required this.label, this.onPressed, this.icon});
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
        label: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        style: FilledButton.styleFrom(
          backgroundColor: MColors.blue600,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(MRadius.md)),
        ),
      ),
    );
  }
}

/// A status line is the sheet's sentence. The colour is chosen from what the
/// sentence says, never from what a screen hopes it says.
enum MStatusKind { review, fail, pass, none }

MStatusKind statusKindOf(String text) {
  final s = text.toUpperCase();
  if (s.contains('FAIL')) return MStatusKind.fail;
  if (s.contains('REVIEW') || s.contains('NOT VERIFIED')) return MStatusKind.review;
  if (s.trim().isEmpty) return MStatusKind.none;
  if (s.contains('OK') || s.contains('PASS') || s.contains('ACCEPT')) return MStatusKind.pass;
  return MStatusKind.none;
}

class MStatusChip extends StatelessWidget {
  const MStatusChip({super.key, required this.text, this.kind});
  final String text;
  final MStatusKind? kind;

  @override
  Widget build(BuildContext context) {
    final k = kind ?? statusKindOf(text);
    final (bg, fg, label) = switch (k) {
      MStatusKind.fail => (MColors.failSoft, MColors.fail, 'FAIL'),
      MStatusKind.review => (MColors.reviewSoft, MColors.review, 'REVIEW'),
      MStatusKind.pass => (MColors.passSoft, MColors.pass, 'PASS'),
      MStatusKind.none => (MColors.page, MColors.muted, ''),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(MRadius.sm)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (label.isNotEmpty) ...[
          Text(label,
              style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.4)),
          const SizedBox(width: 8),
        ],
        Flexible(child: Text(text, style: TextStyle(color: fg, fontSize: 12, height: 1.3))),
      ]),
    );
  }
}

/// A labelled number, the unit beside it, and the cell it came from.
class MValueTile extends StatelessWidget {
  const MValueTile({super.key, required this.label, required this.value, this.unit, this.source});
  final String label;
  final String value;
  final String? unit;
  final String? source;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: MType.label),
      const SizedBox(height: 4),
      Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
        Flexible(child: Text(value, style: MType.mono.copyWith(fontSize: 20))),
        if (unit != null) ...[const SizedBox(width: 4), Text(unit!, style: MType.caption)],
      ]),
      if (source != null) ...[const SizedBox(height: 2), Text(source!, style: MType.caption.copyWith(fontSize: 11))],
    ]);
  }
}
