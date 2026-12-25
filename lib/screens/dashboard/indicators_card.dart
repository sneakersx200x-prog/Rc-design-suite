import 'package:flutter/material.dart';

import '../../data/mock_data.dart';
import '../../data/models.dart';
import '../../painters/range_bar_painter.dart';
import '../../state/app_state.dart';
import '../../theme/text.dart';
import '../../theme/tokens.dart';
import '../../widgets/pressable.dart';
import '../../widgets/section_card.dart';
import '../../widgets/status_chip.dart';

/// Quantity indicators against usual ranges, plus the cost call-to-action.
class IndicatorsCard extends StatelessWidget {
  const IndicatorsCard({Key? key, this.fill = true}) : super(key: key);

  final bool fill;

  @override
  Widget build(BuildContext context) {
    final List<Widget> rows = <Widget>[
      for (final Indicator ind in Sample.indicators) _IndicatorRow(ind: ind),
    ];

    final Widget body;
    if (fill) {
      body = Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ...rows,
          const _CostCta(),
        ],
      );
    } else {
      final List<Widget> spaced = <Widget>[];
      for (final Widget r in rows) {
        spaced.add(r);
        spaced.add(const SizedBox(height: 14));
      }
      body = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ...spaced,
          const SizedBox(height: 2),
          const _CostCta(),
        ],
      );
    }

    return SectionCard(
      fill: fill,
      title: context.tr('Quantity indicators', 'مؤشرات الكميات'),
      subtitle: context.tr(
        'Against the usual range for framed buildings',
        'مقارنة بالمدى المعتاد للمباني الإطارية',
      ),
      child: body,
    );
  }
}

class _IndicatorRow extends StatelessWidget {
  const _IndicatorRow({Key? key, required this.ind}) : super(key: key);

  final Indicator ind;

  String _tick(double v) => fmtNum(v, v == v.roundToDouble() ? 0 : 2);

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final bool ar = context.isAr;
    final Color mc = StatusChip.colorOf(t, ind.status);

    String verdict;
    if (ind.value > ind.typicalMax) {
      verdict = context.tr('Above range', 'فوق المعتاد');
    } else if (ind.value < ind.typicalMin) {
      verdict = context.tr('Below range', 'أقل من المعتاد');
    } else {
      verdict = context.tr('In range', 'ضمن المعتاد');
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                ind.label(ar),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ts(context, size: 13, weight: FontWeight.w500),
              ),
            ),
            Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  TextSpan(
                    text: fmtNum(ind.value, ind.decimals),
                    style: ts(context, size: 14, weight: FontWeight.w700, tnum: true),
                  ),
                  TextSpan(
                    text: ' ${ind.unit}',
                    style: ts(context, size: 11.5, color: t.muted),
                  ),
                ],
              ),
              maxLines: 1,
            ),
            const SizedBox(width: 10),
            StatusChip(status: ind.status, label: verdict, compact: true),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 32,
          child: CustomPaint(
            size: Size.infinite,
            painter: RangeBarPainter(
              value: ind.value,
              scaleMin: ind.scaleMin,
              scaleMax: ind.scaleMax,
              typicalMin: ind.typicalMin,
              typicalMax: ind.typicalMax,
              track: t.border,
              zone: t.ok.op(t.isDark ? 0.30 : 0.28),
              marker: mc,
              ring: t.surface,
              tickLabel: ts(context, size: 10.5, color: t.faint),
              minLabel: _tick(ind.typicalMin),
              maxLabel: _tick(ind.typicalMax),
            ),
          ),
        ),
      ],
    );
  }
}

class _CostCta extends StatelessWidget {
  const _CostCta({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: t.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: t.border),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: t.green.op(0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: t.green.op(0.30)),
            ),
            child: Icon(Icons.payments_outlined, size: 19, color: t.green),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  context.tr('Material cost', 'تكلفة المواد'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(context, size: 13, weight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  context.tr('Enter unit prices (EGP)', 'أدخل الأسعار (جنيه)'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(context, size: 11.5, color: t.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Pressable(
            onTap: () {},
            radius: 9,
            color: t.surface,
            border: Border.all(color: t.borderStrong),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SizedBox(
              height: 32,
              child: Center(
                child: Text(
                  context.tr('Enter prices', 'أدخل الأسعار'),
                  maxLines: 1,
                  style: ts(context, size: 12.5, weight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
