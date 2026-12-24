// The member graph: which columns a drawn member actually reaches.
//
// The frame the app solves is one plane per grid line, and a column's frame is
// a pair of grid indices - an identity, not a coordinate. A column off the grid
// therefore has no frame until a member reaches it, and a member that reaches
// nothing is not a frame either: it is a line on a drawing.
//
// So before any frame is extracted, the graph is asked a plain question: for
// every member, does each end stand on a column? An end that does not is named
// by its coordinate, the same way the outline names the gap that stops it
// closing. Nothing here invents a node, a member or a frame to make the answer
// come out connected.

import 'dart:math' as math;

import 'building_model.dart';

/// A member of the drawing, with the column each end stands on, if any.
class DrawnMember {
  const DrawnMember({
    required this.id,
    required this.x0,
    required this.y0,
    required this.x1,
    required this.y1,
    required this.startColumn,
    required this.endColumn,
    required this.lengthM,
  });

  final String id;
  final double x0, y0, x1, y1;

  /// The column the member starts on and the one it ends on, by name, or null
  /// when that end stands on nothing.
  final String? startColumn, endColumn;

  final double lengthM;

  bool get connected => startColumn != null && endColumn != null;
}

/// Where a member ends and nothing is there to receive it.
class MemberGap {
  const MemberGap({
    required this.member,
    required this.x,
    required this.y,
    required this.atStart,
  });

  final String member;
  final double x, y;
  final bool atStart;
}

/// The members the plan drew, and the columns they reach.
class MemberGraph {
  const MemberGraph({
    required this.members,
    required this.gaps,
    required this.columns,
    required this.reachedColumns,
  });

  final List<DrawnMember> members;
  final List<MemberGap> gaps;

  /// Every column the model stands on: the grid's and the plan's, by name.
  final List<String> columns;

  /// The columns at least one drawn member reaches. A column in this list is
  /// reachable by the frame work; one that is not is a column standing alone.
  final List<String> reachedColumns;

  bool get complete => members.isNotEmpty && gaps.isEmpty;
}

/// The graph, or null when the plan drew no member.
///
/// A member end is on a column when it is within [onM] of it: five centimetres
/// is below what a finger means and above what a snapped point misses by.
MemberGraph? memberGraph(BuildingModel model, {double onM = 0.05}) {
  final drawn = model.drawnBeams;
  if (drawn == null || drawn.isEmpty) return null;

  final nodes = <(String, double, double)>[
    for (final c in model.columns) (c.id, c.xM, c.yM),
    for (final c in model.drawnColumns ?? const <DrawnColumn>[])
      (c.id, c.xM, c.yM),
  ];

  String? columnAt(double x, double y) {
    for (final n in nodes) {
      if ((n.$2 - x).abs() <= onM && (n.$3 - y).abs() <= onM) return n.$1;
    }
    return null;
  }

  final members = <DrawnMember>[];
  final gaps = <MemberGap>[];
  final reached = <String>{};
  for (final b in drawn) {
    final a = columnAt(b.x0, b.y0);
    final z = columnAt(b.x1, b.y1);
    if (a != null) reached.add(a);
    if (z != null) reached.add(z);
    members.add(
      DrawnMember(
        id: b.id,
        x0: b.x0,
        y0: b.y0,
        x1: b.x1,
        y1: b.y1,
        startColumn: a,
        endColumn: z,
        lengthM: math.sqrt(math.pow(b.x1 - b.x0, 2) + math.pow(b.y1 - b.y0, 2)),
      ),
    );
    if (a == null) {
      gaps.add(MemberGap(member: b.id, x: b.x0, y: b.y0, atStart: true));
    }
    if (z == null) {
      gaps.add(MemberGap(member: b.id, x: b.x1, y: b.y1, atStart: false));
    }
  }

  return MemberGraph(
    members: members,
    gaps: gaps,
    columns: [for (final n in nodes) n.$1],
    reachedColumns: reached.toList(),
  );
}
