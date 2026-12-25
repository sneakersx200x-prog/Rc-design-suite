import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/tokens.dart';

/// Hover / press aware box. Used instead of InkWell so that decorated
/// containers never fight with ink splashes.
class Pressable extends StatefulWidget {
  const Pressable({
    Key? key,
    required this.child,
    this.onTap,
    this.radius = 10,
    this.color,
    this.hoverColor,
    this.border,
    this.padding,
    this.tooltip,
  }) : super(key: key);

  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  final Color? color;
  final Color? hoverColor;
  final BoxBorder? border;
  final EdgeInsetsGeometry? padding;
  final String? tooltip;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _hover = false;
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final bool enabled = widget.onTap != null;

    Color bg = widget.color ?? Colors.transparent;
    if (enabled && (_hover || _down)) {
      bg = widget.hoverColor ?? t.hover;
    }

    Widget w = AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      padding: widget.padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(widget.radius),
        border: widget.border,
      ),
      child: widget.child,
    );

    w = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapUp: enabled ? (_) => setState(() => _down = false) : null,
      onTapCancel: enabled ? () => setState(() => _down = false) : null,
      child: w,
    );

    w = MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: w,
    );

    if (widget.tooltip != null) {
      w = Tooltip(
        message: widget.tooltip!,
        waitDuration: const Duration(milliseconds: 500),
        child: w,
      );
    }
    return w;
  }
}
