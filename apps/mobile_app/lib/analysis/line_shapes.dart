// The shapes the screen offers out of the box. Every one of them is a
// configuration of the same model the free-drawing screen builds: nodes,
// members, supports and loads. There is no second solver for a beam.

import 'line_solver.dart';

enum LineShapeKind {
  simple,
  cantilever,
  propped,
  fixedFixed,
  overhang,
  continuous2,
  continuous3,
  truss,
}

/// A ready shape: the model, the chain of members a unit load travels along,
/// and where the section sits by default.
class LineShape {
  const LineShape({
    required this.kind,
    required this.model,
    required this.path,
    required this.sectionMember,
    required this.sectionM,
    required this.isTruss,
    this.supportsChanged = false,
  });

  final LineShapeKind kind;
  final LineModel model;

  /// The members a moving unit load travels along, in order: the line the user
  /// reads as "the beam".
  final List<int> path;
  final int sectionMember;
  final double sectionM;
  final bool isTruss;

  /// Whether the reader has moved a support away from the arrangement the
  /// shape ships with. A closed-form answer is written for one arrangement, and
  /// comparing the engine to it under a different one reports a disagreement
  /// that is the formula's, not the engine's.
  final bool supportsChanged;

  double get totalLengthM =>
      path.fold(0.0, (a, m) => a + model.memberLength(m));

  /// The same line with different supports.
  ///
  /// A ready shape brings its own supports, and a support is a decision the
  /// engineer makes: the same beam fixed, pinned or on a roller is three
  /// different structures, and one of them has no load path at all. Everything
  /// else about the shape stays as it was, so the only thing that moves when a
  /// support changes is the structure.
  LineShape withSupports(List<SupportKind> supports) => LineShape(
    kind: kind,
    model: LineModel(
      nodes: [
        for (var i = 0; i < model.nodes.length; i++)
          LineNode(
            x: model.nodes[i].x,
            y: model.nodes[i].y,
            support: i < supports.length ? supports[i] : model.nodes[i].support,
          ),
      ],
      members: model.members,
    ),
    path: path,
    sectionMember: sectionMember,
    sectionM: sectionM,
    isTruss: isTruss,
    supportsChanged: true,
  );
}

const _e = 210e6; // kN/m2, steel; the elastic forces do not depend on it
const _a = 0.02; // m2
const _i = 1.0e-3; // m4

LineMember _beamMember(int i, int j) =>
    LineMember(i: i, j: j, eModulusKNm2: _e, areaM2: _a, inertiaM4: _i);

LineMember _trussMember(int i, int j) => LineMember(
  i: i,
  j: j,
  eModulusKNm2: _e,
  areaM2: 0.01,
  inertiaM4: 1e-6,
  hingeI: true,
  hingeJ: true,
);

/// Build one ready shape. [supports] overrides the shape's own supports when the
/// user changes one on screen; a null entry keeps the shape's default.
LineShape buildShape(
  LineShapeKind kind, {
  double spanM = 6,
  List<SupportKind>? supports,
}) {
  final l = spanM;
  List<LineNode> nodes;
  List<LineMember> members;
  List<int> path;
  var sectionMember = 0;
  var sectionM = l / 2;
  var isTruss = false;

  switch (kind) {
    case LineShapeKind.simple:
      nodes = [
        const LineNode(x: 0, y: 0, support: SupportKind.pin),
        LineNode(x: l, y: 0, support: SupportKind.roller),
      ];
      members = [_beamMember(0, 1)];
      path = [0];
    case LineShapeKind.cantilever:
      nodes = [
        const LineNode(x: 0, y: 0, support: SupportKind.fixed),
        LineNode(x: l, y: 0, support: SupportKind.free),
      ];
      members = [_beamMember(0, 1)];
      path = [0];
      sectionM = 0;
    case LineShapeKind.propped:
      nodes = [
        const LineNode(x: 0, y: 0, support: SupportKind.fixed),
        LineNode(x: l, y: 0, support: SupportKind.pin),
      ];
      members = [_beamMember(0, 1)];
      path = [0];
    case LineShapeKind.fixedFixed:
      nodes = [
        const LineNode(x: 0, y: 0, support: SupportKind.fixed),
        LineNode(x: l, y: 0, support: SupportKind.fixed),
      ];
      members = [_beamMember(0, 1)];
      path = [0];
    case LineShapeKind.overhang:
      // A middle span of half the total, overhanging a quarter each side.
      final a = l * 0.25;
      nodes = [
        const LineNode(x: 0, y: 0, support: SupportKind.free),
        LineNode(x: a, y: 0, support: SupportKind.pin),
        LineNode(x: a + l / 2, y: 0, support: SupportKind.roller),
        LineNode(x: 2 * a + l / 2, y: 0, support: SupportKind.free),
      ];
      members = [_beamMember(0, 1), _beamMember(1, 2), _beamMember(2, 3)];
      path = [0, 1, 2];
      sectionMember = 1;
      sectionM = l / 4;
    case LineShapeKind.continuous2:
      nodes = [
        const LineNode(x: 0, y: 0, support: SupportKind.pin),
        LineNode(x: l, y: 0, support: SupportKind.roller),
        LineNode(x: 2 * l, y: 0, support: SupportKind.roller),
      ];
      members = [_beamMember(0, 1), _beamMember(1, 2)];
      path = [0, 1];
    case LineShapeKind.continuous3:
      nodes = [
        const LineNode(x: 0, y: 0, support: SupportKind.pin),
        LineNode(x: l, y: 0, support: SupportKind.roller),
        LineNode(x: 2 * l, y: 0, support: SupportKind.roller),
        LineNode(x: 3 * l, y: 0, support: SupportKind.roller),
      ];
      members = [_beamMember(0, 1), _beamMember(1, 2), _beamMember(2, 3)];
      path = [0, 1, 2];
      sectionM = l / 2;
    case LineShapeKind.truss:
      // A Warren truss, four panels, hinged at every joint: it carries axial
      // force and nothing else, which is what the screen has to show.
      final p = l / 4;
      final h = l / 5;
      nodes = [
        const LineNode(x: 0, y: 0, support: SupportKind.pin),
        LineNode(x: p, y: 0, support: SupportKind.free),
        LineNode(x: 2 * p, y: 0, support: SupportKind.free),
        LineNode(x: 3 * p, y: 0, support: SupportKind.free),
        LineNode(x: 4 * p, y: 0, support: SupportKind.roller),
        LineNode(x: p, y: h, support: SupportKind.free),
        LineNode(x: 2 * p, y: h, support: SupportKind.free),
        LineNode(x: 3 * p, y: h, support: SupportKind.free),
      ];
      members = [
        _trussMember(0, 1),
        _trussMember(1, 2),
        _trussMember(2, 3),
        _trussMember(3, 4),
        _trussMember(5, 6),
        _trussMember(6, 7),
        _trussMember(0, 5),
        _trussMember(5, 1),
        _trussMember(1, 6),
        _trussMember(6, 2),
        _trussMember(2, 7),
        _trussMember(7, 3),
        _trussMember(7, 4),
      ];
      path = [0, 1, 2, 3];
      sectionMember = 1;
      sectionM = p / 2;
      isTruss = true;
  }

  if (supports != null) {
    nodes = [
      for (var n = 0; n < nodes.length; n++)
        nodes[n].withSupport(
          n < supports.length ? supports[n] : nodes[n].support,
        ),
    ];
  }

  return LineShape(
    kind: kind,
    model: LineModel(nodes: nodes, members: members),
    path: path,
    sectionMember: sectionMember,
    sectionM: sectionM,
    isTruss: isTruss,
  );
}

/// The load on the shape, as the screen holds it: one load at a time, of a
/// chosen type, with a position the user can drag.
enum LoadKind { point, uniform, partial, moment }

class ShapeLoad {
  const ShapeLoad({
    required this.kind,
    required this.kN,
    this.atM = 0,
    this.lengthM = 0,
  });
  final LoadKind kind;
  final double kN;
  final double atM;
  final double lengthM;

  ShapeLoad copyWith({
    LoadKind? kind,
    double? kN,
    double? atM,
    double? lengthM,
  }) => ShapeLoad(
    kind: kind ?? this.kind,
    kN: kN ?? this.kN,
    atM: atM ?? this.atM,
    lengthM: lengthM ?? this.lengthM,
  );
}

/// The load as a member load on [member] of [model]. A truss carries its load at
/// a joint and nowhere else, so a load between joints is refused by name rather
/// than accepted and dropped.
MemberLoad? loadOn(
  LineShape shape,
  ShapeLoad load,
  int member, {
  required String Function(String) tr,
}) {
  final len = shape.model.memberLength(member);
  if (shape.isTruss) {
    // A truss carries its load at a joint: a load between two joints has
    // nothing to sit on but the member's own bending, which a hinged member
    // does not have. The screen says so by name instead of dropping it.
    if (load.kind != LoadKind.point) return null;
    final atJoint = load.atM < 1e-6 || (load.atM - len).abs() < 1e-6;
    if (!atJoint) return null;
  }
  switch (load.kind) {
    case LoadKind.point:
      return PointLoad(
        member: member,
        atM: load.atM.clamp(0.0, len),
        kN: load.kN,
      );
    case LoadKind.moment:
      return PointMoment(
        member: member,
        atM: load.atM.clamp(0.0, len),
        kNm: load.kN,
      );
    case LoadKind.uniform:
      return UniformLoad(member: member, fromM: 0, toM: len, kNPerM: load.kN);
    case LoadKind.partial:
      final a = load.atM.clamp(0.0, len);
      final b = (load.atM + load.lengthM).clamp(0.0, len);
      if (b - a < 1e-9) return null;
      return UniformLoad(member: member, fromM: a, toM: b, kNPerM: load.kN);
  }
}
