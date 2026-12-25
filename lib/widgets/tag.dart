import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/text.dart';
import '../theme/tokens.dart';

/// Tiny outlined label such as "N.T.S." or "Max 6".
class Tag extends StatelessWidget {
  const Tag(this.text, {Key? key, this.color, this.tooltip}) : super(key: key);

  final String text;
  final Color? color;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final Color c = color ?? t.faint;
    final Widget w = Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color == null ? t.border : c.op(0.35)),
        color: color == null ? Colors.transparent : c.op(0.10),
      ),
      child: Text(
        text,
        maxLines: 1,
        style: ts(context, size: 10.5, weight: FontWeight.w600, color: c, spacing: 0.4, height: 1.1),
      ),
    );
    if (tooltip == null) return w;
    return Tooltip(message: tooltip!, child: w);
  }
}
