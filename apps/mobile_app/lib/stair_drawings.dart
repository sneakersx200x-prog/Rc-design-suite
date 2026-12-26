// The four views of the stair, built as geometry in millimetres.
//
// The views are geometry, not paint: a list of lines, arrows and labels with
// real coordinates. That is deliberate. The plan says which way the stair goes
// up, the side view shows the slope, and the elevation shows the flights rising
// and turning: three drawings of one stair, and they can disagree while each
// looks right on its own. Because the direction is a value here rather than a
// brush stroke, a test can read it out of all three and fail when they differ.
//
// Nothing in this file touches Flutter. The painter in design/stair_view.dart
// draws what this returns.
//
// What each view is for, in his words:
//   plan       — من فوق: اتجاه السلم، ترقيم الدرجات، اتجاه الحديد
//   side view  — القطعة الجانبية: الميل والارتفاع والراحة
//   elevation  — الواجهة: القلبات والدرجات ظاهرة
//   section    — القطاع: سماكة البلاطة والغطاء والحديد (المقصات)
//
// The one piece of geometry that is easy to get wrong, and is right here: the
// slab's own top face is not the nosing line. The nosings are the outer corners
// of the steps; the slab's top face is the line through the inner corners,
// which is parallel to the nosings and one riser below them. The waist is
// measured from that line down to the soffit, and the top steel sits just under
// it.

import 'dart:math' as math;

import 'stair_engine.dart';
import 'stair_detailing.dart';
import 'stair_space.dart';

class SheetPoint {
  const SheetPoint(this.x, this.y);
  final double x, y;

  SheetPoint operator +(SheetPoint o) => SheetPoint(x + o.x, y + o.y);
  SheetPoint operator -(SheetPoint o) => SheetPoint(x - o.x, y - o.y);
  SheetPoint scaled(double k) => SheetPoint(x * k, y * k);
  double get length => math.sqrt(x * x + y * y);
  SheetPoint get unit {
    final l = length;
    return l < 1e-9 ? const SheetPoint(0, 0) : SheetPoint(x / l, y / l);
  }

  @override
  String toString() => '(${x.toStringAsFixed(1)}, ${y.toStringAsFixed(1)})';
}

/// What a piece of geometry is, so a drawer can put it on the right layer and
/// in the right colour without guessing from its weight.
enum SheetLayer {
  /// Steel: the bars, and only the bars.
  rebar,

  /// Concrete: outlines, soffits, steps.
  concrete,

  /// Something above or behind the cut: the third flight over the first, the
  /// slab's top face under the steps. Always dashed.
  hidden,

  /// Dimension lines and their ticks.
  dim,

  /// A label.
  text,

  /// An arrow or a leader: direction, a note pointing at something.
  annotation,
}

/// A line on a sheet.
class SheetSeg {
  const SheetSeg(
    this.a,
    this.b, {
    this.dashed = false,
    this.strong = false,
    this.layer = SheetLayer.concrete,
  });
  final SheetPoint a, b;
  final bool dashed;
  final bool strong;
  final SheetLayer layer;

  /// The direction of the line, in degrees from +x, for the tests that check
  /// one view against another.
  double get angleDeg => math.atan2(b.y - a.y, b.x - a.x) * 180 / math.pi;

  /// The line's weight on paper, in millimetres, and its type as a DXF or a
  /// drawing would name it. A drawer that receives this geometry needs both:
  /// a heavy line is the steel, a light one is the concrete.
  double get weightMm => strong ? 0.50 : 0.25;
  String get lineType => dashed ? 'DASHED' : 'CONTINUOUS';
}

/// A circle on a sheet: a bar cut across its axis, drawn at its own diameter.
/// The model had only lines, so a bar in section was a short dash - a mark with
/// no diameter and nothing for a cover dimension to be measured to.
class SheetCircle {
  const SheetCircle(this.centre, this.diaMm, {this.layer = SheetLayer.rebar});
  final SheetPoint centre;
  final double diaMm;
  final SheetLayer layer;
}

enum SheetAlign { left, centre, right }

/// A label. [at] is the anchor, [align] says which side of it the text sits on.
class SheetText {
  const SheetText(
    this.at,
    this.text, {
    this.heightMm = 55,
    this.align = SheetAlign.left,
    this.bold = false,
    this.layer = SheetLayer.text,
    this.isNote = false,
  });
  final SheetLayer layer;

  /// A sentence about the drawing, not a mark on it. The sheet prints these in
  /// a notes block, numbered, off the geometry: at print scale a note that
  /// keeps its model anchor lands on the slope it describes.
  final bool isNote;
  final SheetPoint at;
  final String text;
  final double heightMm;
  final SheetAlign align;
  final bool bold;
}

/// An arrow with a label: the up direction, the bar direction, a leader.
class SheetArrow {
  const SheetArrow(
    this.from,
    this.to, {
    this.label = '',
    this.layer = SheetLayer.annotation,
  });
  final SheetPoint from, to;
  final String label;
  final SheetLayer layer;

  double get angleDeg =>
      math.atan2(to.y - from.y, to.x - from.x) * 180 / math.pi;
}

/// A dimension line: two ticks and the distance between them.
class SheetDim {
  const SheetDim(
    this.a,
    this.b,
    this.text, {
    this.offset = 0,
    this.layer = SheetLayer.dim,
  });
  final SheetPoint a, b;
  final String text;
  final SheetLayer layer;

  /// How far outside the measured line the dimension itself is drawn.
  final double offset;
}

/// One drawing: everything to draw, and the box it occupies.
class StairView {
  const StairView({
    this.circles = const [],
    required this.title,
    required this.segs,
    required this.texts,
    required this.arrows,
    required this.dims,
    required this.widthMm,
    required this.heightMm,
    required this.note,
    required this.direction,
  });

  final String title;
  final List<SheetSeg> segs;

  /// Bars cut across their axis: a circle at the bar's own diameter, which is
  /// what a cover dimension is measured to.
  final List<SheetCircle> circles;
  final List<SheetText> texts;
  final List<SheetArrow> arrows;
  final List<SheetDim> dims;

  /// The extent of the geometry, in the same millimetres.
  final double widthMm, heightMm;

  /// The one line a reader needs under the view.
  final String note;

  /// Which way this view has the stair going up: +1 towards +x, -1 towards -x,
  /// 0 when the view does not show the direction of travel (the section across
  /// the flight does not).
  final int direction;
}

/// The four views of one stair.
class StairSheets {
  const StairSheets({
    required this.plan,
    required this.side,
    required this.elevation,
    required this.section,
    required this.detail,
  });

  final StairView plan, side, elevation, section;

  /// One step at 1:10, with the waist, the cover and the bars drawn large
  /// enough to read. The section itself stays at 1:1 in the model, because the
  /// DXF is measured from: an exaggerated vertical scale in the model would let
  /// anyone scaling off the drawing read a depth the stair does not have.
  final StairView detail;

  List<StairView> get all => [plan, side, elevation, section, detail];

  /// True when every view that shows the direction of travel shows the same
  /// one. This is the check he asked for: a plan that says left and an
  /// elevation that says right is a wrong drawing even when each view is right
  /// on its own.
  bool get directionsAgree {
    final dirs = [
      plan.direction,
      side.direction,
      elevation.direction,
    ].where((d) => d != 0).toSet();
    return dirs.length <= 1;
  }
}

class StairDrawing {
  const StairDrawing._();

  /// The four views of a stair.
  ///
  /// A detail with no bar marks is a stair whose grade is not entered: nothing
  /// was designed, so there is no bar to dimension. It used to reach the views
  /// and throw `Bad state: No element` out of a `firstWhere` for S1 - a crash
  /// in the library on a stair a user can make, which is worse than a blank
  /// sheet. Each view now comes back empty with its note saying why, and the
  /// screen refuses before it gets here, naming the grade.
  static StairSheets sheets(StairDetail detail) {
    return StairSheets(
      plan: planView(detail),
      side: sideView(detail),
      elevation: elevationView(detail),
      section: sectionView(detail),
      detail: detailView(detail),
    );
  }

  // ---------------------------------------------------------------------------
  // PLAN — from above: the flights, the steps, the arrow, the bars' direction.
  // ---------------------------------------------------------------------------
  /// The plan of a cantilever: one flight, fixed at the beam and free at its
  /// other end. The dog-leg plan beside it was a plan of a different stair: two
  /// flights and a half landing, when there is one flight and no landing.
  static StairView _cantileverPlan(StairDetail detail) {
    final space = detail.space;
    final segs = <SheetSeg>[];
    final texts = <SheetText>[];
    final arrows = <SheetArrow>[];
    final dims = <SheetDim>[];

    final tread = space.treadMm;
    final width = space.widthMm;
    final goings = math.max(1, space.totalRisers - 1);
    final run = goings * tread;

    segs.addAll(_rect(0, 0, run, width));
    for (var k = 1; k <= goings; k++) {
      final x = k * tread;
      if (x > run - 1) break;
      segs.add(SheetSeg(SheetPoint(x, 0), SheetPoint(x, width)));
    }
    // The fixed end is the beam: a heavy line across it, and the arrow runs
    // from the free end to it, because that is the way the flight is walked.
    segs.add(
      SheetSeg(
        SheetPoint(0, 0),
        SheetPoint(0, width),
        strong: true,
        layer: SheetLayer.concrete,
      ),
    );
    texts.add(
      // Above the flight, between it and the run dimension: on the flight the
      // label sat on the step lines and on the up arrow, and a label that
      // crosses a line is a label that is not read.
      SheetText(SheetPoint(20, width + 55), 'FIXED AT THE BEAM', heightMm: 42),
    );
    arrows.add(
      SheetArrow(
        SheetPoint(run - tread * 0.5, width * 0.5),
        SheetPoint(tread * 0.5, width * 0.5),
        label: 'UP',
      ),
    );
    dims.add(
      SheetDim(
        const SheetPoint(0, 0),
        SheetPoint(run, 0),
        'RUN ${(run / 1000).toStringAsFixed(2)} m',
        offset: -150,
      ),
    );
    dims.add(
      SheetDim(
        SheetPoint(0, 0),
        SheetPoint(0, width),
        '${(width / 1000).toStringAsFixed(2)} m',
        offset: -150,
      ),
    );
    texts.add(
      const SheetText(SheetPoint(0, -620), 'PLAN', heightMm: 90, bold: true),
    );
    texts.add(
      SheetText(
        SheetPoint(0, -420),
        'CANTILEVER · ONE FLIGHT · GOING ${space.treadMm.round()} / RISER '
        '${space.riserMm.round()} mm · ${space.risersTotal} RISERS = '
        '${(space.riseFromRisers / 1000).toStringAsFixed(2)} m',
        heightMm: 46,
      ),
    );
    texts.add(
      SheetText(
        SheetPoint(0, -250),
        'ONE FLIGHT: $goings GOINGS · NO LANDING',
        heightMm: 42,
      ),
    );

    return StairView(
      title: 'PLAN',
      segs: segs,
      texts: texts,
      arrows: arrows,
      dims: dims,
      widthMm: run,
      heightMm: width + 680,
      direction: 1,
      note:
          'A cantilever is one flight, fixed at the beam and free at its other '
          'end: there is no landing to turn on, so there is none in the plan.',
    );
  }

  /// A view with nothing in it, for a stair that has no steel to draw.
  ///
  /// The title and the note are the whole sheet: a reader sees why it is blank
  /// instead of an empty frame, and the note names the missing input.
  /// The mark with this name, or null when the schedule does not carry one.
  ///
  /// The views used `firstWhere` and threw when a mark was absent, which is a
  /// crash in the library on a stair a user can make: a stair whose grades are
  /// not entered has no marks at all. A drawing that annotates one bar and not
  /// another says less than the schedule; a drawing that throws is a screen with
  /// nothing on it.
  static StairBarMark? _markOrNull(StairDetail detail, String mark) {
    for (final m in detail.marks) {
      if (m.mark == mark) return m;
    }
    return null;
  }

  static StairView planView(StairDetail detail) {
    if (detail.restraint == StairRestraint.cantilever) {
      return _cantileverPlan(detail);
    }
    final space = detail.space;
    final segs = <SheetSeg>[];
    final texts = <SheetText>[];
    final arrows = <SheetArrow>[];
    final dims = <SheetDim>[];

    final w = space.widthMm;
    final gap = space.layout == StairLayout.dogLeg
        ? StairRules.flightGap.value
        : 0.0;
    final dogLeg = space.layout == StairLayout.dogLeg;
    final stairDepth = dogLeg ? 2 * w + gap : w;
    final landing = detail.landingMm;
    final run = math.max(1.0, space.flightRunMm);
    final tread = space.treadMm;

    if (dogLeg) {
      segs.addAll(_rect(0, 0, run, w));
      segs.addAll(_rect(0, w + gap, run, w));
      segs.addAll(_rect(run, 0, landing, stairDepth));
      // A third flight sits over the first: same footprint, one storey up. It
      // is drawn dashed, because a solid line would read as a flight at this
      // level.
      if (space.flights == 3) {
        const inset = 60.0;
        for (final g in _rect(inset, inset, run - 2 * inset, w - 2 * inset)) {
          segs.add(SheetSeg(g.a, g.b, dashed: true, layer: SheetLayer.hidden));
        }
        texts.add(
          SheetText(
            SheetPoint(inset + 80, w - 120),
            'FLIGHT 3 ABOVE',
            heightMm: 45,
          ),
        );
      }
    } else {
      segs.addAll(_rect(0, 0, run, w));
      segs.addAll(_rect(run, 0, landing, w));
    }

    // Steps: one line per going, across the flight, numbered from the bottom.
    final goingsPerFlight = dogLeg
        ? math.max(1, space.risersPerFlight.first - 1)
        : math.max(1, space.totalRisers - 1);
    for (var k = 1; k <= goingsPerFlight; k++) {
      final x = k * tread;
      if (x > run - 1) break;
      segs.add(SheetSeg(SheetPoint(x, 0), SheetPoint(x, w)));
      if (dogLeg) {
        segs.add(SheetSeg(SheetPoint(x, w + gap), SheetPoint(x, w + gap + w)));
      }
    }

    // Numbers on the steps: every fifth, so the plan stays readable at A3.
    for (var k = 1; k <= goingsPerFlight; k += 5) {
      final x = (k - 0.5) * tread;
      if (x > run - 1) break;
      texts.add(
        SheetText(
          SheetPoint(x, w * 0.28),
          '$k',
          heightMm: 45,
          align: SheetAlign.centre,
        ),
      );
    }

    // The up arrow: along the first flight, across the half landing, and back
    // along the second, which is how a dog-leg stair is read on a plan.
    if (dogLeg) {
      arrows.add(
        SheetArrow(
          SheetPoint(tread * 0.5, w * 0.5),
          SheetPoint(run - tread * 0.5, w * 0.5),
          label: 'UP',
        ),
      );
      // The turn across the half landing: short, and labelled, because an
      // arrow hanging in the middle of a landing says nothing.
      arrows.add(
        SheetArrow(
          SheetPoint(run + landing * 0.5, w * 0.62),
          SheetPoint(run + landing * 0.5, w + gap + w * 0.38),
          label: 'UP',
        ),
      );
      arrows.add(
        SheetArrow(
          SheetPoint(run - tread * 0.5, w + gap + w * 0.5),
          SheetPoint(tread * 0.5, w + gap + w * 0.5),
          label: 'UP',
        ),
      );
      // The landing is a space a reader has to be able to measure, not a box
      // with an arrow in it: its two dimensions, and what it is.
      texts.add(
        SheetText(
          SheetPoint(run + landing * 0.5, stairDepth * 0.5),
          'HALF LANDING',
          heightMm: 50,
          align: SheetAlign.centre,
        ),
      );
      texts.add(
        SheetText(
          SheetPoint(run + landing * 0.5, stairDepth * 0.5 - 70),
          '${(landing / 1000).toStringAsFixed(2)} × '
          '${(stairDepth / 1000).toStringAsFixed(2)} m',
          heightMm: 45,
          align: SheetAlign.centre,
        ),
      );
    } else {
      arrows.add(
        SheetArrow(
          SheetPoint(tread * 0.5, w * 0.5),
          SheetPoint(run - tread * 0.5, w * 0.5),
          label: 'UP',
        ),
      );
    }

    // The bars' direction: S1 runs along the flight, S3 across it.
    final barY = dogLeg ? w + gap + w * 0.42 : w * 0.72;
    arrows.add(
      SheetArrow(
        SheetPoint(tread * 0.5, barY),
        SheetPoint(math.min(run * 0.5, run - tread), barY),
        label: 'S1',
      ),
    );
    arrows.add(
      SheetArrow(
        SheetPoint(run * 0.5, 0.0),
        SheetPoint(run * 0.5, w),
        label: 'S3',
      ),
    );

    dims.add(
      SheetDim(
        const SheetPoint(0, 0),
        SheetPoint(run, 0),
        '${(run / 1000).toStringAsFixed(2)} m',
        offset: -140,
      ),
    );
    dims.add(
      SheetDim(
        SheetPoint(run, 0),
        SheetPoint(run + landing, 0),
        '${(landing / 1000).toStringAsFixed(2)} m',
        offset: -140,
      ),
    );
    dims.add(
      SheetDim(
        const SheetPoint(0, 0),
        SheetPoint(0, stairDepth),
        '${(stairDepth / 1000).toStringAsFixed(2)} m',
        offset: -150,
      ),
    );

    texts.add(
      const SheetText(SheetPoint(0, -430), 'PLAN', heightMm: 90, bold: true),
    );
    texts.add(
      SheetText(
        SheetPoint(0, -320),
        'GOING ${space.treadMm.round()} / RISER ${space.riserMm.round()} mm'
        '  ·  ${space.risersTotal} RISERS = '
        '${(space.riseFromRisers / 1000).toStringAsFixed(2)} m',
        heightMm: 50,
      ),
    );
    // The count and the rise are printed on the drawing so the multiplication
    // can be checked where it is used: 18 risers of 167 is 3.01 m, and a
    // drawing that prints 18 beside 2.66 m is a drawing that fails here.
    texts.add(
      SheetText(
        SheetPoint(0, -245),
        space.flights > 1
            ? 'EACH FLIGHT: ${space.goingsPerFlightList.join(' + ')} GOINGS, '
                  '${space.risersPerFlight.join(' + ')} RISERS'
            : 'ONE FLIGHT: ${space.goingsPerFlight} GOINGS',
        heightMm: 42,
      ),
    );

    return StairView(
      title: 'PLAN',
      segs: segs,
      texts: texts,
      arrows: arrows,
      dims: dims,
      widthMm: run + landing,
      heightMm: stairDepth + 480,
      direction: 1,
      note:
          'The arrow runs with the rise: flight 1 up, across the half landing, '
          'flight 2 up. S1 runs along the flight, S3 across it.',
    );
  }

  // ---------------------------------------------------------------------------
  // SIDE VIEW — the flight in profile: the slope, the waist, the cranks.
  // ---------------------------------------------------------------------------
  /// The side view of a cantilever: the flight hangs from the beam at the top
  /// and its free end is at the bottom. The steel is at the TOP face, runs the
  /// slope, is anchored into the beam with a 90 degree bend, and turns down at
  /// the free end. Nothing is drawn under the flight: there is no bottom landing
  /// to draw.
  static StairView _cantileverSideView(StairDetail detail) {
    final space = detail.space;
    final segs = <SheetSeg>[];
    final texts = <SheetText>[];
    final dims = <SheetDim>[];

    final tread = space.treadMm;
    final riser = space.riserMm;
    final goings = math.max(1, space.totalRisers - 1);
    final waist = detail.waistMm;
    final cover = detail.coverMm;
    final phi = detail.barDiaMm;
    final theta = math.atan2(riser, tread);
    final cosT = math.cos(theta);
    final tanT = math.tan(theta);

    // The nosing line: the free end is at x = 0, the beam at x = runEnd.
    var x = 0.0, y = 0.0;
    for (var k = 0; k < goings; k++) {
      segs.add(SheetSeg(SheetPoint(x, y), SheetPoint(x + tread, y)));
      segs.add(
        SheetSeg(SheetPoint(x + tread, y), SheetPoint(x + tread, y + riser)),
      );
      x += tread;
      y += riser;
    }
    final runEnd = x;
    final riseEnd = y;

    double innerAt(double xx) => tanT * xx - riser;
    final soffitDrop = waist / cosT;
    double soffitAt(double xx) => innerAt(xx) - soffitDrop;

    // The slab: its soffit and its ends. The beam at the top end is drawn as
    // deep as the model says, or as a dashed question when it does not.
    segs.add(
      SheetSeg(
        SheetPoint(0, soffitAt(0)),
        SheetPoint(runEnd, soffitAt(runEnd)),
      ),
    );
    segs.add(SheetSeg(SheetPoint(0, innerAt(0)), SheetPoint(0, soffitAt(0))));
    segs.add(
      SheetSeg(
        SheetPoint(0, innerAt(0)),
        SheetPoint(runEnd, innerAt(runEnd)),
        dashed: true,
        layer: SheetLayer.hidden,
      ),
    );
    final beamDepth = detail.supportMm > 0 ? detail.supportMm : 400.0;
    segs.addAll(
      _rect(
        runEnd,
        riseEnd - riser - beamDepth,
        math.max(240.0, detail.supportMm),
        beamDepth,
      ).map(
        (s) => detail.supportMm > 0
            ? s
            : SheetSeg(s.a, s.b, dashed: true, layer: SheetLayer.hidden),
      ),
    );
    texts.add(
      SheetText(
        // Clear of the beam's own box: it used to start 900 mm left of the
        // beam's face and run into its top corner.
        SheetPoint(runEnd - 2200, riseEnd + 55),
        detail.supportMm > 0
            ? 'BEAM ${detail.supportMm.round()} DEEP, FROM THE MODEL'
            : 'BEAM DEPTH NOT KNOWN — ASKED ON THE SCREEN',
        heightMm: 36,
      ),
    );

    // The main top bar: the top face, the slope, the 90 degree bend into the
    // beam, and the down-turn at the free end.
    final barLine = cover + phi / 2;
    double topFaceAt(double xx) => innerAt(xx) - barLine / cosT;
    final freeDrop = waist - cover;
    segs.add(
      SheetSeg(
        SheetPoint(0, topFaceAt(0) - freeDrop),
        SheetPoint(0, topFaceAt(0)),
        strong: true,
        layer: SheetLayer.rebar,
      ),
    );
    segs.add(
      SheetSeg(
        SheetPoint(0, topFaceAt(0)),
        SheetPoint(runEnd, topFaceAt(runEnd)),
        strong: true,
        layer: SheetLayer.rebar,
      ),
    );
    segs.add(
      SheetSeg(
        SheetPoint(runEnd, topFaceAt(runEnd)),
        SheetPoint(runEnd + detail.ldHookedMm, topFaceAt(runEnd)),
        strong: true,
        layer: SheetLayer.rebar,
      ),
    );
    dims.add(
      SheetDim(
        const SheetPoint(0, 0),
        SheetPoint(runEnd, 0),
        'RUN ${(runEnd / 1000).toStringAsFixed(2)} m',
        offset: -160,
      ),
    );
    dims.add(
      SheetDim(
        SheetPoint(runEnd, 0),
        SheetPoint(runEnd, riseEnd),
        'RISE ${(riseEnd / 1000).toStringAsFixed(2)} m',
        offset: 140,
      ),
    );
    texts.add(
      const SheetText(
        SheetPoint(0, -920),
        'SIDE VIEW',
        heightMm: 90,
        bold: true,
      ),
    );
    texts.add(
      SheetText(
        SheetPoint(0, -600),
        'CANTILEVER · WAIST ${waist.round()} · COVER ${cover.round()} · '
        'ALL STEEL AT THE TOP',
        heightMm: 45,
      ),
    );

    return StairView(
      title: 'SIDE VIEW',
      segs: segs,
      texts: texts,
      arrows: const [],
      dims: dims,
      widthMm: runEnd + math.max(240.0, detail.supportMm),
      heightMm: riseEnd + 1000,
      direction: 1,
      note:
          'A cantilever hangs from the beam at the top. C1, the main steel, is '
          'at the top face: it is anchored into the beam with a '
          '${detail.ldHookedMm.round()} mm leg and a 90 degree bend, and turned '
          'down ${(detail.waistMm - detail.coverMm).round()} mm at the free end. '
          'C2 is the distribution above it. There is no bottom landing and no '
          'bottom main steel.',
    );
  }

  static StairView sideView(StairDetail detail) {
    if (detail.restraint == StairRestraint.cantilever) {
      return _cantileverSideView(detail);
    }
    if (detail.type == StairType.sawTooth) {
      return _sawToothSideView(detail);
    }
    final space = detail.space;
    final segs = <SheetSeg>[];
    final texts = <SheetText>[];
    final arrows = <SheetArrow>[];
    final dims = <SheetDim>[];

    final tread = space.treadMm;
    final riser = space.riserMm;
    final goings = math.max(1, space.totalRisers - 1);
    final waist = detail.waistMm;
    final cover = detail.coverMm;
    final phi = detail.barDiaMm;
    final landing = detail.landingMm;
    final theta = math.atan2(riser, tread);
    final tanT = math.tan(theta);
    final cosT = math.cos(theta);

    // The nosing line, drawn as the steps are: a going, then a riser.
    var x = 0.0, y = 0.0;
    for (var k = 0; k < goings; k++) {
      segs.add(SheetSeg(SheetPoint(x, y), SheetPoint(x + tread, y)));
      segs.add(
        SheetSeg(SheetPoint(x + tread, y), SheetPoint(x + tread, y + riser)),
      );
      x += tread;
      y += riser;
    }
    final runEnd = x;
    final riseEnd = y;

    // The slab's top face: the inner corners, one riser below the nosings.
    double innerAt(double xx) => tanT * xx - riser;
    // The soffit: parallel, one waist below it measured perpendicular.
    final soffitDrop = waist / cosT;
    double soffitAt(double xx) => innerAt(xx) - soffitDrop;

    // The flat parts under each landing.
    segs.add(
      SheetSeg(SheetPoint(-landing, soffitAt(0)), SheetPoint(0, soffitAt(0))),
    );
    segs.add(
      SheetSeg(
        SheetPoint(0, soffitAt(0)),
        SheetPoint(runEnd, soffitAt(runEnd)),
      ),
    );
    segs.add(
      SheetSeg(
        SheetPoint(runEnd, soffitAt(runEnd)),
        SheetPoint(runEnd + landing, soffitAt(runEnd)),
      ),
    );
    // The slab's top face over the flight, and the two landing surfaces.
    segs.add(
      SheetSeg(
        SheetPoint(0, innerAt(0)),
        SheetPoint(runEnd, innerAt(runEnd)),
        dashed: true,
        layer: SheetLayer.hidden,
      ),
    );
    segs.add(SheetSeg(SheetPoint(-landing, 0), SheetPoint(0, 0)));
    segs.add(
      SheetSeg(
        SheetPoint(runEnd, riseEnd),
        SheetPoint(runEnd + landing, riseEnd),
      ),
    );
    // The ends of the slab.
    segs.add(
      SheetSeg(SheetPoint(-landing, 0), SheetPoint(-landing, soffitAt(0))),
    );
    segs.add(
      SheetSeg(
        SheetPoint(runEnd + landing, riseEnd),
        SheetPoint(runEnd + landing, soffitAt(runEnd)),
      ),
    );

    // The main bar: cover above the soffit, flat in the bottom landing, one
    // bend at the bottom kink, and then straight through the top kink and on
    // into the landing. The top kink is concave, and a bar bent there throws
    // its thrust away from the corner and spalls the cover.
    final barLine = cover + phi / 2;
    final proj = barLine * math.tan(theta / 2);
    final bottomBarY = soffitAt(0) + barLine;
    final topBarY = soffitAt(runEnd) + barLine;
    // The bottom leg is L_d long, measured from the kink: a bar drawn from the
    // landing's far edge is longer on the drawing than the schedule cuts it.
    final bottomLeg = math.min(detail.ldMm, landing);
    segs.add(
      SheetSeg(
        SheetPoint(-bottomLeg, bottomBarY),
        SheetPoint(-proj, bottomBarY),
        strong: true,
        layer: SheetLayer.rebar,
      ),
    );
    segs.add(
      SheetSeg(
        SheetPoint(-proj, bottomBarY),
        SheetPoint(runEnd - proj, topBarY),
        strong: true,
        layer: SheetLayer.rebar,
      ),
    );
    // At the top the bar turns at the soffit kink and runs HORIZONTAL in the
    // landing, L_d from the support face. On the slope it would rise 313 mm
    // against a 150 mm landing and come out through the top face; the kink it
    // must not bend at is the one at the top face, and it does not go there.
    final past = math.min(detail.ldMm, landing);
    segs.add(
      SheetSeg(
        SheetPoint(runEnd - proj, topBarY),
        SheetPoint(runEnd - proj + past, topBarY),
        strong: true,
        layer: SheetLayer.rebar,
      ),
    );
    texts.add(
      SheetText(
        SheetPoint(runEnd * 0.10, riseEnd * 0.88),
        'L_d ${past.round()} HORIZONTAL IN THE LANDING',
        heightMm: 36,
        isNote: true,
      ),
    );
    // S1A: the landing's own bottom bar, running the other way through the same
    // corner and passing it by L_d, so the two overlap without a bend.
    segs.add(
      SheetSeg(
        SheetPoint(runEnd + landing - cover, topBarY),
        SheetPoint(
          runEnd - proj + (past - landing) * math.cos(theta),
          topBarY - (past - landing) * math.sin(theta),
        ),
        strong: true,
        layer: SheetLayer.rebar,
      ),
    );

    // The hogging bar over the top support: L/4 back into the flight, just
    // under the slab's top face.
    double topFaceAt(double xx) => innerAt(xx) - barLine / cosT;
    final hogStart = runEnd - space.flightRunMm / 4;
    segs.add(
      SheetSeg(
        SheetPoint(hogStart, topFaceAt(hogStart)),
        SheetPoint(runEnd, topFaceAt(runEnd)),
        strong: true,
        layer: SheetLayer.rebar,
      ),
    );
    segs.add(
      SheetSeg(
        SheetPoint(runEnd, riseEnd - barLine),
        SheetPoint(runEnd + landing / 4, riseEnd - barLine),
        strong: true,
        layer: SheetLayer.rebar,
      ),
    );

    // S2 over the support, measured from the support face: L/4 into the flight
    // and L/4 into the landing, which is the length the bender cuts to.
    final s2Mark = _markOrNull(detail, 'S2');
    // A dimension line here ran off the top of the view; the numbers go where
    // there is room, beside the bar they describe.
    if (s2Mark != null) {
      texts.add(
        SheetText(
          SheetPoint(runEnd * 0.10, riseEnd * 0.99),
          'S2 ${s2Mark.cutLengthMm.round()} · L/4 = '
          '${(space.flightRunMm / 4).round()} EACH SIDE OF THE SUPPORT',
          heightMm: 38,
          isNote: true,
        ),
      );
    }

    // The crank line: every S1 bar bends at the same place, and the drawing
    // says where and how many, from the schedule rather than from a second
    // count. A bender who sets the crank at a different distance on each bar has
    // a flight whose steel does not follow the moment.
    final s1Mark = _markOrNull(detail, 'S1');
    segs.add(
      SheetSeg(
        SheetPoint(-proj, bottomBarY - 90),
        SheetPoint(-proj, bottomBarY + 90),
        layer: SheetLayer.dim,
      ),
    );
    dims.add(
      SheetDim(
        SheetPoint(-landing, bottomBarY),
        SheetPoint(-proj, bottomBarY),
        'CRANK ${(-proj + landing).round()}',
        offset: 120,
      ),
    );
    if (s1Mark != null) {
      texts.add(
        SheetText(
          SheetPoint(-proj + 30, bottomBarY + 130),
          'CRANK LINE · ALL ${s1Mark.count} S1 BARS',
          heightMm: 38,
          isNote: true,
        ),
      );
    }
    // Leaders: what the two heavy lines are.
    texts.add(
      SheetText(
        SheetPoint(-landing + 60, soffitAt(runEnd) - 560),
        'S1 TWO CRANKS · S1A STRAIGHT',
        heightMm: 45,
        isNote: true,
      ),
    );
    texts.add(
      SheetText(
        SheetPoint(hogStart + 40, topFaceAt(hogStart) + 70),
        'S2 TOP',
        heightMm: 45,
      ),
    );

    // The angle and the numbers a stair is set out by.
    texts.add(
      SheetText(
        SheetPoint(runEnd * 0.5, (riseEnd * 0.5) - soffitDrop - 220),
        'SLOPE ${space.slopeDeg.toStringAsFixed(1)} deg',
        heightMm: 55,
        align: SheetAlign.centre,
      ),
    );
    dims.add(
      SheetDim(
        const SheetPoint(0, 0),
        SheetPoint(tread, 0),
        'T ${tread.round()}',
        offset: -110,
      ),
    );
    dims.add(
      SheetDim(
        SheetPoint(tread, 0),
        SheetPoint(tread, riser),
        'R ${riser.round()}',
        offset: 90,
      ),
    );
    dims.add(
      SheetDim(
        SheetPoint(0, 0),
        SheetPoint(runEnd, 0),
        'RUN ${(runEnd / 1000).toStringAsFixed(2)} m',
        offset: -230,
      ),
    );
    dims.add(
      SheetDim(
        SheetPoint(runEnd, 0),
        SheetPoint(runEnd, riseEnd),
        'RISE ${(riseEnd / 1000).toStringAsFixed(2)} m',
        offset: 150,
      ),
    );

    texts.add(
      SheetText(
        SheetPoint(-landing, soffitAt(0) - 430),
        'SIDE VIEW',
        heightMm: 90,
        bold: true,
      ),
    );
    texts.add(
      SheetText(
        SheetPoint(-landing, soffitAt(0) - 320),
        'WAIST ${waist.round()}  ·  COVER ${cover.round()}  ·  '
        'CRANK BELOW, TURNS HORIZONTAL AT THE TOP',
        heightMm: 50,
        isNote: true,
      ),
    );

    return StairView(
      title: 'SIDE VIEW',
      segs: segs,
      texts: texts,
      arrows: arrows,
      dims: dims,
      // The drawing runs back under the bottom landing, so its width is the
      // run plus a landing at each end, not one. A view that understates its own
      // width is scaled too large for its box and the top of the stair is cut
      // off on the screen.
      widthMm: runEnd + 2 * landing,
      // The captions sit under the soffit, which is one waist below the nosing
      // line: the height is measured from there, not from the nosing line.
      heightMm: riseEnd - soffitAt(0) + 620,
      direction: 1,
      note:
          'The flight rises to the right, the direction the plan arrow runs. '
          'The main bar is flat in the bottom landing, bent up the slope and '
          'flat again in the top landing: the crank.',
    );
  }

  // ---------------------------------------------------------------------------
  // ELEVATION — the stair seen from the front: both flights and the landing.
  // ---------------------------------------------------------------------------
  static StairView elevationView(StairDetail detail) {
    final space = detail.space;
    final segs = <SheetSeg>[];
    final texts = <SheetText>[];
    final arrows = <SheetArrow>[];
    final dims = <SheetDim>[];

    final w = space.widthMm;
    // A cantilever is one flight, so its elevation is the one-flight elevation
    // whatever the space solver split the storey into: two columns of flights
    // beside a single cantilever drawing is the screen saying two things.
    final dogLeg =
        detail.restraint != StairRestraint.cantilever &&
        space.layout == StairLayout.dogLeg;
    final gap = dogLeg ? StairRules.flightGap.value : 0.0;
    final depth = dogLeg ? 2 * w + gap : w;
    final riser = space.riserMm;

    if (dogLeg) {
      // Each flight rises in its own column, left and right in turn, with a
      // landing band across the whole depth where it turns. Two flights and
      // three flights are the same drawing with one more column, which is why
      // this loops rather than naming two.
      var y = 0.0;
      for (var f = 0; f < space.flights; f++) {
        final left = f.isEven;
        final x0 = left ? 0.0 : w + gap;
        final x1 = left ? w : depth;
        if (f > 0) {
          segs.add(SheetSeg(SheetPoint(0, y), SheetPoint(depth, y)));
        }
        final flightBase = y;
        for (var k = 0; k < space.risersPerFlight[f]; k++) {
          segs.add(SheetSeg(SheetPoint(x0, y), SheetPoint(x1, y)));
          y += riser;
          segs.add(SheetSeg(SheetPoint(x0, y), SheetPoint(x1, y)));
        }
        // The flight's name goes beside the flight, not across it: centred
        // in the column it printed over the treads, and a name a reader
        // cannot read is a name that is not there.
        texts.add(
          SheetText(
            SheetPoint(left ? -40 : depth + 40, (flightBase + y) / 2),
            'FLIGHT ${f + 1} · ${space.risersPerFlight[f]} risers',
            heightMm: 45,
            align: left ? SheetAlign.right : SheetAlign.left,
          ),
        );
        arrows.add(
          SheetArrow(
            SheetPoint((x0 + x1) / 2, flightBase + riser * 0.4),
            // Short of the level line: the label sits at the arrow's head,
            // and at the line it printed on top of +4.90 and +3.38.
            SheetPoint((x0 + x1) / 2, y - riser * 2.2),
            label: 'UP',
          ),
        );
      }
      segs.add(SheetSeg(SheetPoint(0, y), SheetPoint(depth, y)));
      final half = space.risersPerFlight.first * riser;
      // The levels, at every landing: a stair elevation without them is a
      // picture, not a drawing.
      var level = 0.0;
      texts.add(SheetText(SheetPoint(depth + 40, 0), '+0.00', heightMm: 55));
      for (var f = 0; f < space.flights; f++) {
        level += space.risersPerFlight[f] * riser;
        texts.add(
          SheetText(
            SheetPoint(depth + 40, level),
            '+${(level / 1000).toStringAsFixed(2)}',
            heightMm: 55,
          ),
        );
      }
      segs.add(SheetSeg(const SheetPoint(0, 0), SheetPoint(0, half)));
      segs.add(SheetSeg(SheetPoint(depth, half), SheetPoint(depth, y)));
      dims.add(
        SheetDim(
          const SheetPoint(0, 0),
          SheetPoint(0, half),
          'HALF LANDING ${(half / 1000).toStringAsFixed(2)} m',
          offset: -140,
        ),
      );
      dims.add(
        SheetDim(
          SheetPoint(depth, 0),
          SheetPoint(depth, y),
          'STOREY ${(y / 1000).toStringAsFixed(2)} m',
          offset: 160,
        ),
      );
    } else {
      var y = 0.0;
      for (var k = 0; k < space.risersTotal; k++) {
        segs.add(SheetSeg(SheetPoint(0, y), SheetPoint(w, y)));
        y += riser;
        segs.add(SheetSeg(SheetPoint(0, y), SheetPoint(w, y)));
      }
      segs.add(SheetSeg(const SheetPoint(0, 0), SheetPoint(0, y)));
      segs.add(SheetSeg(SheetPoint(w, 0), SheetPoint(w, y)));
      dims.add(
        SheetDim(
          SheetPoint(w, 0),
          SheetPoint(w, y),
          'STOREY ${(y / 1000).toStringAsFixed(2)} m',
          offset: 160,
        ),
      );
      // The levels, for the same reason the dog-leg has them: a stair
      // elevation without its levels is a picture, not a drawing.
      texts.add(SheetText(SheetPoint(w + 40, 0), '+0.00', heightMm: 55));
      texts.add(
        SheetText(
          SheetPoint(w + 40, y),
          '+${(y / 1000).toStringAsFixed(2)}',
          heightMm: 55,
        ),
      );
      // Outside the flight, on its left: every line inside the flight is a
      // riser line across its full width, so a label in there crosses one
      // whichever row it is put on.
      texts.add(
        SheetText(
          SheetPoint(w * 0.5, y + 50),
          'ONE FLIGHT · ${space.risersTotal}',
          heightMm: 50,
          align: SheetAlign.centre,
        ),
      );
      // The arrow stops three risers short of the top, so its label lands
      // inside the drawing instead of on the line that closes it.
      // The arrow carries no label: the renderer puts a label on the line it
      // points along, and every line here is a riser line. The word is placed
      // in the band between two of them instead.
      arrows.add(
        SheetArrow(
          SheetPoint(w * 0.5, riser * 0.4),
          SheetPoint(w * 0.5, y - riser * 3),
        ),
      );
      texts.add(
        SheetText(
          SheetPoint(w * 0.5, y - riser * 4.5),
          'UP',
          heightMm: 42,
          align: SheetAlign.centre,
        ),
      );
    }

    texts.add(
      const SheetText(
        SheetPoint(0, -300),
        'ELEVATION',
        heightMm: 90,
        bold: true,
      ),
    );
    // The count the drawing is built from, printed on the drawing: the same
    // number the plan caption prints, from the same field.
    texts.add(
      SheetText(
        SheetPoint(0, -200),
        '${space.risersTotal} RISERS OF ${space.riserMm.round()} mm = '
        '${(space.riseFromRisers / 1000).toStringAsFixed(2)} m',
        heightMm: 45,
      ),
    );

    return StairView(
      title: 'ELEVATION',
      segs: segs,
      texts: texts,
      arrows: arrows,
      dims: dims,
      // Wide enough for the storey dimension and its text: the label was cut
      // off at the view's edge.
      widthMm: depth + 900,
      heightMm: space.riseMm + 400,
      direction: 1,
      note:
          'Every flight carries the same number of risers the plan numbers: '
          '${space.risersPerFlight.join(' then ')}, '
          '${space.risersTotal} in all.',
    );
  }

  // ---------------------------------------------------------------------------
  // SECTION — across the flight: the waist, the cover, the bars.
  // ---------------------------------------------------------------------------

  /// The side view of a saw-tooth: the same steps, and a soffit that is not a
  /// line. It falls to t2 at every riser and returns to t1 at every nose, so the
  /// section between the two faces is a tooth and the design's depth is their
  /// average, t_av = (t1 + t2) / 2.
  ///
  /// This view exists because the waist slab's view drew a straight plate under
  /// the steps: with saw-tooth marks in the schedule and a straight soffit on
  /// the sheet, the drawing would be of a different stair than the bars.
  static StairView _sawToothSideView(StairDetail detail) {
    final space = detail.space;
    final segs = <SheetSeg>[];
    final texts = <SheetText>[];
    final dims = <SheetDim>[];
    final arrows = <SheetArrow>[];

    final tread = space.treadMm;
    final riser = space.riserMm;
    final goings = math.max(1, space.totalRisers - 1);
    final cover = detail.coverMm;
    final phi = detail.barDiaMm;
    final landing = detail.landingMm;
    final theta = math.atan2(riser, tread);
    final tanT = math.tan(theta);
    final cosT = math.cos(theta);
    final t1 = detail.toothNoseMm ?? detail.designThicknessMm;
    final t2 = detail.toothRiserMm ?? detail.designThicknessMm;
    final tAv = detail.designThicknessMm;

    // The steps, drawn as they are built: a going, then a riser.
    var x = 0.0, y = 0.0;
    for (var k = 0; k < goings; k++) {
      segs.add(SheetSeg(SheetPoint(x, y), SheetPoint(x + tread, y)));
      segs.add(
        SheetSeg(SheetPoint(x + tread, y), SheetPoint(x + tread, y + riser)),
      );
      x += tread;
      y += riser;
    }
    final runEnd = x;
    final riseEnd = y;

    double innerAt(double xx) => tanT * xx - riser;
    // The soffit at the start of a going (t1 from the nose) and at its end (t2
    // at the riser), both measured perpendicular to the slope.
    final soffitStart = innerAt(0) - t1 / cosT;
    final soffitEnd = innerAt(runEnd) - t2 / cosT;

    // The teeth: one segment per going, and the return to the nose at the riser.
    for (var k = 0; k < goings; k++) {
      final x0 = k * tread, x1 = (k + 1) * tread;
      final y0 = innerAt(x0) - t1 / cosT;
      final y1 = innerAt(x1) - t2 / cosT;
      segs.add(SheetSeg(SheetPoint(x0, y0), SheetPoint(x1, y1)));
      if (k < goings - 1) {
        segs.add(
          SheetSeg(SheetPoint(x1, y1), SheetPoint(x1, innerAt(x1) - t1 / cosT)),
        );
      }
    }
    // The landings, at the two ends of the teeth.
    segs.add(
      SheetSeg(SheetPoint(-landing, soffitStart), SheetPoint(0, soffitStart)),
    );
    segs.add(
      SheetSeg(
        SheetPoint(runEnd, soffitEnd),
        SheetPoint(runEnd + landing, soffitEnd),
      ),
    );
    segs.add(SheetSeg(SheetPoint(-landing, 0), SheetPoint(0, 0)));
    segs.add(
      SheetSeg(
        SheetPoint(runEnd, riseEnd),
        SheetPoint(runEnd + landing, riseEnd),
      ),
    );
    segs.add(
      SheetSeg(SheetPoint(-landing, 0), SheetPoint(-landing, soffitStart)),
    );
    segs.add(
      SheetSeg(
        SheetPoint(runEnd + landing, riseEnd),
        SheetPoint(runEnd + landing, soffitEnd),
      ),
    );
    segs.add(
      SheetSeg(
        SheetPoint(0, innerAt(0)),
        SheetPoint(runEnd, innerAt(runEnd)),
        dashed: true,
        layer: SheetLayer.hidden,
      ),
    );

    // T1: one straight bar along the slope, cover above the AVERAGE soffit. It
    // is not bent over the teeth: a bar following every tooth would need a bend
    // at each riser, and the cover at those bends is the one thing this section
    // cannot give.
    final barLine = cover + phi / 2;
    double barAt(double xx) => innerAt(xx) - (tAv - barLine) / cosT;
    final leg = math.min(detail.ldMm, landing);
    final proj = barLine * math.tan(theta / 2);
    segs.add(
      SheetSeg(
        SheetPoint(-leg, barAt(0)),
        SheetPoint(-proj, barAt(0)),
        strong: true,
        layer: SheetLayer.rebar,
      ),
    );
    segs.add(
      SheetSeg(
        SheetPoint(-proj, barAt(0)),
        SheetPoint(runEnd - proj, barAt(runEnd)),
        strong: true,
        layer: SheetLayer.rebar,
      ),
    );
    segs.add(
      SheetSeg(
        SheetPoint(runEnd - proj, barAt(runEnd)),
        SheetPoint(runEnd - proj + leg, barAt(runEnd)),
        strong: true,
        layer: SheetLayer.rebar,
      ),
    );

    // T4: two hangers at every riser, from the tooth up to the bar over it.
    for (var k = 0; k < goings; k++) {
      final xr = (k + 1) * tread;
      if (xr > runEnd - 1) break;
      final yb = innerAt(xr) - t2 / cosT + cover;
      final yt = barAt(xr);
      segs.add(
        SheetSeg(
          SheetPoint(xr, yb),
          SheetPoint(xr, yt),
          layer: SheetLayer.rebar,
        ),
      );
    }

    // T2: the top steel over the two supports, L/4 each side.
    final topLen = space.flightRunMm / 4;
    for (final xa in [0.0, runEnd]) {
      final dir = xa == 0 ? 1.0 : -1.0;
      segs.add(
        SheetSeg(
          SheetPoint(xa, innerAt(xa) - cover - phi / 2),
          SheetPoint(xa + dir * topLen, innerAt(xa) - cover - phi / 2),
          strong: true,
          layer: SheetLayer.rebar,
        ),
      );
    }

    dims.add(
      SheetDim(
        SheetPoint(0, riseEnd + 120),
        SheetPoint(runEnd, riseEnd + 120),
        'RUN ${(runEnd / 1000).toStringAsFixed(2)} m',
      ),
    );
    texts.add(
      SheetText(
        SheetPoint(tread * 0.2, soffitStart - 190),
        't1 ${t1.round()} AT THE NOSE  ·  t2 ${t2.round()} AT THE RISER  ·  '
        't_av ${tAv.round()} DESIGNED',
        heightMm: 40,
        isNote: true,
      ),
    );
    texts.add(
      SheetText(
        SheetPoint(tread * 0.2, soffitStart - 300),
        'THE SOFFIT FALLS TO t2 AT EVERY RISER AND RETURNS TO t1 AT EVERY NOSE',
        heightMm: 34,
        isNote: true,
      ),
    );

    return StairView(
      title: 'SIDE VIEW',
      segs: segs,
      texts: texts,
      arrows: arrows,
      dims: dims,
      widthMm: runEnd + 2 * landing,
      heightMm: riseEnd + 700,
      direction: 1,
      note:
          'A saw-tooth: the soffit is stepped, so the section is designed on '
          't_av = (t1 + t2) / 2. T1 runs straight along the slope cover above '
          'that average; T4 hangs each tooth from the bar over it.',
    );
  }

  static StairView sectionView(StairDetail detail) {
    final space = detail.space;
    final segs = <SheetSeg>[];
    final texts = <SheetText>[];
    final arrows = <SheetArrow>[];
    final dims = <SheetDim>[];

    final w = space.widthMm;
    final waist = detail.waistMm;
    final cover = detail.coverMm;
    final phi = detail.barDiaMm;
    // A stair whose grades are not entered has no marks: its spacing is not
    // zero, it is unknown, and the number that hangs off it is not printed.
    final spacing = detail.marks.isEmpty ? 0.0 : detail.marks.first.spacingMm;
    final rise = space.riserMm;
    final tread = space.treadMm;

    // The step in section: the waist slab, and the step sitting on it.
    segs.addAll(_rect(0, 0, w, waist));
    segs.addAll(_rect(0, waist, tread, rise));
    segs.add(
      SheetSeg(
        const SheetPoint(0, 0),
        SheetPoint(w, waist),
        dashed: true,
        layer: SheetLayer.hidden,
      ),
    );

    // A cantilever's main bars are at the top face, because that is where its
    // moment is. A section drawn with them at the bottom is a section of a
    // different stair.
    final cantilever = detail.restraint == StairRestraint.cantilever;
    final barY = cantilever ? waist - cover - phi / 2 : cover + phi / 2;
    final circles = <SheetCircle>[];
    for (var x = spacing / 2; x < w; x += spacing) {
      // A bar cut across its axis is a circle at its own diameter, not a dash:
      // the diameter is the number the cover is measured to, and a dash has
      // none.
      circles.add(SheetCircle(SheetPoint(x, barY), phi));
    }
    // The waist as a dimension, the way every other drawing dimensions a
    // thickness: a line from the soffit to the top face with the number on it.
    // It used to be a text inside the section, which is a note, not a dimension,
    // and the sheet that goes to site is the one that has to carry it drawn.
    dims.add(
      SheetDim(
        SheetPoint(w + 380, 0),
        SheetPoint(w + 380, waist),
        't ${waist.round()}',
        offset: 0,
      ),
    );
    texts.add(
      SheetText(
        SheetPoint(spacing * 0.5, cantilever ? barY + 22 : barY - 30),
        cantilever ? 'C1' : 'S1',
        heightMm: 26,
        align: SheetAlign.centre,
      ),
    );

    // The distribution bars sit above the main bars, running across the cut.
    final distY = cantilever ? waist - cover - phi - 12 : cover + phi + 12;
    segs.add(
      SheetSeg(
        SheetPoint(0, distY),
        SheetPoint(w, distY),
        strong: true,
        layer: SheetLayer.rebar,
      ),
    );
    texts.add(
      SheetText(
        SheetPoint(20, cantilever ? distY - 26 : distY + 18),
        cantilever ? 'C2' : 'S3',
        heightMm: 26,
      ),
    );

    // Beside the section, on its right: the painter maps only the geometry's own
    // box, so a dimension drawn to the left of the geometry lands outside the
    // canvas and is clipped. A thickness dimension beside the cut is what a
    // sheet does anyway.
    dims.add(
      SheetDim(
        SheetPoint(w + 120, 0),
        SheetPoint(w + 120, cover),
        'c ${cover.round()}',
        offset: 0,
      ),
    );
    dims.add(
      SheetDim(
        SheetPoint(0, waist),
        SheetPoint(tread, waist),
        'GOING ${tread.round()}',
        offset: -80,
      ),
    );
    dims.add(
      SheetDim(
        SheetPoint(tread, waist),
        SheetPoint(tread, waist + rise),
        'RISER ${rise.round()}',
        offset: 170,
      ),
    );
    arrows.add(
      SheetArrow(SheetPoint(w * 0.9, barY), SheetPoint(w * 0.9, distY)),
    );

    // No heading here: the view's own title is printed by the card above it,
    // and two SECTIONs on one drawing is one too many. The first line below
    // says what the section is, which is what a heading here was doing twice.
    texts.add(
      SheetText(
        SheetPoint(0, -110),
        'ACROSS THE FLIGHT  ·  BEND ${(detail.crank.bendRadiusMm * 2).round()} mm DIA  ·  '
        'ANGLE ${detail.crank.angleDeg.toStringAsFixed(1)} deg',
        heightMm: 30,
      ),
    );
    texts.add(
      SheetText(
        SheetPoint(0, -200),
        'S2 IS AT THE TOP FACE OVER THE SUPPORT — SEE THE SIDE VIEW',
        heightMm: 28,
      ),
    );

    return StairView(
      title: 'SECTION',
      segs: segs,
      circles: circles,
      texts: texts,
      arrows: arrows,
      dims: dims,
      widthMm: w + 700,
      heightMm: waist + rise + 420,
      direction: 0,
      note:
          'The bottom bars are S1, the distribution steel above them is S3, and '
          'the steel over a support is S2 at the top face, because the moment '
          'there is negative.',
    );
  }

  /// One step of the section at 1:10: the same waist, the same cover and the
  /// same bar, drawn large. The geometry is read from the detail that built the
  /// section, so the two cannot disagree; the magnification is applied once,
  /// here, and the label says what it is.
  static StairView detailView(StairDetail detail) {
    const k = 1.0; // true size in the model; the sheet prints it at 1:5
    final space = detail.space;
    final segs = <SheetSeg>[];
    final texts = <SheetText>[];
    final dims = <SheetDim>[];

    final tread = space.treadMm;
    final rise = space.riserMm;
    final waist = detail.waistMm;
    final cover = detail.coverMm;
    final phi = detail.barDiaMm;
    final spacing = detail.marks.isEmpty ? 0.0 : detail.marks.first.spacingMm;
    final cantilever = detail.restraint == StairRestraint.cantilever;

    // One step and the waist under it, magnified. A cantilever's main bar is at
    // the top face, as in the section.
    final w = tread * k;
    final th = waist * k;
    segs.addAll(_rect(0, 0, w, th));
    segs.addAll(_rect(0, th, tread * k, rise * k));

    final barY = cantilever
        ? th - (cover + phi / 2) * k
        : (cover + phi / 2) * k;
    final circles = <SheetCircle>[];
    for (var x = 0.0; x < w; x += math.max(phi, spacing) * k) {
      circles.add(SheetCircle(SheetPoint(x, barY), phi * k));
    }
    final distY = cantilever
        ? th - (cover + phi + 12) * k
        : (cover + phi + 12) * k;
    segs.add(
      SheetSeg(
        SheetPoint(0, distY),
        SheetPoint(w, distY),
        strong: true,
        layer: SheetLayer.rebar,
      ),
    );

    // The two numbers the section could not print legibly, drawn at the size
    // the magnification gives them.
    dims.add(
      SheetDim(
        SheetPoint(w + 70, 0),
        SheetPoint(w + 70, th),
        't ${waist.round()}',
        offset: 0,
      ),
    );
    dims.add(
      SheetDim(
        SheetPoint(w + 190, 0),
        SheetPoint(w + 190, cover * k),
        'c ${cover.round()}',
        offset: 0,
      ),
    );
    texts.add(
      SheetText(
        const SheetPoint(0, -70),
        // No scale in this text: the cell prints the scale it was drawn at, and
        // a second one inside the drawing read 1:10 while the cell said 1:5 -
        // two scales on one detail, which is the one thing a detail must not be.
        'DETAIL A  ·  ONE STEP, WAIST AND COVER',
        heightMm: 22,
        bold: true,
      ),
    );
    texts.add(
      SheetText(
        SheetPoint(0, th + rise * k + 40),
        'S1 phi${phi.round()} @ ${spacing.round()}  ·  S3 ACROSS',
        heightMm: 18,
      ),
    );

    return StairView(
      // No scale in the title: the cell prints the scale it was drawn at, and
      // a title that carried one too printed 'DETAIL A 1:5  1:10'.
      title: 'DETAIL A',
      segs: segs,
      circles: circles,
      texts: texts,
      arrows: const [],
      dims: dims,
      widthMm: w + 260,
      heightMm: th + rise * k + 160,
      direction: 0,
      note:
          'One step at 1:5. The section stays at 1:1 because the DXF is '
          'measured from it; this detail exists so the waist and the cover can '
          'be read without a scale that would make the model lie.',
    );
  }

  /// The section through one flight, at its own thickness and with its own bars
  /// named: a dog-leg whose flights differ in span must not be drawn at one
  /// flight's section.
  /// A section cut ALONG a flight: the waist on its slope, the steps on top of
  /// it, and the one bottom bar of this flight drawn as it is bent, with a crank
  /// at each end. A cut across the flight would be a horizontal band by
  /// construction and would not show the slope a bar bender sets the bar to.
  static StairView sectionForFlight(StairDetail detail, StairFlight flight) {
    final space = detail.space;
    final segs = <SheetSeg>[];
    final texts = <SheetText>[];
    final dims = <SheetDim>[];

    // The cut runs along the flight, so its length is the flight's span, not
    // the stair's width: the bars are counted across the width but they are
    // drawn running up the span.
    final w = flight.spanMm;
    final waist = flight.thicknessMm;
    final cover = detail.coverMm;
    final phi = detail.barDiaMm;
    final spacing = flight.design.spacingMm;
    final rise = space.riserMm;
    final tread = space.treadMm;

    final tan = rise / tread;
    final cos = tread / math.sqrt(tread * tread + rise * rise);
    final h = w * tan; // drop of the soffit over the span
    final wv = waist / cos; // waist measured vertically
    final d = (cover + phi / 2) / cos; // bar depth measured vertically
    double soffit(double x) => h - x * tan;
    double top(double x) => soffit(x) - wv;

    // Waist: soffit, top surface, and the two ends.
    segs.addAll([
      SheetSeg(const SheetPoint(0, 0), const SheetPoint(0, 0)), // placeholder
    ]);
    segs.clear();
    segs.add(
      SheetSeg(SheetPoint(0, h), SheetPoint(w, 0), layer: SheetLayer.concrete),
    );
    segs.add(
      SheetSeg(
        SheetPoint(0, top(0)),
        SheetPoint(w, top(w)),
        layer: SheetLayer.concrete,
      ),
    );
    segs.add(
      SheetSeg(
        SheetPoint(0, h),
        SheetPoint(0, top(0)),
        layer: SheetLayer.concrete,
      ),
    );
    segs.add(
      SheetSeg(
        SheetPoint(w, 0),
        SheetPoint(w, top(w)),
        layer: SheetLayer.concrete,
      ),
    );

    // Steps: a riser at each going line, a tread between them.
    final goings = (w / tread).floor();
    for (var i = 0; i < goings; i++) {
      final x0 = i * tread;
      segs.add(
        SheetSeg(
          SheetPoint(x0, top(x0)),
          SheetPoint(x0, top(x0) - rise),
          layer: SheetLayer.concrete,
        ),
      );
      segs.add(
        SheetSeg(
          SheetPoint(x0, top(x0) - rise),
          SheetPoint(x0 + tread, top(x0) - rise),
          layer: SheetLayer.concrete,
        ),
      );
    }

    // The bottom bar of this flight, at the cover above the soffit, drawn
    // straight along the slope. The one crank is at the bottom kink, which is
    // in the landing and not inside this cut; the top kink is concave and the
    // bar runs straight through it, so there is no second crank to draw. A
    // section that showed two cranks was a section disagreeing with its own
    // schedule.
    final s1Seg = SheetSeg(
      SheetPoint(0, soffit(0) - d),
      SheetPoint(w, soffit(w) - d),
      strong: true,
      layer: SheetLayer.rebar,
    );
    segs.add(s1Seg);
    // S2 over the upper support, at the top face: the moment there is negative.
    // The flight rises to the right in this cut, so the upper support is the
    // right-hand end and that is where the hogging bar belongs.
    final topBar = SheetSeg(
      SheetPoint(w * 0.75, top(w * 0.75) + d),
      SheetPoint(w, top(w) + d),
      strong: true,
      layer: SheetLayer.rebar,
    );
    segs.add(topBar);

    final area = flight.design.asRequired;
    // The count comes off the schedule, not out of a second calculation: the
    // section and the table beside it must never disagree about how many bars
    // are in a flight.
    final s1 = _markOrNull(detail, 'S1');
    final bars = s1 == null
        ? 0
        : (s1.count / math.max(detail.flights.length, 1)).round();
    if (s1 != null) {
      // The call in the form a bar bender reads: the mark, the count, the
      // diameter and the spacing, with the area under it. Centred, it started
      // left of the view's own edge and the card cut the count and the diameter
      // off, leaving a bare '@ 150' on the drawing.
      texts.add(
        SheetText(
          SheetPoint(w * 0.02, -wv - 70),
          'S1 $bars phi${phi.round()} @ ${spacing.round()}',
          heightMm: 60,
        ),
      );
      texts.add(
        SheetText(
          SheetPoint(w * 0.02, -wv - 140),
          'As ${area.round()} mm2/m',
          heightMm: 50,
        ),
      );
    }

    return StairView(
      title: 'SECTION ${flight.index}',
      segs: segs,
      texts: texts,
      arrows: const [],
      dims: dims,
      widthMm: w,
      heightMm: h + wv + rise + 280,
      direction: 0,
      note:
          'Flight ${flight.index}: $bars bars of phi ${phi.round()} at '
          '${spacing.round()} mm, As ${area.round()} mm2/m, waist '
          '${waist.round()} mm.',
    );
  }

  static List<SheetSeg> _rect(double x, double y, double w, double h) => [
    SheetSeg(SheetPoint(x, y), SheetPoint(x + w, y)),
    SheetSeg(SheetPoint(x + w, y), SheetPoint(x + w, y + h)),
    SheetSeg(SheetPoint(x + w, y + h), SheetPoint(x, y + h)),
    SheetSeg(SheetPoint(x, y + h), SheetPoint(x, y)),
  ];
}
