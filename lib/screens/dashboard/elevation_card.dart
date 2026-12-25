import 'package:flutter/material.dart';

import '../../data/mock_data.dart';
import '../../painters/elevation_painter.dart';
import '../../state/app_state.dart';
import '../../theme/text.dart';
import '../../theme/tokens.dart';
import '../../widgets/section_card.dart';
import '../../widgets/sheet.dart';
import '../../widgets/tag.dart';

/// Building elevation with levels and storey heights.
class ElevationCard extends StatelessWidget {
  const ElevationCard({Key? key, this.fill = true, this.drawingHeight = 280}) : super(key: key);

  final bool fill;
  final double drawingHeight;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final bool ar = context.isAr;
    final String height = Sample.levels.last.toStringAsFixed(2);

    final List<String> storeys = ar
        ? const <String>['أرضي', 'أول', 'ثاني', 'ثالث', 'رابع']
        : const <String>['GF', 'F1', 'F2', 'F3', 'F4'];

    final Widget sheet = Sheet(
      child: CustomPaint(
        size: Size.infinite,
        painter: ElevationPainter(
          t: t,
          label: ts(context, size: 10.5, color: t.muted),
          levels: Sample.levels,
          xs: Sample.gridX,
          storeyLabels: storeys,
        ),
      ),
    );

    return SectionCard(
      fill: fill,
      title: context.tr('Building elevation', 'الواجهة الرأسية'),
      subtitle: context.tr(
        '${Sample.floors} floors · $height m · levels in m',
        '${Sample.floors} أدوار · $height م · المناسيب بالمتر',
      ),
      trailing: Tag(
        context.tr('Max ${Sample.maxFloors} floors', 'الحد ${Sample.maxFloors} أدوار'),
        tooltip: context.tr('Maximum floors allowed for this project', 'أقصى عدد أدوار مسموح للمشروع'),
      ),
      child: fill ? sheet : SizedBox(height: drawingHeight, child: sheet),
    );
  }
}
