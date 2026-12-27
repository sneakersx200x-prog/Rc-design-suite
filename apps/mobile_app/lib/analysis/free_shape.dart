// A line the engineer draws: nodes, members between them, a support on each
// node, loads on the members. The engine already takes an arbitrary LineModel,
// so a drawn frame, a drawn continuous beam and a drawn truss are the same
// model with different members - this is the draft that builds it, and the
// checks that stop a drawing that has no answer from being solved.

import 'line_shapes.dart';
import 'line_solver.dart';

/// A drawing in progress. Immutable: every edit returns a new draft, so a
/// screen can hold one in state and a test can compare two.
class LineDraft {
  const LineDraft({
    this.nodes = const [],
    this.members = const [],
    this.loads = const [],
    this.path = const [],
    this.sectionMember = 0,
    this.sectionM = 0,
  });

  final List<LineNode> nodes;
  final List<LineMember> members;
  final List<MemberLoad> loads;

  /// The members a moving unit load travels along, in order. A drawn line
  /// starts with the members in the order they were drawn, which is the chain
  /// the engineer meant when he drew them end to end.
  final List<int> path;
  final int sectionMember;
  final double sectionM;

  bool get isEmpty => nodes.isEmpty;

  LineDraft addNode(
    double x,
    double y, {
    SupportKind support = SupportKind.free,
  }) {
    final n = [...nodes, LineNode(x: x, y: y, support: support)];
    return _copy(nodes: n);
  }

  LineDraft moveNode(int i, double x, double y) {
    if (i < 0 || i >= nodes.length) return this;
    final n = [...nodes];
    n[i] = LineNode(x: x, y: y, support: nodes[i].support);
    return _copy(nodes: n);
  }

  LineDraft withSupport(int i, SupportKind s) {
    if (i < 0 || i >= nodes.length) return this;
    final n = [...nodes];
    n[i] = LineNode(x: nodes[i].x, y: nodes[i].y, support: s);
    return _copy(nodes: n);
  }

  /// A member between two nodes. A member that already exists is not added
  /// twice, and a member from a node to itself is not a member.
  LineDraft connect(int i, int j) {
    if (i == j || i < 0 || j < 0 || i >= nodes.length || j >= nodes.length) {
      return this;
    }
    final exists = members.any(
      (m) => (m.i == i && m.j == j) || (m.i == j && m.j == i),
    );
    if (exists) return this;
    final m = [...members, LineMember(i: i, j: j)];
    final p = path.isEmpty ? [members.length] : [...path, members.length];
    return _copy(members: m, path: p);
  }

  LineDraft removeMember(int index) {
    if (index < 0 || index >= members.length) return this;
    final m = [...members]..removeAt(index);
    return _copy(members: m, path: const []);
  }

  LineDraft addLoad(MemberLoad load) => _copy(loads: [...loads, load]);

  LineDraft clearLoads() => _copy(loads: const []);

  LineDraft _copy({
    List<LineNode>? nodes,
    List<LineMember>? members,
    List<MemberLoad>? loads,
    List<int>? path,
  }) => LineDraft(
    nodes: nodes ?? this.nodes,
    members: members ?? this.members,
    loads: loads ?? this.loads,
    path: path ?? this.path,
    sectionMember: sectionMember,
    sectionM: sectionM,
  );

  LineModel get model =>
      LineModel(nodes: nodes, members: members, loads: loads);

  /// The drawing as the project stores it: plain maps and lists, so it survives
  /// a save and reads back without a codec of its own.
  Map<String, Object?> toJson() => {
    'nodes': [
      for (final n in nodes) {'x': n.x, 'y': n.y, 'support': n.support.name},
    ],
    'members': [
      for (final m in members) {'i': m.i, 'j': m.j},
    ],
    'loads': [
      for (final l in loads)
        switch (l) {
          PointLoad() => {
            'kind': 'point',
            'member': l.member,
            'at': l.atM,
            'kN': l.kN,
          },
          UniformLoad() => {
            'kind': 'uniform',
            'member': l.member,
            'from': l.fromM,
            'to': l.toM,
            'kNPerM': l.kNPerM,
          },
          TriangularLoad() => {
            'kind': 'triangle',
            'member': l.member,
            'from': l.fromM,
            'to': l.toM,
            'q0': l.kNPerMStart,
            'q1': l.kNPerMEnd,
          },
          PointMoment() => {
            'kind': 'moment',
            'member': l.member,
            'at': l.atM,
            'kNm': l.kNm,
          },
        },
    ],
    'path': path,
  };

  /// A drawing read back from the project, or an empty draft when the stored
  /// value is not a drawing this build understands.
  static LineDraft fromJson(Object? json) {
    if (json is! Map) return const LineDraft();
    double d(Object? v) => v is num ? v.toDouble() : 0;
    List<dynamic> listOf(Object? v) => v is List ? v : const [];
    final nodes = <LineNode>[
      for (final n in listOf(json['nodes']))
        if (n is Map)
          LineNode(
            x: d(n['x']),
            y: d(n['y']),
            // A support the file does not name is a refusal, not a free end.
            // Free solves: it produces a cantilever's moments, and they are not
            // the ones the file drew. The node index is named because the
            // reader's next question is which node.
            support: switch (n['support']) {
              final String s when SupportKind.values.any((k) => k.name == s) =>
                SupportKind.values.firstWhere((k) => k.name == s),
              final other => throw FormatException(
                'unknown support "$other" on a drawn node. The kinds are '
                '${SupportKind.values.map((k) => k.name).join(", ")}.',
              ),
            },
          ),
    ];
    final members = <LineMember>[
      for (final m in listOf(json['members']))
        if (m is Map)
          LineMember(i: (m['i'] as num).toInt(), j: (m['j'] as num).toInt()),
    ];
    final loads = <MemberLoad>[];
    for (final l in listOf(json['loads'])) {
      if (l is! Map) continue;
      final load = switch (l['kind']) {
        'point' => PointLoad(
          member: (l['member'] as num).toInt(),
          atM: d(l['at']),
          kN: d(l['kN']),
        ),
        'uniform' => UniformLoad(
          member: (l['member'] as num).toInt(),
          fromM: d(l['from']),
          toM: d(l['to']),
          kNPerM: d(l['kNPerM']),
        ),
        'triangle' => TriangularLoad(
          member: (l['member'] as num).toInt(),
          fromM: d(l['from']),
          toM: d(l['to']),
          kNPerMStart: d(l['q0']),
          kNPerMEnd: d(l['q1']),
        ),
        'moment' => PointMoment(
          member: (l['member'] as num).toInt(),
          atM: d(l['at']),
          kNm: d(l['kNm']),
        ),
        _ => null,
      };
      if (load != null) loads.add(load);
    }
    return LineDraft(
      nodes: nodes,
      members: members,
      loads: loads,
      path: [
        for (final i in listOf(json['path']))
          if (i is num) i.toInt(),
      ],
    );
  }

  /// Why this drawing cannot be solved yet, or null when it can.
  ///
  /// Said before the solve, because the answer to "no members" is not the
  /// engine's mechanism message: it is that there is nothing drawn yet.
  String? get refusal {
    if (nodes.isEmpty) return 'no nodes are drawn yet';
    if (members.isEmpty) return 'no members are drawn yet';
    final used = <int>{
      for (final m in members) ...[m.i, m.j],
    };
    final loose = [
      for (var i = 0; i < nodes.length; i++)
        if (!used.contains(i)) i + 1,
    ];
    if (loose.isNotEmpty) {
      return 'node ${loose.join(', ')} is not joined to a member';
    }
    return null;
  }

  /// The drawn line as a shape the rest of the screen already understands.
  LineShape? toShape() {
    if (refusal != null || members.isEmpty) return null;
    final chain = path.isEmpty
        ? [for (var i = 0; i < members.length; i++) i]
        : path;
    return LineShape(
      kind: LineShapeKind.simple,
      model: model,
      path: chain,
      sectionMember: sectionMember.clamp(0, members.length - 1),
      sectionM: sectionM,
      isTruss: members.every((m) => m.isTrussMember),
      supportsChanged: true,
    );
  }
}

/// The nodes of a drawn frame on a grid, so a finger lands on a node and not
/// beside it.
double snapToGrid(double v, {double step = 0.5}) =>
    (v / step).roundToDouble() * step;
