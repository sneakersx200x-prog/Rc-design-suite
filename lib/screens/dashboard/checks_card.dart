import 'package:flutter/material.dart';

import '../../data/mock_data.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/text.dart';
import '../../theme/tokens.dart';
import '../../widgets/section_card.dart';
import '../../widgets/status_chip.dart';

/// "Design checks" table fed by the Warnings sheet of the workbook.
class ChecksCard extends StatelessWidget {
  const ChecksCard({Key? key, this.fill = true}) : super(key: key);

  final bool fill;

  @override
  Widget build(BuildContext context) {
    final bool narrow = MediaQuery.sizeOf(context).width < 480;

    return SectionCard(
      fill: fill,
      title: context.tr('Design checks', 'فحوصات التصميم'),
      subtitle: narrow
          ? context.tr('ECP 203 / 201 · preliminary', 'الكود المصري 203 / 201 · أولي')
          : context.tr(
              'ECP 203 / 201 · preliminary, not an execution approval',
              'الكود المصري 203 / 201 · أولي، وليست موافقة تنفيذ',
            ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          StatusChip(
            status: CheckStatus.review,
            label: context.tr('Review ${Sample.reviewCount}', 'مراجعة ${Sample.reviewCount}'),
          ),
          if (!narrow) ...<Widget>[
            const SizedBox(width: 6),
            StatusChip(
              status: CheckStatus.ok,
              label: context.tr('${Sample.numericFailures} failures', 'لا فشل عددي'),
            ),
          ],
        ],
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints box) {
          final bool compact = box.maxWidth < 600;
          final int n = Sample.checks.length;
          final List<Widget> rows = <Widget>[
            for (int i = 0; i < n; i++)
              _CheckRowView(
                data: Sample.checks[i],
                compact: compact,
                last: i == n - 1,
                height: fill ? null : (compact ? 52.0 : 38.0),
              ),
          ];

          if (fill) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (!compact) const _HeaderRow(),
                for (final Widget r in rows) Expanded(child: r),
              ],
            );
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (!compact) const _HeaderRow(),
              ...rows,
            ],
          );
        },
      ),
    );
  }
}

const double _wValue = 92;
const double _wLimit = 78;
const double _wBar = 124;
const double _wStatus = 88;

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final bool ar = context.isAr;
    final TextStyle st = ts(context, size: 10.5, weight: FontWeight.w600, color: t.faint, spacing: ar ? 0 : 0.8);

    Widget cell(String en, String arText, double? w, {bool end = false}) {
      final Widget text = Text(
        ar ? arText : en.toUpperCase(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: end ? TextAlign.end : TextAlign.start,
        style: st,
      );
      return w == null ? Expanded(child: text) : SizedBox(width: w, child: text);
    }

    return Container(
      height: 26,
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: t.border))),
      child: Row(
        children: <Widget>[
          cell('Check', 'الفحص', null),
          cell('Value', 'القيمة', _wValue),
          cell('Limit', 'الحد', _wLimit),
          cell('Utilization', 'الاستخدام', _wBar),
          cell('Status', 'الحالة', _wStatus, end: true),
        ],
      ),
    );
  }
}

class _CheckRowView extends StatelessWidget {
  const _CheckRowView({
    Key? key,
    required this.data,
    required this.compact,
    required this.last,
    this.height,
  }) : super(key: key);

  final CheckRow data;
  final bool compact;
  final bool last;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final bool ar = context.isAr;
    final Color sc = StatusChip.colorOf(t, data.status);
    final String note = data.note(ar);

    final Widget content;
    if (compact) {
      content = Row(
        children: <Widget>[
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  data.label(ar),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(context, size: 13, weight: FontWeight.w500),
                ),
                const SizedBox(height: 2),
                Text(
                  note.isNotEmpty ? note : '${context.tr('Limit', 'الحد')} ${data.limit}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(context, size: 11.5, color: t.faint),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(data.value, maxLines: 1, style: ts(context, size: 13, weight: FontWeight.w600, tnum: true)),
          const SizedBox(width: 10),
          StatusChip(status: data.status, compact: true),
        ],
      );
    } else {
      content = Row(
        children: <Widget>[
          Expanded(
            child: Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  TextSpan(text: data.label(ar), style: ts(context, size: 13, weight: FontWeight.w500)),
                  if (note.isNotEmpty)
                    TextSpan(text: '   $note', style: ts(context, size: 11.5, color: t.faint)),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(
            width: _wValue,
            child: Text(data.value, maxLines: 1, style: ts(context, size: 13, weight: FontWeight.w600, tnum: true)),
          ),
          SizedBox(
            width: _wLimit,
            child: Text(data.limit, maxLines: 1, style: ts(context, size: 13, color: t.muted, tnum: true)),
          ),
          SizedBox(
            width: _wBar,
            child: data.ratio == null
                ? Text('—', style: ts(context, size: 13, color: t.faint))
                : _UtilBar(ratio: data.ratio!, color: sc),
          ),
          SizedBox(
            width: _wStatus,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: StatusChip(status: data.status, compact: true),
            ),
          ),
        ],
      );
    }

    return Container(
      height: height,
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: t.border)),
      ),
      child: content,
    );
  }
}

class _UtilBar extends StatelessWidget {
  const _UtilBar({Key? key, required this.ratio, required this.color}) : super(key: key);

  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final double f = ratio < 0 ? 0.0 : (ratio > 1 ? 1.0 : ratio);
    return Row(
      children: <Widget>[
        Expanded(
          child: Container(
            height: 6,
            decoration: BoxDecoration(color: t.border, borderRadius: BorderRadius.circular(3)),
            child: FractionallySizedBox(
              widthFactor: f,
              alignment: AlignmentDirectional.centerStart,
              child: Container(
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
              ),
            ),
          ),
        ),
        SizedBox(
          width: 38,
          child: Text(
            '${(ratio * 100).round()}%',
            textAlign: TextAlign.end,
            style: ts(context, size: 11.5, color: t.faint, tnum: true),
          ),
        ),
      ],
    );
  }
}
