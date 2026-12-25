import 'package:flutter/material.dart';

import '../../data/mock_data.dart';
import '../../data/models.dart';
import '../../painters/donut_painter.dart';
import '../../state/app_state.dart';
import '../../theme/text.dart';
import '../../theme/tokens.dart';
import '../../widgets/section_card.dart';
import '../../widgets/segmented.dart';

class _DonutData {
  const _DonutData({
    required this.slices,
    required this.colors,
    required this.unit,
    required this.decimals,
    required this.caption,
    required this.subtitle,
  });

  final List<Slice> slices;
  final List<Color> colors;
  final String unit;
  final int decimals;
  final String caption;
  final String subtitle;

  double get total => slices.fold<double>(0.0, (double a, Slice s) => a + s.value);
  List<double> get values => slices.map((Slice s) => s.value).toList();
}

_DonutData _dataFor(BuildContext context, DonutMode mode, AppTokens t) {
  final bool ar = context.isAr;
  if (mode == DonutMode.steel) {
    return _DonutData(
      slices: Sample.steelByDiameter,
      colors: <Color>[t.cyan, t.blue, t.violet, t.pink, t.orange],
      unit: 't',
      decimals: 2,
      caption: ar ? 'حديد التسليح' : 'Reinforcing steel',
      subtitle: ar ? 'حسب القطر · بعد الهالك' : 'By bar diameter · after waste',
    );
  }
  if (mode == DonutMode.cement) {
    return _DonutData(
      slices: Sample.cementByUse,
      colors: <Color>[t.violet, t.orange, t.cyan, t.lime],
      unit: 't',
      decimals: 1,
      caption: ar ? 'الأسمنت' : 'Cement',
      subtitle: ar ? 'حسب الاستخدام' : 'By use',
    );
  }
  return _DonutData(
    slices: Sample.concreteByElement,
    colors: <Color>[t.blue, t.violet, t.amber, t.teal, t.rose],
    unit: 'm³',
    decimals: 1,
    caption: ar ? 'خرسانة مسلحة' : 'RC concrete',
    subtitle: ar ? 'حسب العنصر الإنشائي' : 'By structural element',
  );
}

/// Ring chart + legend with a Concrete / Steel / Cement switch.
class DonutCard extends StatelessWidget {
  const DonutCard({Key? key, this.fill = true}) : super(key: key);

  final bool fill;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final AppState app = context.app;
    final DonutMode mode = app.donutMode;
    final _DonutData data = _dataFor(context, mode, t);

    final Widget seg = Segmented<DonutMode>(
      expand: true,
      options: <SegOption<DonutMode>>[
        SegOption<DonutMode>(DonutMode.concrete, context.tr('Concrete', 'خرسانة')),
        SegOption<DonutMode>(DonutMode.steel, context.tr('Steel', 'حديد')),
        SegOption<DonutMode>(DonutMode.cement, context.tr('Cement', 'أسمنت')),
      ],
      value: mode,
      onChanged: app.setDonut,
    );
    final Widget body = _DonutBody(mode: mode, data: data);

    return SectionCard(
      fill: fill,
      title: context.tr('Quantities breakdown', 'توزيع الكميات'),
      subtitle: data.subtitle,
      child: Column(
        mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          seg,
          const SizedBox(height: 14),
          if (fill) Expanded(child: body) else body,
        ],
      ),
    );
  }
}

class _DonutBody extends StatelessWidget {
  const _DonutBody({Key? key, required this.mode, required this.data}) : super(key: key);

  final DonutMode mode;
  final _DonutData data;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final Widget legend = _Legend(data: data);
        if (box.maxWidth >= 300) {
          final double d = box.maxWidth >= 380 ? 160.0 : 132.0;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              SizedBox(
                width: d,
                height: d,
                child: _Donut(mode: mode, data: data, thickness: d >= 160 ? 20.0 : 17.0),
              ),
              const SizedBox(width: 16),
              Expanded(child: legend),
            ],
          );
        }
        // Very narrow: stacked layout, scaled down when the height is bounded.
        return FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: box.maxWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Center(child: SizedBox(width: 150, height: 150, child: _Donut(mode: mode, data: data, thickness: 18))),
                const SizedBox(height: 12),
                legend,
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Donut extends StatelessWidget {
  const _Donut({Key? key, required this.mode, required this.data, this.thickness = 20}) : super(key: key);

  final DonutMode mode;
  final _DonutData data;
  final double thickness;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final Widget center = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          fmtNum(data.total, data.decimals),
          style: ts(context, size: 24, weight: FontWeight.w700, height: 1.1, spacing: -0.5, tnum: true),
        ),
        const SizedBox(height: 3),
        Text(
          data.unit,
          style: ts(context, size: 12, weight: FontWeight.w600, color: t.muted, height: 1.1),
        ),
        const SizedBox(height: 2),
        Text(
          data.caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ts(context, size: 11, color: t.faint, height: 1.2),
        ),
      ],
    );

    return TweenAnimationBuilder<double>(
      key: ValueKey<DonutMode>(mode),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutCubic,
      child: center,
      builder: (BuildContext context, double v, Widget? child) {
        return Stack(
          alignment: Alignment.center,
          children: <Widget>[
            CustomPaint(
              size: Size.infinite,
              painter: DonutPainter(
                values: data.values,
                colors: data.colors,
                track: t.border,
                progress: v,
                thickness: thickness,
              ),
            ),
            if (child != null) child,
          ],
        );
      },
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({Key? key, required this.data}) : super(key: key);

  final _DonutData data;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final bool ar = context.isAr;
    final double total = data.total;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int i = 0; i < data.slices.length; i++)
          Container(
            height: 34,
            decoration: BoxDecoration(
              border: i == 0 ? null : Border(top: BorderSide(color: t.border)),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: data.colors[i % data.colors.length],
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    data.slices[i].label(ar),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(context, size: 13, weight: FontWeight.w500),
                  ),
                ),
                Text(
                  fmtNum(data.slices[i].value, data.decimals),
                  style: ts(context, size: 13, weight: FontWeight.w600, tnum: true),
                ),
                SizedBox(
                  width: 36,
                  child: Text(
                    '${(data.slices[i].value / total * 100).toStringAsFixed(0)}%',
                    textAlign: TextAlign.end,
                    style: ts(context, size: 11.5, color: t.faint, tnum: true),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
