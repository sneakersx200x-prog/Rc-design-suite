/// The building frame: the project's own grid and the project's own sections,
/// turned into a frame the engine can solve — one grid line at a time, every
/// storey, columns and beams at the sizes the app's design engines chose.
///
/// Nothing here invents geometry or a section. The spans come from
/// BuildingModel.xSpans / ySpans, the levels from floors and storeyHeightM, the
/// column sections from ColumnsDesign (the same engine the columns screen
/// reads, including the user's own typed overrides), and the beam section from
/// the beam engine's design for that line. This file is the adapter: the shared
/// model is read, never changed.
library;

import 'dart:math' as math;

import '../beam_loads.dart';
import '../building_model.dart';
import '../column_engine.dart';
import 'frame_model.dart';
import 'frame_solver.dart';
import '../app_state.dart';

/// A real concrete section, as the design engine sized it.
class FrameSection {
  const FrameSection({
    required this.bMm,
    required this.hMm,
    required this.source,
  });

  final double bMm;
  final double hMm;

  /// Where the number came from, so the screen can name it instead of saying
  /// "assumed".
  final String source;

  double get bM => bMm / 1000;
  double get hM => hMm / 1000;

  /// Axial stiffness b·h and flexural stiffness b·h³/12, in metres.
  double get ea => bM * hM;
  double get ei => bM * math.pow(hM, 3) / 12;

  String get label => '${bMm.round()}×${hMm.round()}';
}

/// One grid line of the building, as a frame.
class BuildingFrame {
  BuildingFrame({
    required this.model,
    required this.label,
    required this.axis,
    required this.lineIndex,
    required this.floors,
    required this.storeyHeight,
    required this.baseSupport,
    required this.spanTotal,
    required this.perFloorKN,
    this.momentLoadKNm,
    this.designLoadKNm,
    required this.bays,
    required this.columnSections,
    required this.beamSection,
  });

  final FrameModel model;
  final String label;

  /// 'X' means the frame runs along X, so its bays are the X spans.
  final String axis;

  /// Which grid line this frame stands on, as an index into the other axis.
  final int lineIndex;

  final int floors;
  final double storeyHeight;
  final FrameSupport baseSupport;

  final double spanTotal;

  /// What the frame carries on one floor, kN: every beam's own line load times
  /// its own span. The sum of the vertical reactions must equal
  /// floors × this.
  final double perFloorKN;

  /// His Beams!P on this line: the moment-equivalent share, which is what the
  /// beam's moment is designed on.
  ///
  /// [perFloorKN] is built from Q, the shear share - the average of the two-way
  /// panel's triangular distribution, which is the right total for the building
  /// and the wrong shape for a beam. A uniform load at the average gives
  /// pL²/16 where the triangle gives pL²/12: the frame's beam moments are a
  /// quarter under the design's, so the two must never be compared. The screen
  /// says so beside the numbers.
  final double? momentLoadKNm;

  /// The load the beam design sizes this line's beams on, kN/m: his P plus the
  /// factored wall and self weight, the number the beam's section is measured
  /// against. It is not the load this frame carries - the frame carries the
  /// shear-side share, [perFloorKN] - and the two are printed side by side so a
  /// reader can see which load each number belongs to instead of comparing the
  /// moments and finding a difference with no explanation.
  final double? designLoadKNm;

  final List<double> bays;

  /// Column section per storey (1 = ground storey) per column line, as the
  /// column engine sized it for that storey's group.
  final List<List<FrameSection>> columnSections;
  final FrameSection beamSection;

  double get heightM => floors * storeyHeight;

  /// The section of every member, by member label, so a screen can print the
  /// section beside the member it solved.
  Map<String, FrameSection> get sectionByMember {
    final out = <String, FrameSection>{};
    for (var i = 0; i < model.members.length; i++) {
      final m = model.members[i];
      if (m.label.startsWith('C')) {
        final parts = m.label.substring(1).split('-');
        final col = int.parse(parts[0]) - 1;
        final st = int.parse(parts[1]) - 1;
        out[m.label] = columnSections[st][col];
      } else {
        out[m.label] = beamSection;
      }
    }
    return out;
  }
}

/// Build the frame standing on grid line [lineIndex] of [building].
///
/// [columnOverrides] are the user's typed column sizes, keyed exactly as the
/// project stores them ('C8-G1:b', 'C8-G1:h'), so the frame and the columns
/// screen size a column the same way.
BuildingFrame buildBuildingFrame(
  BuildingModel building, {
  String axis = 'X',
  int lineIndex = 0,
  FrameSupport baseSupport = FrameSupport.fixed,
  Map<String, double> columnOverrides = const {},

  /// The project's two grades. Null means the project's own, read from the app
  /// state; a caller that has them in hand passes them and the engine stays
  /// testable. Without them the column design refuses and the frame falls back
  /// to the model's placeholder section, which is not a section anybody chose.
  double? fcu,
  double? fy,
}) {
  final spans = axis == 'X' ? building.xSpans : building.ySpans;
  final floors = building.floors;
  final h = building.storeyHeightM;

  final xs = <double>[0];
  for (final s in spans) {
    xs.add(xs.last + s);
  }

  // --- the sections, from the design engines -------------------------------
  // The project's whole column config: grades, cover, geometry and the seismic
  // flag. Built here by hand it carried the grades and the heights and nothing
  // else, so the frame solved on a column with the engine's 25 mm cover and no
  // seismic state while the column screen beside it used the project's.
  final config = columnsConfigFromAppState(fcu: fcu, fy: fy);
  final columns = modelColumnDesign(building, config, columnOverrides);
  final lineName = '${axis == 'X' ? 'X' : 'Y'}${lineIndex + 1}';
  // The line the caller asked for, or a refusal that names it. This used to
  // fall back to the first line in the building: a frame for a line that does
  // not exist would be solved on another line's spans, loads and sections, and
  // the numbers would look exactly like real ones.
  final line = building.beamLines.firstWhere(
    (l) => l.name == lineName,
    orElse: () => throw StateError(
      'the building has no line $lineName; it has '
      '${building.beamLines.map((l) => l.name).join(", ")}. A frame drawn on '
      'another line is a frame of another building.',
    ),
  );
  // No design load: the frame is stiffened by the section the model draws, the
  // same provisional one it uses when no line could be sized, and the screen
  // that called this has already refused to print a design.
  final lineDesign = designBeamLineWithLoads(building, line);
  final beamDesign = lineDesign?.design;
  final beamSection = FrameSection(
    bMm: beamDesign?.widthMm ?? building.beamWidthM * 1000,
    hMm: beamDesign?.depthMm ?? 700,
    source: beamDesign == null
        ? 'كمرة $lineName: مفيش حمل تصميم، فالقطاع الافتراضي'
        : 'كمرة $lineName من محرك الكمرات',
  );

  FrameSection columnSectionAt(int i, int storey) {
    final k = building.columns.indexWhere(
      (c) => axis == 'X'
          ? (c.i == i && c.j == lineIndex)
          : (c.i == lineIndex && c.j == i),
    );
    final group = (storey - 1) ~/ config.floorsPerGroup + 1;
    if (k >= 0 && k < columns.byLocation.length) {
      for (final row in columns.byLocation[k]) {
        if (row.group == group) {
          return FrameSection(
            bMm: row.bMm,
            hMm: row.hMm,
            source: 'عمود ${row.code} من محرك الأعمدة',
          );
        }
      }
    }
    return beamSection;
  }

  final columnSections = <List<FrameSection>>[];
  for (var f = 0; f < floors; f++) {
    columnSections.add([
      for (var i = 0; i < xs.length; i++) columnSectionAt(i, f + 1),
    ]);
  }

  // --- the frame ------------------------------------------------------------
  final nodes = <FrameNode>[];
  for (var f = 0; f <= floors; f++) {
    for (var i = 0; i < xs.length; i++) {
      nodes.add(FrameNode(xs[i], f * h));
    }
  }
  int at(int floor, int col) => floor * xs.length + col;

  final members = <FrameMember>[];
  for (var f = 0; f < floors; f++) {
    for (var i = 0; i < xs.length; i++) {
      final sec = columnSections[f][i];
      members.add(
        FrameMember(
          at(f, i),
          at(f + 1, i),
          label: 'C${i + 1}-${f + 1}',
          ea: sec.ea,
          ei: sec.ei,
        ),
      );
    }
  }

  // The beams carry the model's own line load for this line, bay by bay.
  var perFloor = 0.0;
  for (var f = 1; f <= floors; f++) {
    for (var i = 0; i < xs.length - 1; i++) {
      final slabShare = i < line.beams.length
          ? line.beams[i].lineLoadKNm
          : null;
      // The load this bay carries is the whole line load the beam design sizes
      // on, not the slab's shear share alone: his Q plus the factored wall and
      // self weight, built bay by bay from that bay's own share. One number for
      // the line would put the first bay's share on every bay, and the frame,
      // the chain and the beam would then be solving three different buildings.
      final w = slabShare == null
          ? null
          : (lineDesign == null
                ? slabShare
                : slabShare +
                      building.deadFactor *
                          (lineDesign.wallKNm + lineDesign.selfWeightKNm));
      // A missing line load used to become a zero here, which is a beam that
      // carries nothing in a frame that still solves and still reports
      // moments. Zero is a load somebody chose; null is a load nobody
      // computed, and the difference is the whole reason this app has a null
      // discipline. Refused by name instead.
      if (w == null) {
        throw StateError(
          'line ${line.name}, span ${i + 1}: the beam has no line load, so '
          'this frame would carry nothing there. Enter the project loads; a '
          'zero here would be a number nobody computed.',
        );
      }
      if (f == 1) perFloor += w * spans[i];
      members.add(
        FrameMember(
          at(f, i),
          at(f, i + 1),
          label: 'B${i + 1}-$f',
          ea: beamSection.ea,
          ei: beamSection.ei,
          loads: w != 0 ? [MemberLoad.uniform(-w)] : const [],
        ),
      );
    }
  }

  return BuildingFrame(
    model: FrameModel(
      nodes: nodes,
      members: members,
      supports: {for (var i = 0; i < xs.length; i++) at(0, i): baseSupport},
      label: lineName,
    ),
    label:
        'فريم على المحور ${axis == 'X' ? 'X' : 'Y'} رقم ${lineIndex + 1} · '
        'بحور ${spans.map((s) => s.toStringAsFixed(1)).join(' + ')} م · '
        '$floors دور × ${h.toStringAsFixed(2)} م',
    axis: axis,
    lineIndex: lineIndex,
    floors: floors,
    storeyHeight: h,
    baseSupport: baseSupport,
    spanTotal: xs.last,
    perFloorKN: perFloor,
    momentLoadKNm: line.beams.isEmpty ? null : line.beams.first.slabMomentKNm,
    designLoadKNm: lineDesign?.designLoadKNm,
    bays: List<double>.unmodifiable(spans),
    columnSections: columnSections,
    beamSection: beamSection,
  );
}

/// The largest bending moment in a solved frame, with the member and the place
/// that carry it.
({double value, String member, double x}) worstMoment(
  FrameSolution s, {
  int samples = 20,
}) {
  var worst = 0.0;
  var label = '';
  var where = 0.0;
  for (var i = 0; i < s.model.members.length; i++) {
    final len = s.model.memberLength(s.model.members[i]);
    for (var k = 0; k <= samples; k++) {
      final x = len * k / samples;
      final v = s.at(i, x).m;
      if (v.abs() > worst.abs()) {
        worst = v;
        label = s.model.members[i].label;
        where = x;
      }
    }
  }
  return (value: worst, member: label, x: where);
}
