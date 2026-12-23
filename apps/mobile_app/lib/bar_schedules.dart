// One bar schedule per element, every one of them built from the numbers the
// element's own engine already produced. Nothing in this file designs anything:
// it takes the steel, the diameter, the spacing and the count that the engine
// chose, and lays them out in the schedule's six columns.
//
// Where an element's engine has no count to give, the row says so in words
// instead of printing a plausible number. Those rows are listed at the end of
// the set, so a reader can see what is missing rather than assume the set is
// complete.
import 'dart:math' as math;

import 'bar_schedule.dart';
import 'beam_loads.dart';
import 'building_model.dart';
import 'column_engine.dart';
import 'footing_engine.dart';
import 'l10n.dart';
import 'pile_cap_engine.dart';
import 'slab_schedule.dart';
import 'slab_two_way.dart';

/// The lap the column engine adds to a main bar, mm, from its own mainKg
/// expression: his 1040 mm column lap, which is the larger of the two terms
/// there. Named once so the schedule and the quantity cannot drift.
const double columnLapMm = 1040;

/// A closed link's cut length, mm: two sides each way inside the cover, plus a
/// 10 d hook at each end (never under 75 mm). This is the rule the column
/// engine already uses for its stirrup length, applied here to a beam's link
/// so the two elements print the same shape of number.
double closedLinkCutMm({
  required double widthMm,
  required double depthMm,
  required double coverMm,
  required double linkDiaMm,
}) =>
    2 * ((widthMm - 2 * coverMm) + (depthMm - 2 * coverMm)) +
    2 * math.max(10 * linkDiaMm, 75);

// ---------------------------------------------------------------------------
// Slab panel
// ---------------------------------------------------------------------------

/// The slab's own schedule, moved into the shared row type. The numbers are
/// the ones [slabBarSchedule] produces: the drawing, the panel's total and this
/// row set all read the same source.
ElementSchedule slabElementSchedule(
  TwoWayDesign d, {
  String code = '',
  double fcu = 30,
}) {
  final rows = slabBarSchedule(d, fcu: fcu);
  final id = code;
  return ElementSchedule(
    code: id.isEmpty ? 'S' : id,
    kind: 'Slab',
    basis: trf('per panel, {0} × {1} m, {2} mm thick', [
      sym(d.shortSpan.toStringAsFixed(2)),
      sym(d.longSpan.toStringAsFixed(2)),
      sym(d.thickness.toStringAsFixed(0)),
    ]),
    rows: [
      for (final r in rows)
        BarScheduleRow(
          mark: id.isEmpty ? r.mark : '$id-${r.mark}',
          role: r.role,
          diameterMm: r.bar.diameter,
          spacingMm: r.bar.spacingMm,
          shape: switch (r.shape) {
            BarShape.straight => ScheduleShape.straight,
            BarShape.hookedOne => ScheduleShape.hookedOne,
            BarShape.hookedBoth => ScheduleShape.hookedBoth,
          },
          cutMm: r.cutMm,
          count: r.number,
          rule: '${r.rule} (${r.ruleSource})',
        ),
    ],
    notes: const [
      'The top marks are two strips, one at each support the bars serve, so the '
          'count of a top row is the strip count times two.',
    ],
  );
}

// ---------------------------------------------------------------------------
// Beam
// ---------------------------------------------------------------------------

/// A beam line's schedule, one element per span: the sagging bars, the top bars
/// over the support and the links, all of them the design's own numbers.
///
/// The bar lengths stop at the support. Anchorage and lap are not added,
/// because the beam's Ld is not transcribed, and the row says so rather than
/// carrying a guessed figure.
List<ElementSchedule> beamElementSchedules(
  BuildingModel model,
  BeamLine line,
  BeamLineDesign lineDesign, {
  double coverMm = 25,
}) {
  final d = lineDesign.design;
  final out = <ElementSchedule>[];
  for (var i = 0; i < line.beams.length; i++) {
    final span = line.beams[i].spanM;
    final spanMm = span * 1000;
    final code = '${line.name}-${i + 1}';
    final rows = <BarScheduleRow>[];

    final bottom = chooseBars(
      requiredMm2: d.asPosMm2,
      lengthM: span,
      position: 'bottom',
      mark: '$code-B1',
    );
    rows.add(
      bottom.count == 0
          ? BarScheduleRow.uncounted(
              mark: '$code-B1',
              role: 'bottom',
              cannotCount:
                  'no bar count up to 8 carries the design\'s '
                  '${d.asPosMm2.toStringAsFixed(0)} mm², so there is no layout to schedule',
            )
          : BarScheduleRow(
              mark: '$code-B1',
              role: 'bottom',
              diameterMm: bottom.diameterMm,
              cutMm: spanMm,
              count: bottom.count,
              shape: ScheduleShape.straight,
              rule:
                  'the design\'s sagging steel, ${d.asPosMm2.toStringAsFixed(0)} mm², '
                  'over the span; no anchorage added',
            ),
    );

    final top = chooseBars(
      requiredMm2: d.asNegMm2 > d.asMinMm2 ? d.asNegMm2 : d.asMinMm2,
      lengthM: span,
      position: 'top over the support',
      mark: '$code-T1',
    );
    rows.add(
      top.count == 0
          ? BarScheduleRow.uncounted(
              mark: '$code-T1',
              role: 'top over the support',
              cannotCount:
                  'no bar count up to 8 carries the design\'s '
                  '${(d.asNegMm2 > d.asMinMm2 ? d.asNegMm2 : d.asMinMm2).toStringAsFixed(0)} mm², '
                  'so there is no layout to schedule',
            )
          : BarScheduleRow(
              mark: '$code-T1',
              role: 'top over the support',
              diameterMm: top.diameterMm,
              cutMm: spanMm,
              count: top.count,
              shape: ScheduleShape.straight,
              rule: d.asNegMm2 > d.asMinMm2
                  ? 'the design\'s hogging steel, ${d.asNegMm2.toStringAsFixed(0)} mm², '
                        'over the span; no anchorage added'
                  : 'As,min governs at ${d.asMinMm2.toStringAsFixed(0)} mm², the design\'s hogging '
                        'steel being ${d.asNegMm2.toStringAsFixed(0)} mm²; no anchorage added',
            ),
    );

    final spacing = d.stirrupSpacingMm;
    if (spacing > 0 && d.stirrupBarMm > 0) {
      final links = (spanMm / spacing).ceil() + 1;
      rows.add(
        BarScheduleRow(
          mark: '$code-S1',
          role: 'links',
          diameterMm: d.stirrupBarMm,
          cutMm: closedLinkCutMm(
            widthMm: d.widthMm > 0 ? d.widthMm : model.beamWidthM * 1000,
            depthMm: d.depthMm > 0 ? d.depthMm : model.beamDepthM * 1000,
            coverMm: coverMm,
            linkDiaMm: d.stirrupBarMm,
          ),
          count: links,
          shape: ScheduleShape.closedLink,
          rule:
              'the design\'s ${d.stirrupLegs.toStringAsFixed(0)} legs '
              'T${d.stirrupBarMm.toStringAsFixed(0)} at ${spacing.toStringAsFixed(0)} mm: '
              'span over spacing, plus one',
        ),
      );
    } else {
      rows.add(
        BarScheduleRow.uncounted(
          mark: '$code-S1',
          role: 'links',
          cannotCount: 'the shear design produced no link spacing, so there is no link count',
        ),
      );
    }

    out.add(
      ElementSchedule(
        code: code,
        kind: 'Beam',
        basis: trf('per span, {0} m, on line {1}', [
          sym(span.toStringAsFixed(2)),
          line.name,
        ]),
        rows: rows,
        notes: [
          'Link length: two sides each way inside a ${coverMm.toStringAsFixed(0)} mm cover, '
              'plus a 10 d hook at each end, the same rule the column engine uses for its '
              'stirrups.',
        ],
      ),
    );
  }
  return out;
}

// ---------------------------------------------------------------------------
// Column
// ---------------------------------------------------------------------------

/// One column group: its main bars and its links, per column of the group.
ElementSchedule columnElementSchedule(ColumnGroupResult g) => ElementSchedule(
  code: g.code,
  kind: 'Column',
  basis: trf('per column, {0} × {1} mm, {2} m of height', [
    sym(g.bMm.toStringAsFixed(0)),
    sym(g.hMm.toStringAsFixed(0)),
    sym(g.groupHeightM.toStringAsFixed(2)),
  ]),
  rows: [
    BarScheduleRow(
      mark: '${g.code}-M',
      role: 'main',
      diameterMm: g.barDiaMm,
      cutMm: (g.groupHeightM + columnLapMm / 1000) * 1000,
      count: g.barCount,
      shape: ScheduleShape.straight,
      rule:
          'the group\'s own bar count and diameter; the height plus the '
          '${columnLapMm.toStringAsFixed(0)} mm lap the engine already carries in its main steel',
    ),
    BarScheduleRow(
      mark: '${g.code}-S',
      role: 'links',
      diameterMm: g.stirrupDiaMm,
      cutMm: g.stirrupLengthM * 1000,
      count: g.stirrupCount,
      shape: ScheduleShape.closedLink,
      rule:
          'the group\'s own link count, cut length and diameter, from its confinement '
          'length and the two spacings',
    ),
  ],
  notes: [
    'The count is one column of this group: ${g.barsPerFaceB} bars on one face and '
        '${g.barsPerFaceH} on the other, ${g.barCount} in all.',
  ],
);

// ---------------------------------------------------------------------------
// Isolated footing
// ---------------------------------------------------------------------------

/// One footing: the two mesh directions and the dowels, all from the footing
/// engine's own numbers.
ElementSchedule footingElementSchedule(FootingsConfig c, FootingResult f) =>
    ElementSchedule(
      code: f.code,
      kind: 'Footing',
      basis: trf('per footing, {0} × {1} × {2} m', [
        sym(f.sizeBM.toStringAsFixed(2)),
        sym(f.sizeLM.toStringAsFixed(2)),
        sym((f.thicknessMm / 1000).toStringAsFixed(2)),
      ]),
      rows: [
        BarScheduleRow(
          mark: '${f.code}-B',
          role: 'bottom, B direction',
          diameterMm: f.footingBarMm,
          spacingMm: f.spacingB,
          cutMm: f.barLengthB * 1000,
          count: f.barsB,
          shape: ScheduleShape.hookedBoth,
          rule:
              'the engine\'s own bar count and length: the footing width, less the cover, '
              'plus 12 d at each end',
        ),
        BarScheduleRow(
          mark: '${f.code}-L',
          role: 'bottom, L direction',
          diameterMm: f.footingBarMm,
          spacingMm: f.spacingL,
          cutMm: f.barLengthL * 1000,
          count: f.barsL,
          shape: ScheduleShape.hookedBoth,
          rule:
              'the engine\'s own bar count and length: the footing length, less the cover, '
              'plus 12 d at each end',
        ),
        BarScheduleRow(
          mark: '${f.code}-D',
          role: 'dowels',
          diameterMm: c.columnBarMm,
          cutMm:
              (f.thicknessMm - c.coverMm - 2 * f.footingBarMm) +
              12 * c.columnBarMm,
          count: f.dowelCount,
          shape: ScheduleShape.straight,
          rule:
              'the engine\'s own dowel count and length: the thickness less the cover and two '
              'bar diameters, plus 12 d into the column',
        ),
      ],
    );

// ---------------------------------------------------------------------------
// Pile cap
// ---------------------------------------------------------------------------

/// One cap: the bottom bars the engine counts, and the top mesh it sizes by
/// area but does not choose bars for.
ElementSchedule pileCapElementSchedule(
  PileCapInput i,
  PileCapResult r,
) => ElementSchedule(
  code: 'PC1',
  kind: 'Pile cap',
  basis: trf('per cap, {0} × {1} × {2} m, {3} piles', [
    sym((i.b / 1000).toStringAsFixed(2)),
    sym((i.l / 1000).toStringAsFixed(2)),
    sym((i.t / 1000).toStringAsFixed(2)),
    sym('${i.pileCount}'),
  ]),
  rows: [
    BarScheduleRow(
      mark: 'PC1-B',
      role: 'bottom, across the cap',
      diameterMm: i.barDia,
      spacingMm: r.barSpacing,
      cutMm: i.b - 2 * i.coverMm,
      count: r.barCount,
      shape: ScheduleShape.straight,
      rule:
          'the engine\'s own bar count and spacing; the length is the cap face to face '
          'less the cover, with no anchorage added',
    ),
    BarScheduleRow.uncounted(
      mark: 'PC1-T',
      role: 'top mesh',
      cannotCount:
          'the engine sizes the top mesh by area only, '
          '${r.asTop.toStringAsFixed(0)} mm²/m, and chooses no bar and no spacing for it, '
          'so there is no count here',
    ),
  ],
  notes: const [
    'The cap\'s bottom bars are counted in one direction only: the engine sizes one '
        'direction, and a second direction would be a number this file invented.',
  ],
);

// ---------------------------------------------------------------------------
// Elements the app cannot count yet
// ---------------------------------------------------------------------------

/// The combined footing, which the app has no engine for: its screen mirrors the
/// workbook's cached cells, so there is nothing here to count.
ElementSchedule combinedFootingElementSchedule() => ElementSchedule(
  code: 'CF1',
  kind: 'Combined footing',
  basis: tr('per element'),
  rows: const [
    BarScheduleRow.uncounted(
      mark: 'CF1-B',
      role: 'bottom',
      cannotCount:
          'the app has no combined-footing engine: the screen shows the workbook\'s '
          'cached cells, so there is no design of ours to count bars from',
    ),
  ],
);

/// An element the app does not design yet, named so its absence is on the page
/// and not in a reader's assumption.
ElementSchedule notDesignedElementSchedule(String kind, String code) =>
    ElementSchedule(
      code: code,
      kind: kind,
      basis: tr('per element'),
      rows: [
        BarScheduleRow.uncounted(
          mark: '$code-1',
          role: 'all bars',
          cannotCount:
              'the app has no $kind design yet, so there is nothing to count',
        ),
      ],
    );
