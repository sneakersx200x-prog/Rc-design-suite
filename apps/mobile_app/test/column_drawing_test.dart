import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';

import 'fixtures/his_project.dart';

import 'package:astruct/report/column_drawing.dart';
import 'package:astruct/report/sections_pdf.dart';
import 'package:astruct/schedule_engine.dart';
import 'package:astruct/wall_engine.dart';
import 'package:astruct/walls_screen.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/report/doc_l10n.dart';

import 'wall_fixture.dart';

// The drawing against the row it belongs to. A fixer trusts the picture, so the
// picture has to be the schedule: same mark, same section, same bars, same
// cover, same links, and every bar inside the links. When the two disagree the
// picture is what gets fixed.

SectionsPdfReport _report(BuildingModel model) {
  final schedule = scheduleForModel(model);
  return SectionsPdfReport(
    lang: DocLang.english,
    projectName: 'Test project',
    revision: 'A',
    date: DateTime(2026, 12, 22),
    isDemo: true,
    columns: convergeColumns(
      model,
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    ).design,
    schedule: schedule,
    footings: footingsForModel(model),
    walls: designWalls(demoWalls, demoWallConfig),
    slabMarkCount: schedule.slabMarks.length,
  );
}

/// The schedule's own printed strings, parsed back into numbers. The drawing is
/// checked against these, not against the engine a second time.
({
  String section,
  int count,
  double dia,
  double linkDia,
  double end,
  double mid,
  double cover,
  double as,
})
_printed(List<String> row) {
  final section = RegExp(r'(\d+) x (\d+)').firstMatch(row[1])!;
  final bars = RegExp(r'(\d+) phi (\d+)').firstMatch(row[2])!;
  final links = RegExp(r'phi (\d+) @ (\d+) / (\d+)').firstMatch(row[3])!;
  return (
    section: '${section.group(1)} x ${section.group(2)}',
    count: int.parse(bars.group(1)!),
    dia: double.parse(bars.group(2)!),
    linkDia: double.parse(links.group(1)!),
    end: double.parse(links.group(2)!),
    mid: double.parse(links.group(3)!),
    cover: double.parse(row[4]),
    as: double.parse(row[5]),
  );
}

void _checkAll(BuildingModel model, String which) {
  final report = _report(model);
  final rows = report.columnRows;
  final groups = report.columns.groups;
  expect(rows.length, groups.length);
  expect(rows.length, 24, reason: '$which: the set has 24 column groups');

  for (var i = 0; i < groups.length; i++) {
    final row = rows[i];
    final p = _printed(row);
    final d = ColumnDrawing.fromRow(
      g: groups[i],
      c: report.columns.config,
      scheduleRow: row,
    );
    final where = '$which ${row[0]}';

    // The mark, so the drawing and the row are the same member.
    expect(d.mark, row[0], reason: where);

    // The section the row prints is the section that is drawn.
    expect(d.sectionLabel, p.section, reason: where);
    expect(d.bMm, groups[i].bMm, reason: where);
    expect(d.hMm, groups[i].hMm, reason: where);

    // The bar count and the diameter are the row's.
    expect(d.barCount, p.count, reason: '$where: bars drawn vs bars printed');
    expect(d.bars.length, p.count, reason: where);
    expect(d.barDiaMm, p.dia, reason: where);
    expect(d.barDiameters, {p.dia}, reason: '$where: one diameter on the row');
    // The labels are the row's own strings, cell for cell.
    expect(d.sectionPrinted, row[1], reason: where);
    expect(d.mainBarsPrinted, row[2], reason: where);
    expect(d.linksPrinted, row[3], reason: where);
    expect(d.coverPrinted, row[4], reason: where);
    expect(d.asPrinted, row[5], reason: where);

    // The perimeter count and the count on the row are the same count.
    expect(
      2 * d.barsPerFaceB + 2 * d.barsPerFaceH - 4,
      p.count,
      reason: '$where: the bar positions on the four faces add to the row',
    );

    // The cover, the links and their spacing are the row's.
    expect(d.coverMm, p.cover, reason: where);
    expect(d.linkDiaMm, p.linkDia, reason: where);
    expect(d.linkSpacingEndMm, p.end, reason: where);
    expect(d.linkSpacingMidMm, p.mid, reason: where);
    expect(d.linksLabel, row[3], reason: where);

    // Every bar inside the links, with the printed cover outside them.
    expect(d.barsInsideLinks, isTrue, reason: '$where: ${d.bars}');
    for (final bar in d.bars) {
      expect(
        bar.xMm,
        greaterThanOrEqualTo(d.barFaceInsetMm - 1e-9),
        reason: '$where: bar $bar is outside the link',
      );
      expect(
        bar.xMm,
        lessThanOrEqualTo(d.bMm - d.barFaceInsetMm + 1e-9),
        reason: '$where: bar $bar is outside the link',
      );
      expect(
        bar.yMm,
        greaterThanOrEqualTo(d.barFaceInsetMm - 1e-9),
        reason: '$where: bar $bar is outside the link',
      );
      expect(
        bar.yMm,
        lessThanOrEqualTo(d.hMm - d.barFaceInsetMm + 1e-9),
        reason: '$where: bar $bar is outside the link',
      );
      // The bar centre is the cover, the link and half the bar from the face.
      final inset = d.barCentreInsetMm;
      final onX =
          (bar.xMm - inset).abs() < 1e-9 ||
          (bar.xMm - (d.bMm - inset)).abs() < 1e-9;
      final onY =
          (bar.yMm - inset).abs() < 1e-9 ||
          (bar.yMm - (d.hMm - inset)).abs() < 1e-9;
      expect(
        onX || onY,
        isTrue,
        reason: '$where: bar $bar is not on the bar line inside the links',
      );
    }

    // The area the drawn bars provide is the row's As.
    expect(
      d.drawnAreaMm2,
      closeTo(p.as, 1.0),
      reason: '$where: the drawn bars against the printed As',
    );
  }
}

void main() {
  test('every column drawing is the row the schedule prints', () {
    _checkAll(BuildingModel(), 'demo');
    _checkAll(hisProject().model, 'his building');
  });

  test('the bar line is inside the link, and the link inside the cover', () {
    final report = _report(BuildingModel());
    for (final g in report.columns.groups) {
      final d = ColumnDrawing.fromRow(
        g: g,
        c: report.columns.config,
        scheduleRow: report.columnRows.firstWhere((r) => r[0] == g.code),
      );
      expect(
        d.linkCentreInsetMm,
        greaterThan(d.coverMm),
        reason: '${d.mark}: the link is inside the cover',
      );
      expect(
        d.barCentreInsetMm,
        greaterThan(d.barFaceInsetMm),
        reason: '${d.mark}: the bar is inside the link',
      );
      expect(
        d.barFaceInsetMm,
        greaterThanOrEqualTo(d.linkCentreInsetMm),
        reason: '${d.mark}: the bar does not sit on the link',
      );
    }
  });
}
