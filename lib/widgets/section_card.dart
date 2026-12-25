import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/text.dart';
import '../theme/tokens.dart';

/// Bordered surface with a title row. Set [fill] when the parent gives a
/// bounded height (desktop rows); otherwise the card wraps its content.
class SectionCard extends StatelessWidget {
  const SectionCard({
    Key? key,
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
    this.fill = false,
    this.padding = const EdgeInsets.fromLTRB(20, 16, 20, 18),
  }) : super(key: key);

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final bool fill;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;

    final Widget header = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ts(context, size: 14.5, weight: FontWeight.w600, height: 1.25),
              ),
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(context, size: 12, color: t.muted, height: 1.3),
                  ),
                ),
            ],
          ),
        ),
        if (trailing != null) ...<Widget>[
          const SizedBox(width: 12),
          trailing!,
        ],
      ],
    );

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: t.border),
      ),
      child: Column(
        mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          header,
          const SizedBox(height: 14),
          if (fill) Expanded(child: child) else child,
        ],
      ),
    );
  }
}
