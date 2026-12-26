// The frame's bars as the yard reads them: a mark, a bar, a shape, a cut
// length, a count and a weight, one row per call the engine made.
//
// Nothing in this file designs anything. The counts are the engine's required
// area over the area of the bar the reader entered - the same arithmetic the
// joint drawing does - the hoop and stirrup spacings are the engine's, and
// every cut length is a sum of two numbers the drawing above the table already
// prints. Each cut is written out again under the table, term by term, so a man
// with a tape can check the length before he cuts forty of them.
//
// The one thing the rows do not carry is anchorage added to a length: a beam
// bar stops at the far cover line of its joint, because that is where the joint
// ends, and the drawing says whether that length develops L_d. A length that
// quietly carried a guessed Ld would be a bar cut for another frame.
import 'dart:math' as math;

import 'bar_schedule.dart';
import 'bar_schedules.dart';
import 'l10n.dart';
import 'portal_frame_engine.dart';
import 'portal_frame_steel.dart';

/// The frame's whole schedule: the beam's bars and stirrups, the column's bars
/// and stirrups, and the hoops the joint is tied with.
///
/// One frame, one bay, one storey - the element the screen designs. The rows
/// are per frame, so the two joints of the frame are counted once each: a joint
/// hoop set is one column's, and the frame has two columns.
ElementSchedule portalFrameSchedule(PortalFrameDesign d) {
  final steel = PortalJointSteel.of(d);
  final input = d.input;
  final spanMm = input.spanM * 1000;
  final heightMm = input.heightM * 1000;
  final coverMm = input.coverMm;

  // The beam's bars run over the span and into both joints. Each end stops at
  // the far cover line of the joint it enters, which is the column's depth less
  // one cover, measured from the column's own axis: span + column depth -
  // 2 cover. Both terms are on the drawing.
  final overJointsMm = spanMm + input.columnDepthMm - 2 * coverMm;

  // The column's bars start at the base's cover and run up through the beam's
  // soffit to the underside of the beam's top bars. The run through the joint
  // is the drawing's own drawn length, so the table and the picture agree.
  final toSoffitMm = heightMm - input.beamDepthMm / 2 - coverMm;
  final columnBarCutMm = toSoffitMm + steel.columnBarDrawnMm;

  final beamStirrupSpacingMm = steel.beamStirrupSpacingMm;
  final beamStirrupCount = beamStirrupSpacingMm > 0
      ? (spanMm / beamStirrupSpacingMm).ceil() + 1
      : 0;

  final columnStirrupSpacingMm = input.columnStirrupSpacingMm;

  final rows = <BarScheduleRow>[
    BarScheduleRow(
      mark: 'FR-B1',
      role: 'beam top, over the span and through both joints',
      diameterMm: steel.topBarMm,
      // Straight, because that is the length printed below: the bar ends at the
      // joint's cover line and this page adds no hook to it. Whether that end
      // develops L_d is the drawing's question, and the note under the table
      // says so when it does not.
      shape: ScheduleShape.straight,
      cutMm: overJointsMm,
      count: steel.beamTopBars,
      rule:
          'the engine requires ${steel.beamTopAreaMm2.toStringAsFixed(0)} mm², '
          'over one Ø${steel.topBarMm.round()} bar: '
          '${steel.beamTopBars} bars',
    ),
    BarScheduleRow(
      mark: 'FR-B2',
      role: 'beam bottom, over the span and through both joints',
      diameterMm: steel.bottomBarMm,
      shape: ScheduleShape.straight,
      cutMm: overJointsMm,
      count: steel.beamBottomBars,
      rule:
          'the engine requires '
          '${steel.beamBottomAreaMm2.toStringAsFixed(0)} mm², over one '
          'Ø${steel.bottomBarMm.round()} bar: ${steel.beamBottomBars} bars',
    ),
    if (beamStirrupCount > 0)
      BarScheduleRow(
        mark: 'FR-B3',
        role: 'beam stirrups, at the end spacing',
        diameterMm: steel.beamStirrupDiaMm,
        shape: ScheduleShape.closedLink,
        cutMm: closedLinkCutMm(
          widthMm: input.beamWidthMm,
          depthMm: input.beamDepthMm,
          coverMm: coverMm,
          linkDiaMm: steel.beamStirrupDiaMm,
        ),
        count: beamStirrupCount,
        spacingMm: beamStirrupSpacingMm,
        rule:
            'the engine ties the beam at '
            '${beamStirrupSpacingMm.toStringAsFixed(0)} mm: one at each end '
            'plus one every ${beamStirrupSpacingMm.toStringAsFixed(0)} mm',
      )
    else
      const BarScheduleRow.uncounted(
        mark: 'FR-B3',
        role: 'beam stirrups',
        cannotCount:
            'the engine returns no stirrup spacing for this beam, so '
            'there is no count to print',
        gap: GapKind.noBarCall,
      ),
    BarScheduleRow(
      mark: 'FR-C1',
      role: 'column main, base to the underside of the beam top bars',
      diameterMm: steel.columnBarMm,
      shape: ScheduleShape.straight,
      cutMm: columnBarCutMm,
      count: 2 * (steel.columnFaceBars + steel.columnSideBars),
      rule:
          'the reader\'s cage: ${steel.columnFaceBars} a face and '
          '${steel.columnSideBars} a side, twice over',
    ),
    if (columnStirrupSpacingMm != null && columnStirrupSpacingMm > 0)
      BarScheduleRow(
        mark: 'FR-C2',
        role: 'column stirrups, over the storey',
        diameterMm: steel.hoopDiaMm,
        shape: ScheduleShape.closedLink,
        cutMm: closedLinkCutMm(
          widthMm: input.columnWidthMm,
          depthMm: input.columnDepthMm,
          coverMm: coverMm,
          linkDiaMm: steel.hoopDiaMm,
        ),
        count: (heightMm / columnStirrupSpacingMm).ceil() + 1,
        spacingMm: columnStirrupSpacingMm,
        rule:
            'the spacing the reader entered, '
            '${columnStirrupSpacingMm.toStringAsFixed(0)} mm, over the '
            '${heightMm.round()} mm storey',
      )
    else
      const BarScheduleRow.uncounted(
        mark: 'FR-C2',
        role: 'column stirrups',
        cannotCount:
            'the column stirrup spacing is not entered: it is the '
            '«Column stirrup spacing» field on the inputs stage, and '
            '6-8-2-2-3 (أ) is the clause that compares it',
        gap: GapKind.noProjectInput,
      ),
    BarScheduleRow(
      mark: 'FR-J1',
      role: 'joint hoops, inside the beam depth',
      diameterMm: steel.hoopDiaMm,
      shape: ScheduleShape.closedLink,
      cutMm: closedLinkCutMm(
        widthMm: input.columnWidthMm,
        depthMm: input.columnDepthMm,
        coverMm: coverMm,
        linkDiaMm: steel.hoopDiaMm,
      ),
      count: steel.hoopCount,
      spacingMm: steel.hoopSpacingMm,
      rule:
          'the engine ties the joint at '
          '${steel.hoopSpacingMm.toStringAsFixed(0)} mm over its '
          '${d.hoops.depthMm.toStringAsFixed(0)} mm depth: ${steel.hoopCount} '
          'hoops',
    ),
  ];

  return ElementSchedule(
    code: 'FR1',
    kind: 'Portal frame',
    basis: 'one bay, one storey, both joints',
    rows: rows,
    notes: [
      'How each cut is built: the beam runs over the span and into both joints, '
          'so its length is the span plus the column depth less two covers. The '
          'column runs from the base cover to the beam soffit and on through the '
          'joint to the underside of the top bars. A link is the perimeter '
          'inside the cover, plus two hook tails of 10 d - never under 75 mm - '
          'plus the two bends the table on printed 4-52 gives at that diameter. '
          'The terms under the marks are in metres, the same unit as the cut '
          'column, in the order they are added.',
      _formula('FR-B1', overJointsMm, [
        spanMm,
        input.columnDepthMm,
        -2 * coverMm,
      ]),
      _formula('FR-B2', overJointsMm, [
        spanMm,
        input.columnDepthMm,
        -2 * coverMm,
      ]),
      if (beamStirrupCount > 0)
        _linkFormula(
          'FR-B3',
          widthMm: input.beamWidthMm,
          depthMm: input.beamDepthMm,
          coverMm: coverMm,
          linkDiaMm: steel.beamStirrupDiaMm,
        ),
      _formula('FR-C1', columnBarCutMm, [toSoffitMm, steel.columnBarDrawnMm]),
      if (columnStirrupSpacingMm != null && columnStirrupSpacingMm > 0)
        _linkFormula(
          'FR-C2',
          widthMm: input.columnWidthMm,
          depthMm: input.columnDepthMm,
          coverMm: coverMm,
          linkDiaMm: steel.hoopDiaMm,
        ),
      _linkFormula(
        'FR-J1',
        widthMm: input.columnWidthMm,
        depthMm: input.columnDepthMm,
        coverMm: coverMm,
        linkDiaMm: steel.hoopDiaMm,
      ),
      if (!d.continuity.beamTopAnchored)
        trf(
          'FR-B1 is cut straight, and a straight end through this joint does '
          'not develop L_d: the joint offers {0} mm against {1} mm. A hook '
          'would add its own tail and bend to this cut, and this page does not '
          'compute that addition rather than guess it.',
          [
            d.continuity.beamTopAvailableMm.toStringAsFixed(0),
            d.continuity.beamTopLdReducedMm.toStringAsFixed(0),
          ],
        ),
      'Anchorage is not added to a length here: a bar ends where its joint '
          'ends, and the drawing above says whether that length develops L_d.',
    ],
  );
}

/// One metre, printed to the two decimals the cut column prints.
String _m(double mm) => (mm / 1000).toStringAsFixed(2);

/// A row's cut, written as the terms that make it: the mark, the length, then
/// the terms with their signs, so a reader adding them by hand lands on the
/// number in the cut column.
String _formula(String mark, double cutMm, List<double> terms) {
  final written = StringBuffer();
  for (var i = 0; i < terms.length; i++) {
    final t = terms[i];
    if (i == 0) {
      written.write(_m(t.abs()));
    } else {
      written.write(' ${t < 0 ? '−' : '+'} ${_m(t.abs())}');
    }
  }
  return '\u2066$mark ${_m(cutMm)} = $written\u2069';
}

/// A closed link's cut, written as the perimeter inside the cover, the two hook
/// tails of 10 d (never under 75 mm) and the two bends of the print's table.
String _linkFormula(
  String mark, {
  required double widthMm,
  required double depthMm,
  required double coverMm,
  required double linkDiaMm,
}) {
  final perimeter = 2 * ((widthMm - 2 * coverMm) + (depthMm - 2 * coverMm));
  final tail = math.max(10 * linkDiaMm, 75).toDouble();
  final bend = hookBendMm(linkDiaMm);
  final cut = closedLinkCutMm(
    widthMm: widthMm,
    depthMm: depthMm,
    coverMm: coverMm,
    linkDiaMm: linkDiaMm,
  );
  return '\u2066$mark ${_m(cut)} = ${_m(perimeter)} + 2×${_m(tail)} + '
      '2×${(bend / 1000).toStringAsFixed(3)}\u2069';
}
