import 'package:flutter/material.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import '../theme/text.dart';
import '../theme/tokens.dart';

/// Small pill: OK / Review / Note / Fail.
class StatusChip extends StatelessWidget {
  const StatusChip({Key? key, required this.status, this.label, this.compact = false}) : super(key: key);

  final CheckStatus status;
  final String? label;
  final bool compact;

  static Color colorOf(AppTokens t, CheckStatus s) {
    if (s == CheckStatus.ok) return t.ok;
    if (s == CheckStatus.review) return t.warn;
    if (s == CheckStatus.info) return t.info;
    return t.fail;
  }

  static IconData iconOf(CheckStatus s) {
    if (s == CheckStatus.ok) return Icons.check_rounded;
    if (s == CheckStatus.review) return Icons.priority_high_rounded;
    if (s == CheckStatus.info) return Icons.info_outline_rounded;
    return Icons.close_rounded;
  }

  String _text(BuildContext context) {
    if (label != null) return label!;
    if (status == CheckStatus.ok) return context.tr('OK', 'سليم');
    if (status == CheckStatus.review) return context.tr('Review', 'مراجعة');
    if (status == CheckStatus.info) return context.tr('Note', 'تنبيه');
    return context.tr('Fail', 'فشل');
  }

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final Color c = colorOf(t, status);
    final double h = compact ? 20 : 24;
    return Container(
      height: h,
      padding: EdgeInsetsDirectional.only(start: compact ? 6 : 7, end: compact ? 8 : 10),
      decoration: BoxDecoration(
        color: c.op(t.isDark ? 0.13 : 0.10),
        borderRadius: BorderRadius.circular(h / 2),
        border: Border.all(color: c.op(t.isDark ? 0.30 : 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(iconOf(status), size: compact ? 12 : 13, color: c),
          const SizedBox(width: 4),
          Text(
            _text(context),
            maxLines: 1,
            style: ts(context, size: compact ? 11 : 11.5, weight: FontWeight.w600, color: c, height: 1.1),
          ),
        ],
      ),
    );
  }
}
