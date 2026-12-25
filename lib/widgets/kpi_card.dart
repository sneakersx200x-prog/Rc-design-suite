import 'package:flutter/material.dart';

import '../painters/stacked_bar_painter.dart';
import '../state/app_state.dart';
import '../theme/text.dart';
import '../theme/tokens.dart';

/// Material quantity tile: coloured icon, big figure, note line and a
/// composition bar. Give it a fixed height from the parent.
class KpiCard extends StatelessWidget {
  const KpiCard({
    Key? key,
    required this.color,
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.sub,
    required this.parts,
  }) : super(key: key);

  final Color color;
  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final String sub;
  final List<double> parts;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: t.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: color.op(0.14),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: color.op(0.32)),
                ),
                child: Icon(icon, size: 15, color: color),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(context, size: 12.5, weight: FontWeight.w500, color: t.muted),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text.rich(
                  TextSpan(
                    children: <InlineSpan>[
                      TextSpan(
                        text: value,
                        style: ts(context, size: 27, weight: FontWeight.w700, height: 1.1, spacing: -0.6, tnum: true),
                      ),
                      TextSpan(
                        text: ' $unit',
                        style: ts(context, size: 12.5, weight: FontWeight.w500, color: t.muted),
                      ),
                    ],
                  ),
                  maxLines: 1,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ts(context, size: 11.5, color: t.faint),
              ),
            ],
          ),
          SizedBox(
            height: 6,
            width: double.infinity,
            child: CustomPaint(
              painter: StackedBarPainter(values: parts, color: color, track: t.border),
            ),
          ),
        ],
      ),
    );
  }
}
