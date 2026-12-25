import 'package:flutter/material.dart';

import '../data/mock_data.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import '../theme/text.dart';
import '../theme/tokens.dart';
import '../widgets/kpi_card.dart';
import 'dashboard/checks_card.dart';
import 'dashboard/donut_card.dart';
import 'dashboard/elevation_card.dart';
import 'dashboard/indicators_card.dart';
import 'dashboard/plan_card.dart';

enum _Mode { wide, medium, narrow }

/// Project dashboard. Layout adapts to the width of the content area:
/// wide (>= 1100) fixed-height rows, medium (>= 860) two rows + stacked tables,
/// narrow everything stacked.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final double w = box.maxWidth;
        final double padH = w >= 1100 ? 28 : (w >= 640 ? 20 : 16);
        final double inner = w - padH * 2;
        final _Mode mode = inner >= 1100 ? _Mode.wide : (inner >= 860 ? _Mode.medium : _Mode.narrow);
        final double gap = mode == _Mode.narrow && inner < 640 ? 12 : 18;

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(padH, inner < 640 ? 16 : 22, padH, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _TitleRow(narrow: mode == _Mode.narrow, wide: mode == _Mode.wide),
              SizedBox(height: gap),
              _kpiSection(context, mode, inner, gap),
              SizedBox(height: gap),
              _midSection(mode, inner, gap),
              SizedBox(height: gap),
              _bottomSection(mode, gap),
              const SizedBox(height: 18),
              const _Footer(),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------- sections

Widget _grid(List<Widget> items, int cols, double gap, double height) {
  final List<Widget> rows = <Widget>[];
  for (int i = 0; i < items.length; i += cols) {
    final List<Widget> cells = <Widget>[];
    for (int j = 0; j < cols; j++) {
      if (j > 0) cells.add(SizedBox(width: gap));
      final int idx = i + j;
      cells.add(Expanded(child: idx < items.length ? items[idx] : const SizedBox.shrink()));
    }
    if (rows.isNotEmpty) rows.add(SizedBox(height: gap));
    rows.add(
      SizedBox(
        height: height,
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: cells),
      ),
    );
  }
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
}

Widget _kpiSection(BuildContext context, _Mode mode, double inner, double gap) {
  final List<Widget> k = _kpis(context);
  if (mode == _Mode.wide) return _grid(k, 6, gap, 128);
  if (mode == _Mode.medium) return _grid(k, 3, gap, 128);
  if (inner >= 600) return _grid(k, 3, gap, 128);
  return _grid(k, 2, gap, 124);
}

Widget _midSection(_Mode mode, double inner, double gap) {
  if (mode == _Mode.wide) {
    return SizedBox(
      height: 344,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Expanded(flex: 10, child: PlanCard()),
          SizedBox(width: gap),
          const Expanded(flex: 6, child: DonutCard()),
          SizedBox(width: gap),
          const Expanded(flex: 6, child: ElevationCard()),
        ],
      ),
    );
  }
  if (mode == _Mode.medium) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SizedBox(height: 344, child: PlanCard()),
        SizedBox(height: gap),
        SizedBox(
          height: 344,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Expanded(child: DonutCard()),
              SizedBox(width: gap),
              const Expanded(child: ElevationCard()),
            ],
          ),
        ),
      ],
    );
  }
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      PlanCard(fill: false, drawingHeight: inner < 640 ? 250 : 300),
      SizedBox(height: gap),
      const DonutCard(fill: false),
      SizedBox(height: gap),
      const ElevationCard(fill: false, drawingHeight: 290),
    ],
  );
}

Widget _bottomSection(_Mode mode, double gap) {
  if (mode == _Mode.wide) {
    return SizedBox(
      height: 344,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Expanded(flex: 14, child: ChecksCard()),
          SizedBox(width: gap),
          const Expanded(flex: 8, child: IndicatorsCard()),
        ],
      ),
    );
  }
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      const ChecksCard(fill: false),
      SizedBox(height: gap),
      const IndicatorsCard(fill: false),
    ],
  );
}

// -------------------------------------------------------------------- KPIs

List<Widget> _kpis(BuildContext context) {
  final AppTokens t = context.tokens;
  final bool ar = context.isAr;

  List<double> vals(List<Slice> s) => s.map((Slice e) => e.value).toList();

  final double gravelRatio = Sample.gravelM3 / Sample.sandByUse.first.value;
  final int extPct = (Sample.bricksSplit.first.value / Sample.bricks * 100).round();
  final int intPct = (Sample.bricksSplit.last.value / Sample.bricks * 100).round();

  return <Widget>[
    KpiCard(
      color: t.concrete,
      icon: Icons.view_in_ar_outlined,
      label: ar ? 'الخرسانة المسلحة' : 'RC concrete',
      value: fmtNum(Sample.concreteM3, 1),
      unit: ar ? 'م³' : 'm³',
      sub: ar
          ? '${Sample.concretePerM2.toStringAsFixed(3)} م³ لكل م² مبني'
          : '${Sample.concretePerM2.toStringAsFixed(3)} m³ per built m²',
      parts: vals(Sample.concreteByElement),
    ),
    KpiCard(
      color: t.steel,
      icon: Icons.grid_4x4,
      label: ar ? 'حديد التسليح' : 'Reinforcing steel',
      value: fmtNum(Sample.steelT, 2),
      unit: ar ? 'طن' : 't',
      sub: ar
          ? '${Sample.steelPerM3.toStringAsFixed(1)} كجم/م³ · ${Sample.steelPerM2.toStringAsFixed(1)} كجم/م²'
          : '${Sample.steelPerM3.toStringAsFixed(1)} kg/m³ · ${Sample.steelPerM2.toStringAsFixed(1)} kg/m²',
      parts: vals(Sample.steelByDiameter),
    ),
    KpiCard(
      color: t.cement,
      icon: Icons.inventory_2_outlined,
      label: ar ? 'الأسمنت' : 'Cement',
      value: fmtNum(Sample.cementBags, 0),
      unit: ar ? 'شيكارة' : 'bags',
      sub: ar
          ? '${Sample.cementT.toStringAsFixed(1)} طن · شيكارة 50 كجم'
          : '${Sample.cementT.toStringAsFixed(1)} t · 50 kg bags',
      parts: vals(Sample.cementByUse),
    ),
    KpiCard(
      color: t.sand,
      icon: Icons.terrain,
      label: ar ? 'الرمل' : 'Sand',
      value: fmtNum(Sample.sandM3, 1),
      unit: ar ? 'م³' : 'm³',
      sub: ar
          ? '${Sample.sandByUse.first.value.toStringAsFixed(1)} م³ للخرسانة'
          : '${Sample.sandByUse.first.value.toStringAsFixed(1)} m³ in concrete',
      parts: vals(Sample.sandByUse),
    ),
    KpiCard(
      color: t.gravel,
      icon: Icons.scatter_plot,
      label: ar ? 'الزلط / الدولوميت' : 'Gravel / dolomite',
      value: fmtNum(Sample.gravelM3, 1),
      unit: ar ? 'م³' : 'm³',
      sub: ar
          ? 'رمل : زلط = 1 : ${gravelRatio.toStringAsFixed(2)}'
          : 'Sand : gravel = 1 : ${gravelRatio.toStringAsFixed(2)}',
      parts: vals(Sample.aggregates),
    ),
    KpiCard(
      color: t.bricks,
      icon: Icons.view_module_outlined,
      label: ar ? 'الطوب' : 'Bricks',
      value: fmtNum(Sample.bricks, 0),
      unit: ar ? 'طوبة' : 'pcs',
      sub: ar ? '$extPct% خارجي · $intPct% قواطيع' : '$extPct% ext. · $intPct% int.',
      parts: vals(Sample.bricksSplit),
    ),
  ];
}

// -------------------------------------------------------------- title row

class _TitleRow extends StatelessWidget {
  const _TitleRow({Key? key, required this.narrow, required this.wide}) : super(key: key);

  final bool narrow;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final bool ar = context.isAr;
    final String size = '${Sample.planW.toStringAsFixed(0)} × ${Sample.planD.toStringAsFixed(0)}';

    final Widget titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          context.tr('Dashboard', 'لوحة النتائج'),
          style: ts(context, size: narrow ? 22 : 26, weight: FontWeight.w700, spacing: ar ? 0 : -0.5, height: 1.15),
        ),
        const SizedBox(height: 4),
        Text(
          ar
              ? '${Sample.projectAr}${narrow ? '\n' : ' · '}${Sample.floors} أدوار · $size م · ${Sample.date}'
              : '${Sample.projectEn}${narrow ? '\n' : ' · '}${Sample.floors} floors · $size m · ${Sample.date}',
          maxLines: narrow ? 2 : 1,
          overflow: TextOverflow.ellipsis,
          style: ts(context, size: 13, color: t.muted, height: 1.3),
        ),
      ],
    );

    final Widget pills = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        _Pill(
          icon: Icons.warning_amber_rounded,
          color: t.warn,
          text: context.tr('Review required · ${Sample.reviewCount}', 'مراجعة مطلوبة · ${Sample.reviewCount}'),
        ),
        _Pill(
          icon: Icons.check_circle_outline_rounded,
          color: t.ok,
          text: context.tr('${Sample.numericFailures} numeric failures', 'لا فشل عددي'),
        ),
        if (wide)
          _Pill(
            icon: Icons.fact_check_outlined,
            color: t.muted,
            neutral: true,
            text: context.tr('Live QA ${Sample.qa}', 'فحص حي ${Sample.qa}'),
          ),
      ],
    );

    if (narrow) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          titleBlock,
          const SizedBox(height: 12),
          pills,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(child: titleBlock),
        const SizedBox(width: 16),
        pills,
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    Key? key,
    required this.icon,
    required this.color,
    required this.text,
    this.neutral = false,
  }) : super(key: key);

  final IconData icon;
  final Color color;
  final String text;
  final bool neutral;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return Container(
      height: 30,
      padding: const EdgeInsetsDirectional.only(start: 9, end: 12),
      decoration: BoxDecoration(
        color: neutral ? t.surface : color.op(0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: neutral ? t.border : color.op(0.30)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Text(
            text,
            maxLines: 1,
            style: ts(context, size: 12.5, weight: FontWeight.w600, color: neutral ? t.muted : color),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return Center(
      child: Text(
        context.tr(
          'Preliminary-design tool. Not an execution approval.  ©  ${Sample.designerEn}',
          'أداة تصميم أولي، وليست موافقة تنفيذ.  ©  ${Sample.designerAr}',
        ),
        textAlign: TextAlign.center,
        style: ts(context, size: 11.5, color: t.faint, height: 1.5),
      ),
    );
  }
}
