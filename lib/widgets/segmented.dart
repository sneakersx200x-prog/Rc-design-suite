import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/text.dart';
import '../theme/tokens.dart';

class SegOption<T> {
  const SegOption(this.value, this.label);

  final T value;
  final String label;
}

/// Compact pill switch (e.g. Concrete | Steel | Cement).
class Segmented<T> extends StatelessWidget {
  const Segmented({
    Key? key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.expand = false,
  }) : super(key: key);

  final List<SegOption<T>> options;
  final T value;
  final ValueChanged<T> onChanged;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final List<Widget> items = <Widget>[];

    for (final SegOption<T> o in options) {
      final bool sel = o.value == value;
      final Widget seg = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(o.value),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 28,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: sel ? (t.isDark ? t.borderStrong : t.surface) : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: sel ? (t.isDark ? t.borderStrong : t.border) : Colors.transparent),
              boxShadow: sel && !t.isDark
                  ? <BoxShadow>[BoxShadow(color: const Color(0x14000000), blurRadius: 4, offset: const Offset(0, 1))]
                  : null,
            ),
            child: Text(
              o.label,
              maxLines: 1,
              style: ts(context, size: 12, weight: FontWeight.w600, color: sel ? t.text : t.muted),
            ),
          ),
        ),
      );
      items.add(expand ? Expanded(child: seg) : seg);
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: t.isDark ? t.bg : t.hover,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: t.border),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: items,
      ),
    );
  }
}
