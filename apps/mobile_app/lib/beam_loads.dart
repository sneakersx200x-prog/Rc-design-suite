import 'dart:math' as math;

import 'beam_design.dart';
import 'seismic_engine.dart';
import 'beam_patterns.dart';
import 'cover_inputs.dart';
import 'app_state.dart';
import 'building_model.dart';
import 'flange_width.dart';
import 'continuous_beam.dart';
import 'torsion_engine.dart';

// The slab load a beam carries, by his Beams sheet's own method.
//
// A two-way panel does not hand the beam its full tributary width: his sheet
// reduces it to two equivalent uniform loads, one that reproduces the panel's
// moment on the beam (Beams column P) and a lower one that reproduces its
// shear (column Q). Both are transcribed from Beams P8 and Q8 of build357,
// with the one-way branch and the r = L/S ratio, and nothing here is
// substituted for them.
//
// For a panel of short side S, long side L, factored load w:
//   beam along the short side:  P = MAX(wS/3,  wL/2/(1+r^4))
//                               Q = MAX(wS/4,  wL/2/(1+r^4))
//   beam along the long side:   P = MAX(wS/6(3-(S/L)^2), wS/2 r^4/(1+r^4))
//                               Q = MAX(wS/4(2-S/L),      wS/2 r^4/(1+r^4))
//   one-way panel (L/S >= 2): the beam along the span carries nothing, the
//   beam across it carries wS/2.
//
// Checked against his own numbers: a Y line with panels 5.0 x 6.0 at
// w = 12.853 kN/m2 gives 24.69 kN/m per panel, 49.39 kN/m for the two, which
// is the 49.39 his sheet prints for Y2.

class BeamLineLoads {
  const BeamLineLoads({
    required this.momentKNm,
    required this.shearKNm,
    required this.fromPanels,
  });
  final List<double> momentKNm;
  final List<double> shearKNm;
  final bool fromPanels;
}

double _pForPanel(double w, double s, double l, bool beamAlongShort) {
  final r = l / s;
  final r4 = math.pow(r, 4).toDouble();
  if (beamAlongShort) {
    return math.max(w * s / 3, w * l / 2 / (1 + r4));
  }
  return math.max(
    w * s / 6 * (3 - math.pow(s / l, 2).toDouble()),
    w * s / 2 * r4 / (1 + r4),
  );
}

double _qForPanel(double w, double s, double l, bool beamAlongShort) {
  final r = l / s;
  final r4 = math.pow(r, 4).toDouble();
  if (beamAlongShort) {
    return math.max(w * s / 4, w * l / 2 / (1 + r4));
  }
  return math.max(w * s / 4 * (2 - s / l), w * s / 2 * r4 / (1 + r4));
}

/// The equivalent loads on every span of one beam line, in kN/m.
///
/// A span with no panel beside it keeps the model's own tributary line load,
/// so a line outside the slab is still designed and [fromPanels] says which
/// happened.
/// Null when the project has no design load: a line designed on an invented
/// figure is a line nobody asked for, and the caller says which load is
/// missing instead.
BeamLineLoads? computeBeamLineLoads(
  BuildingModel model,
  BeamLine line,
  double? wu,
) {
  if (wu == null) return null;
  final xs = model.xLines, ys = model.yLines;
  final panels = model.panels;
  final axis = line.name[0];
  final index = int.tryParse(line.name.substring(1)) ?? 1;
  final moment = <double>[];
  final shear = <double>[];
  var usedPanels = false;

  double pOf(PanelNode p) {
    final w = p.x1 - p.x0, d = p.y1 - p.y0;
    final s = w < d ? w : d, l = w < d ? d : w;
    final shortIsX = w <= d;
    final beamAlongShort = (axis == 'X') == shortIsX;
    if (l / s >= 2) return beamAlongShort ? 0.0 : wu * s / 2;
    return _pForPanel(wu, s, l, beamAlongShort);
  }

  double qOf(PanelNode p) {
    final w = p.x1 - p.x0, d = p.y1 - p.y0;
    final s = w < d ? w : d, l = w < d ? d : w;
    final shortIsX = w <= d;
    final beamAlongShort = (axis == 'X') == shortIsX;
    if (l / s >= 2) return beamAlongShort ? 0.0 : wu * s / 2;
    return _qForPanel(wu, s, l, beamAlongShort);
  }

  for (var k = 0; k < line.beams.length; k++) {
    final span = line.beams[k];
    double mp = 0, mq = 0;
    var found = false;
    for (final p in panels) {
      bool adjacent;
      if (axis == 'X') {
        final y = ys[(index - 1).clamp(0, ys.length - 1)];
        adjacent =
            ((p.y0 - y).abs() < 1e-9 || (p.y1 - y).abs() < 1e-9) &&
            (p.x0 - xs[k]).abs() < 1e-9;
      } else {
        final x = xs[(index - 1).clamp(0, xs.length - 1)];
        adjacent =
            ((p.x0 - x).abs() < 1e-9 || (p.x1 - x).abs() < 1e-9) &&
            (p.y0 - ys[k]).abs() < 1e-9;
      }
      if (adjacent) {
        mp += pOf(p);
        mq += qOf(p);
        found = true;
      }
    }
    if (found) usedPanels = true;
    moment.add(found ? mp : (span.lineLoadKNm ?? 0.0));
    shear.add(found ? mq : (span.lineLoadKNm ?? 0.0));
  }
  return BeamLineLoads(
    momentKNm: moment,
    shearKNm: shear,
    fromPanels: usedPanels,
  );
}

/// The load a line is designed for: his own composition, not the slab share
/// alone.
///
/// His Beams sheet does not design against the panel reduction by itself.
/// Row 8 of his sheet is X1, and there the design load is AC8 + AD8 = 40.005,
/// which is P8 (21.422, the panel's moment-equivalent load) plus 1.4 x (AB8
/// self weight 2.25 + R8 wall 11.024). The wall and the beam's own weight are
/// both dead, both factored, and both missing from a load that stops at the
/// panel reduction.
///
/// The self weight depends on the section the load sizes, so the design runs
/// twice: once with the wall only, then again with the depth that produced.
class BeamLineDesign {
  const BeamLineDesign({
    required this.design,
    required this.result,
    required this.inputs,
    required this.designLoadKNm,
    required this.slabLoadKNm,
    required this.wallKNm,
    required this.selfWeightKNm,
    required this.shearLoadKNm,
  });

  final BeamDesign design;
  final ContinuousBeamResult result;

  /// The inputs the design was actually made with, so a report prints the
  /// cover and the bars the section was measured with and not a copy.
  final BeamDesignInputs inputs;

  /// The total uniform load the design was made against, kN/m, and its parts.
  final double designLoadKNm;
  final double slabLoadKNm;
  final double wallKNm;
  final double selfWeightKNm;

  /// The same panel reduction on the shear side, his Q: the lower of the two
  /// equivalent loads, the one that reproduces the panel's shear.
  final double shearLoadKNm;

  /// His Beams!AE, the reaction correction factor: the dead part plus the
  /// shear-equivalent slab load over the dead part plus the moment-equivalent
  /// one. He applies it to the envelope support reaction after the pattern
  /// maximum, and it is a ratio of loads, never a constant.
  double get reactionFactor {
    final dead = designLoadKNm - slabLoadKNm;
    return (dead + shearLoadKNm) / math.max(0.0001, dead + slabLoadKNm);
  }
}

/// Why this line has no design, in the order the gates run: the two grades the
/// project holds, then the design load. Null when there is a design.
///
/// The screen used to print "the loads are not entered" for every refusal, so a
/// project with its loads and without a grade was told its loads were missing -
/// a sentence about the wrong input, which sends the reader to the wrong tab.
String? beamLineRefusal(
  BuildingModel model,
  BeamLine line, {
  double? fcu,
  double? fy,
}) {
  final m = materialsFromAppState();
  final f = fcu ?? m.fcu;
  final y = fy ?? m.fy;
  if (f == null || y == null) {
    final missing = [if (f == null) 'f_cu', if (y == null) 'f_y'].join(' and ');
    return 'the concrete and steel grades are not entered ($missing), and the '
        'section depth and the steel come off them. Enter the grades on the '
        'project and this page designs itself.';
  }
  if (model.designLoadKnm2 == null) {
    return model.designLoadMissing ?? 'the loads are not entered';
  }
  return null;
}

/// Null when the project has no design load, or when a design load handed in
/// beside the loads disagrees with them: the caller prints the reason instead
/// of designing a beam on a number nobody gave.
BeamLineDesign? designBeamLineWithLoads(
  BuildingModel model,
  BeamLine line, {
  double? firePeriodHours = CoverInputs.firePeriodHours,
  double columnWidthM = 0.5,
  double? fcu,
  double? fy,

  /// cl 6-8-2-2-2: whether this line is part of a seismic frame. Null is not
  /// stated, which is not the same as "not seismic" - see BeamDesignInputs.
  bool? seismicBeam,

  /// The frame's ductility grade, from the seismic module. Null is not stated,
  /// and a beam stated as seismic with no grade gets no critical-region spacing
  /// rather than the limited grade's: cl 6-8-2-2-2 and cl 6-8-2-3-1 ask for
  /// different numbers.
  DuctilityLevel? ductility,

  /// The torsion this line carries, and which kind it is. The engine could
  /// always design torsion; no caller ever passed it, so every line was
  /// designed for a torque of zero and read as sound. The type has no default:
  /// an unnamed type comes back as a refusal, never as compatibility.
  double torsionKnm = 0,
  TorsionType? torsionType,
}) {
  // A caller that does not name the grades means the project's. There is no
  // fallback past that: the section depth, the steel and the lever arm all come
  // off the two grades, and 30/400 used to stand in for them - so the beam was
  // designed for another building and printed a plausible section.
  final projectMaterials = materialsFromAppState();
  final gradeFcu = fcu ?? projectMaterials.fcu;
  final gradeFy = fy ?? projectMaterials.fy;
  if (gradeFcu == null || gradeFy == null) return null;
  final axis = line.name[0];
  final index = int.tryParse(line.name.substring(1)) ?? 1;
  final exterior = axis == 'X'
      ? (index == 1 || index == model.yLines.length)
      : (index == 1 || index == model.xLines.length);
  final wall = exterior ? model.wallLoadKNm : 0.0;
  final designLoad = model.designLoadKnm2;
  final slab = computeBeamLineLoads(model, line, designLoad);
  if (designLoad == null || slab == null) return null;

  // His Loads C37: the live fraction of the factored slab load, 0.2490. It
  // splits the panel reduction into the dead part and the live part so the
  // live load can be patterned on its own.
  final lm = model.loads;
  final live = lm.liveKnm2;
  final lamL = designLoad <= 0 || live == null
      ? 0.0
      : (lm.liveFactor * live / designLoad).clamp(0.0, 1.0);
  var depthMm = 0.0;
  var usedInputs = BeamDesignInputs(fcu: gradeFcu, fy: gradeFy);
  late BeamDesign d;
  late ContinuousBeamResult r;
  var envelope = const BeamPatternEnvelope(
    maxAbsMomentKNm: 0,
    maxHoggingKNm: 0,
    maxSaggingKNm: 0,
    maxShearAtFaceKN: 0,
    patternsSolved: 0,
  );
  var self = 0.0;
  for (var pass = 0; pass < 2; pass++) {
    final w = <double>[];
    for (var i = 0; i < line.beams.length; i++) {
      w.add(slab.momentKNm[i] + model.deadFactor * (wall + self));
    }
    final shearW = <double>[];
    for (var i = 0; i < line.beams.length; i++) {
      shearW.add(slab.shearKNm[i] + model.deadFactor * (wall + self));
    }
    r = ContinuousBeam([
      for (var i = 0; i < line.beams.length; i++)
        BeamSpan(lengthM: line.beams[i].spanM, wKnm: w[i]),
    ]).solve();
    // The live load is patterned: every span loaded, alternate spans, and each
    // span on its own, with the dead load on all of them. The section is
    // designed for the envelope, not for the all-spans-loaded case.
    //
    // Two envelopes, because his sheet uses two different panel loads for two
    // different jobs: the moment is designed on P, the moment-equivalent, and
    // the shear on Q, the shear-equivalent. Running the moment envelope on Q
    // would size the stirrups for a load the beam does not carry.
    envelope = envelopeBeam(
      lengthsM: [for (final b in line.beams) b.spanM],
      wDeadKnm: [
        for (var i = 0; i < line.beams.length; i++)
          slab.momentKNm[i] * (1 - lamL) + model.deadFactor * (wall + self),
      ],
      wLiveKnm: [
        for (var i = 0; i < line.beams.length; i++) slab.momentKNm[i] * lamL,
      ],
      columnWidthM: columnWidthM,
    );
    final shearEnvelope = envelopeBeam(
      lengthsM: [for (final b in line.beams) b.spanM],
      wDeadKnm: [
        for (var i = 0; i < line.beams.length; i++)
          slab.shearKNm[i] * (1 - lamL) + model.deadFactor * (wall + self),
      ],
      wLiveKnm: [
        for (var i = 0; i < line.beams.length; i++) slab.shearKNm[i] * lamL,
      ],
      columnWidthM: columnWidthM,
    );
    usedInputs = BeamDesignInputs(
      // The grades the project holds, passed in rather than taken from the
      // engine's own defaults: a beam designed on a grade the project does not
      // carry is a beam for another building.
      fcu: gradeFcu,
      fy: gradeFy,
      // The bar diameters the schedule prints, from the same place: the project
      // when it holds them, the sheet's value when it does not. Two callers,
      // one source.
      bottomBarMm: beamBottomBarMmFromAppState(),
      topBarMm: beamTopBarMmFromAppState(),
      // The covers he edits, so the beam's fire line checks the number the
      // cover card shows instead of a default of its own.
      covers: coverInputsFromAppState(),
      widthMm: model.beamWidthM * 1000,
      flangeWidthMm: flangeWidthMmFor(model, line),
      // The clause's own b_e, so the design can bound the AQ8 width with it.
      flangeLimitMm: flangeWidthsFor(model, line).beMm,
      flangeThicknessMm: model.slabThicknessM * 1000,
      // The tightest storey sets the limit: a beam may be as deep as the
      // shortest clear height allows, not the tallest one.
      maxDepthMm:
          (model.heightsM.reduce((a, b) => a < b ? a : b) -
              model.slabThicknessM -
              2.1) *
          1000,
      columnWidthM: columnWidthM,
      // The bearing length is the column the beam lands on, taken from the
      // model's own column, not typed again on each beam. When the model has no
      // column, the engine says so with a review instead of assuming one.
      supportWidthMm: columnWidthM > 0 ? columnWidthM * 1000 : 0,
      firePeriodHours: firePeriodHours,
      seismicBeam: seismicBeam,
      ductility: ductility,
      torsionKNm: torsionKnm,
      torsionType: torsionType,
      shearOverrideKN: shearEnvelope.maxShearAtFaceKN,
      momentOverrideKNm: envelope.maxAbsMomentKNm,
      hoggingOverrideKNm: envelope.maxHoggingKNm,
    );
    d = designBeamLine(r, usedInputs);
    if (d.depthMm <= 0) break;
    depthMm = d.depthMm;
    // His AB: concrete weight of the web below the slab.
    self =
        25.0 *
        (model.beamWidthM) *
        ((depthMm - model.slabThicknessM * 1000) / 1000);
  }
  return BeamLineDesign(
    design: d,
    result: r,
    inputs: usedInputs,
    designLoadKNm: slab.momentKNm.first + model.deadFactor * (wall + self),
    slabLoadKNm: slab.momentKNm.first,
    wallKNm: wall,
    selfWeightKNm: self,
    shearLoadKNm: slab.shearKNm.first,
  );
}

/// The effective flange width his Beams sheet gives a line, in mm.
///
/// His AQ8 is not the panel width. For a beam with slab on one side only (an
/// edge line) it is
///   b_w + MIN( (MIN(b_w + adjacent span, b_w + 2 x 8 x h_f,
///                   b_w + 0.2 x alpha x L) - b_w) / 2, 6 h_f )
/// and for a line with slab on both sides the same without the halving. The
/// constants are his: Tables C276 = 8 and C277 = 0.2, and alpha from his AP8
/// is 1.0 on the first span, 0.8 in the middle and 0.7 on the last.
///
/// On his grid X1 therefore gets 250 + MIN(800/2, 840) = 650, which is what
/// his own row prints. Using the whole half panel instead, 3000, is four and a
/// half times his number and is not his rule.
double flangeWidthMmFor(BuildingModel model, BeamLine line) {
  final axis = line.name[0];
  final index = int.tryParse(line.name.substring(1)) ?? 1;
  final exterior = axis == 'X'
      ? (index == 1 || index == model.yLines.length)
      : (index == 1 || index == model.xLines.length);
  final hf = model.slabThicknessM * 1000;
  final bw = model.beamWidthM * 1000;
  final perp = axis == 'X' ? model.ySpans : model.xSpans;
  final adjacent = perp.fold(0.0, (a, b) => b > a ? b : a) * 1000;

  var governing = bw;
  for (var k = 0; k < line.beams.length; k++) {
    final l = line.beams[k].spanM * 1000;
    // His AP8 is 0.8 on the end spans and 0.7 in the middle; 1.0 only when
    // the line has a single span.
    final alpha = line.beams.length == 1
        ? 1.0
        : (k == 0 || k == line.beams.length - 1 ? 0.8 : 0.7);
    final spanLimit = bw + adjacent;
    final slabLimit = bw + 2 * 8 * hf;
    final alphaLimit = bw + 0.2 * alpha * l;
    final least = [
      spanLimit,
      slabLimit,
      alphaLimit,
    ].reduce((a, b) => a < b ? a : b);
    final added = (least - bw) / (exterior ? 2 : 1);
    final bf = bw + (added < 6 * hf ? added : 6 * hf);
    if (bf > governing) governing = bf;
  }
  return governing;
}

/// Both flange widths for a line, side by side, because they are two different
/// things and a sheet that prints one without the other hides the difference.
///
/// [designMm] is his AQ8 rule, and it is the width the positive steel is
/// designed with: the web plus half the least of the adjacent span, 16 hf and
/// 0.2 alpha L, capped at 6 hf, with alpha 1.0 single span, 0.8 end spans, 0.7
/// middle. The width is the least of the three, and that is clause 6-3-1-8,
/// p. 6-38, eq [6-27a]: the effective flange width of a T or L section, the
/// least of the spacing, b + 16 t_s and b + L/5. His workbook's cell Beams!CK8
/// prints the same rule with the clause number mirrored (the 2025 print sets
/// chapter-6 numbers with their groups reversed), so the rule is the code's and
/// only the number in that cell was wrong.
///
/// [beMm] is b_e from cl 6-3-1-8 for a T section and cl 6-3-1-9 for an L,
/// printed as a check. Nothing in his workbook reads it: it is a number the
/// clause defines and the design does not use. Keeping it beside the design
/// width, rather than swapping one for the other, is the point.
///
/// Two things the earlier version got wrong, both in the direction that made
/// the check weaker than the clause:
///
/// 1. It applied the T limits to every line. An edge line carries slab on one
///    side only, so it is an L section, and 6 ts and L2/10 are the limits.
/// 2. It passed the full span as L2 for every line. The clause takes L2 as the
///    distance between points of contraflexure, 0.70 L for a span continuous at
///    both ends and 0.80 L at one end, and only a single-span line gets L.
({
  double designMm,
  double beMm,
  String? review,
  String clause,
  FlangeSection section,
})
flangeWidthsFor(BuildingModel model, BeamLine line) {
  final design = flangeWidthMmFor(model, line);
  final axis = line.name[0];
  final index = int.tryParse(line.name.substring(1)) ?? 1;
  // An edge line has slab on one side only: that is the L section.
  final exterior = axis == 'X'
      ? (index == 1 || index == model.yLines.length)
      : (index == 1 || index == model.xLines.length);
  final perp = axis == 'X' ? model.ySpans : model.xSpans;
  final adjacent = perp.fold(0.0, (a, b) => b > a ? b : a) * 1000;
  // The span the design width comes from is the longest one, so its end
  // condition is the one the clause is read with.
  var longestIndex = 0;
  for (var k = 0; k < line.beams.length; k++) {
    if (line.beams[k].spanM > line.beams[longestIndex].spanM) longestIndex = k;
  }
  final longest = line.beams.isEmpty
      ? 0.0
      : line.beams[longestIndex].spanM * 1000;
  final ends = line.beams.length <= 1
      ? FlangeEnds.simplySupported
      : (longestIndex == 0 || longestIndex == line.beams.length - 1)
      ? FlangeEnds.oneContinuous
      : FlangeEnds.bothContinuous;
  final fw = flangeWidthBe(
    webWidthMm: model.beamWidthM * 1000,
    spanMm: longest,
    slabThicknessMm: model.slabThicknessM * 1000,
    // The clear spacing to the adjacent beam, not the span: his grid gives the
    // bay, the clause wants the gap between webs.
    spacingMm: adjacent - model.beamWidthM * 1000,
    ends: ends,
    section: exterior ? FlangeSection.l : FlangeSection.t,
  );
  return (
    designMm: design,
    beMm: fw.beMm,
    review: fw.review,
    clause: fw.clause,
    // Which section the line is, so a screen can say it and name the equation
    // that governs it: 6-27-a for a T, 6-27-b for an L or a sloped flange.
    section: exterior ? FlangeSection.l : FlangeSection.t,
  );
}
