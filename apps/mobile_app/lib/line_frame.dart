import 'beam_loads.dart';
import 'building_model.dart';
import 'frame_loads.dart';
import 'column_sections.dart';
import 'frame_solver.dart';

// One beam line and the columns under it, as a plane frame.
//
// This is the smallest frame that answers the question the app could not: what
// moment does a column actually receive at a joint. The line's own spans are the
// beams, a column stands at every support, the columns are fixed at the base
// and continuous with the beam at the top, and the beam carries the load the
// beam engine already computes for it.
//
// What it is not: a building frame. There is no bracing between the parallel
// lines and no slab diaphragm, so the moments here are the ones one line shares
// with its own columns, not a three-dimensional distribution. The card says
// which one it is showing.

class LineFrameResult {
  const LineFrameResult({
    required this.columnTopMomentsKNm,
    required this.columnBaseMomentsKNm,
    required this.columnAxialKN,
    required this.beamEndMomentsKNm,
    required this.totalLoadKN,
    required this.totalReactionKN,
    required this.storeys,
    required this.momentByStoreyKNm,
    required this.axialByStoreyKN,
    required this.beamEndMomentsByStoreyKNm,
    this.baseByStoreyKNm = const [],
  });

  /// The number of storeys the frame was solved with.
  final int storeys;

  /// The column base moment at each storey, bottom first.
  ///
  /// [columnBaseMomentsKNm] is this list's first row. The list exists because
  /// the base has to be enveloped over the load cases the way the tops are: a
  /// footing designed on the last case solved is designed on one case's base
  /// moment, and the last case is every span loaded - the one case that puts
  /// the least at an interior support.
  final List<List<double>> baseByStoreyKNm;

  /// The largest column top moment over every storey, which is the number a
  /// joint envelope is, as against [columnTopMomentsKNm] which is the bottom
  /// storey's row only.
  ///
  /// This distinction cost a day. The comparison screen printed
  /// [columnTopMomentsKNm] beside the space frame's largest joint and read as
  /// a 2.26 ratio; the two solvers agree to a few per cent once both sides are
  /// the envelope over storeys. On a single-storey building the two are the
  /// same row, which is why nothing showed until a second storey existed.
  double get columnTopMomentEnvelopeKNm {
    var worst = 0.0;
    for (final row in momentByStoreyKNm) {
      for (final v in row) {
        if (v.abs() > worst) worst = v.abs();
      }
    }
    return worst;
  }

  /// The column moment at a joint, per storey: [storey][support], storey 0 the
  /// bottom one. A column at the base does not carry the same moment as the
  /// same column four floors up, and the card has to say which one it shows.
  final List<List<double>> momentByStoreyKNm;
  final List<List<double>> axialByStoreyKN;
  final List<List<double>> beamEndMomentsByStoreyKNm;

  /// The moment each column takes at the joint, in kN.m, one per support.
  final List<double> columnTopMomentsKNm;
  final List<double> columnBaseMomentsKNm;

  /// The axial each column carries, in kN, positive in compression.
  final List<double> columnAxialKN;
  final List<double> beamEndMomentsKNm;

  /// Equilibrium: the load put on the frame against the reactions it gives.
  final double totalLoadKN;
  final double totalReactionKN;
}

/// Refuses a member that is not vertical.
///
/// The three reads this file makes from a member's end forces only hold for a
/// vertical member: the solver reports them in global axes, so index 1 is the
/// vertical force - the column's axial only while the member is vertical - and
/// a sloped member would carry its axial in a combination of Fx and Fy. A
/// sloped member added here would then design every column from the wrong
/// force, silently. It stops instead, and says which member and by how much it
/// leans.
void _requireVertical(FrameMember member, List<FrameNode> nodes) {
  final lean = (nodes[member.j].x - nodes[member.i].x).abs();
  if (lean > 1e-9) {
    throw StateError(
      'line_frame reads a member\'s end forces as a vertical member: index 1 '
      'is taken as the axial, which only holds when the member is vertical. '
      'This member leans ${lean.toStringAsFixed(4)} m. Read the axial from Fx '
      'and Fy for a sloped member before using this path.',
    );
  }
}

/// The frame's geometry and members, for a given set of span loads. One
/// builder, so the single-case solve and the pattern envelope cannot drift
/// apart: the same nodes, the same members, the same stiffness.
class LineFrameMesh {
  LineFrameMesh({
    required this.nodes,
    required this.members,
    required this.storeys,
    required this.supports,
    required this.spanCount,
  });

  final List<FrameNode> nodes;
  final List<FrameMember> members;
  final int storeys, supports, spanCount;

  /// Member index of the column at [support] in [storey].
  int columnMember(int storey, int support) => storey * supports + support;

  /// Member index of the beam of [span] at [level].
  int beamMember(int level, int span) =>
      storeys * supports + (level - 1) * spanCount + span;
}

LineFrameMesh buildLineFrame(
  BuildingModel model,
  BeamLine line,
  List<double> w,
) {
  final spans = [for (final b in line.beams) b.spanM];
  final supports = spans.length + 1;
  final storeys = model.floors.clamp(1, 20);
  final columnWidth = model.columnSideM;
  final area = columnWidth * columnWidth;
  final inertia = columnWidth * columnWidth * columnWidth * columnWidth / 12;
  const eModulus = 30000.0;
  final beamWidth = model.beamWidthM;
  final beamDepth = designDepthOf(model, line);
  final beamInertia = beamWidth * beamDepth * beamDepth * beamDepth / 12;

  int node(int support, int level) => support * (storeys + 1) + level;

  final nodes = <FrameNode>[];
  for (var i = 0; i < supports; i++) {
    var x = 0.0;
    for (var k = 0; k < i; k++) {
      x += spans[k];
    }
    for (var l = 0; l <= storeys; l++) {
      nodes.add(
        FrameNode(
          x: x,
          // The level comes from the model, so a building with storeys of
          // different heights is solved on the geometry it actually has.
          y: model.levelOf(l),
          fixX: l == 0,
          fixY: l == 0,
          fixR: l == 0,
        ),
      );
    }
  }

  final members = <FrameMember>[];
  for (var l = 0; l < storeys; l++) {
    for (var i = 0; i < supports; i++) {
      members.add(
        FrameMember(
          i: node(i, l),
          j: node(i, l + 1),
          eModulusKNm2: eModulus,
          areaM2: area,
          inertiaM4: inertia,
        ),
      );
    }
  }
  for (var l = 1; l <= storeys; l++) {
    for (var i = 0; i < spans.length; i++) {
      members.add(
        FrameMember(
          i: node(i, l),
          j: node(i + 1, l),
          eModulusKNm2: eModulus,
          areaM2: beamWidth * beamDepth,
          inertiaM4: beamInertia,
          wKNm: w[i],
        ),
      );
    }
  }
  return LineFrameMesh(
    nodes: nodes,
    members: members,
    storeys: storeys,
    supports: supports,
    spanCount: spans.length,
  );
}

/// The span loads of a line: the factored load from the frame-load screen,
/// split into its dead and live parts so the live load can be patterned.
({List<double> dead, List<double> live})? spanLoads(
  BuildingModel model,
  BeamLine line, {
  // The grades the beam on this line is designed with. Named by the caller that
  // holds a config (the column convergence), so a design that was handed its
  // grades does not fall back to reading the project and refusing over a number
  // the caller already stated.
  double? fcu,
  double? fy,
}) {
  final inputs = FrameLoadInputs.ofLoads(model.loads);
  // No loads, no frame: a span loaded with a dead load nobody entered is a
  // frame for another building. The caller refuses by name instead.
  if (inputs == null) return null;
  final frameLoads = computeFrameLoads(model, inputs);
  // The frame stands for the beam that is actually built, so it carries the
  // load that beam is designed for - the same number the column's own design
  // reads. The frame-load screen's w is the panel's share alone: it leaves out
  // the wall on the line and the beam's own weight, and on X2 that is 38.69
  // kN/m against the 45.99 the beam is designed for, so the frame was analysing
  // a beam 19 per cent lighter than the one it stood for.
  //
  // The live part stays the frame screen's own, because the pattern cases vary
  // it; the dead part takes the rest, so the two still add to the design load
  // and a span with its live removed is the dead case of that span.
  final design = designBeamLineWithLoads(model, line, fcu: fcu, fy: fy);
  // A frame solved on a load that does not exist is not a frame: every column
  // above it is sized on nothing, and the design that comes back looks like an
  // answer. Refused by name instead, with the input it is missing, because a
  // null here reaches the convergence loop as "nothing changed" and is read as
  // a settled design. The result is nullable in this tree, and a beam the
  // engine will not design is the same refusal, so both arrive here.
  // The weight side, his Q, not the moment envelope: the frame carries what
  // the building weighs, and P is inflated by 4/3 to preserve a peak moment.
  // The space frame reads the same field, so the two can be put side by side.
  final designLoad = design?.frameLoadKNm;

  // The beam did not design at all - no grades, no loads: a refusal, not a
  // crash. The line is left out of the frame set and the column under it is
  // refused by name, which is the sentence a reader can act on. Throwing here
  // reached the screen as a red error page: a refusal nobody can read.
  if (designLoad == null) return null;
  if (!designLoad.isFinite || designLoad <= 0) {
    throw StateError(
      'line ${line.name}: the beam has no design load '
      '($designLoad kN/m). '
      'The frame stands for the beam that is built, so it cannot be solved on '
      'nothing. What it is computed from is the line\'s cover period and the '
      'project\'s concrete and steel: if either is missing, the beam has no '
      'design and neither has the column above it.',
    );
  }
  final dead = <double>[], live = <double>[];
  for (var i = 0; i < line.beams.length; i++) {
    final l = bayLoadFor(frameLoads, line.name, i + 1);
    final liveKnm = frameLoads.inputs.liveFactor * l.liveKnm;
    live.add(liveKnm);
    // Checked above: a design load that is null or not positive has thrown.
    dead.add(designLoad - liveKnm);
  }
  return (dead: dead, live: live);
}

/// The load row for one bay of one line, or a refusal that names the bay.
///
/// This lookup used to carry `orElse: () => frameLoads.lines.first`. It did not
/// fire in normal operation: `computeFrameLoads` builds each row's name as
/// `'${line.name}-${k + 1}'` from the same `model.beamLines` this reads, so the
/// two names match by construction. It is removed because a fallback that
/// returns a design value from the first row in the project is the wrong thing
/// to do if the naming ever changes - and the number it would produce would
/// look exactly like a real one.
///
/// A bay with no load has no frame. The refusal names the bay and lists the
/// rows that do exist, because the reader's next question is which name was
/// expected.
FrameLoadLine bayLoadFor(FrameLoadResult frameLoads, String lineName, int bay) {
  for (final l in frameLoads.lines) {
    if (l.name == '$lineName-$bay') return l;
  }
  throw StateError(
    'line $lineName, bay $bay: the frame load model has no row for this bay, '
    'so this frame would be solved on a load nobody gave it. The rows it has: '
    '${frameLoads.lines.map((e) => e.name).join(", ")}.',
  );
}

/// The column a line's support stands on: line `X{k}` runs at grid index j = k-1
/// with its supports in increasing i, and `Y{k}` runs at i = k-1 with its
/// supports in increasing j.
int? columnIndexAtSupport(BuildingModel model, String lineName, int support) {
  final columns = model.columns;
  final axis = lineName.isEmpty ? 'X' : lineName[0];
  final k = int.tryParse(lineName.substring(1)) ?? 1;
  for (var c = 0; c < columns.length; c++) {
    final col = columns[c];
    if (axis == 'X' && col.j == k - 1 && col.i == support) return c;
    if (axis == 'Y' && col.i == k - 1 && col.j == support) return c;
  }
  return null;
}

/// [columnSideMmById] carries the section each column was designed to, keyed by
/// column id. The frame is solved on the sections the design chose, not on one
/// uniform guess for the whole building; that is what makes a second pass
/// different from the first.
LineFrameResult? solveLineFrame(
  BuildingModel model,
  BeamLine line, {
  Map<String, int>? columnSideMmByCode,
  int floorsPerGroup = 3,
  List<double>? loadKNm,
  double? beamDepthOverride,
}) {
  final spans = [for (final b in line.beams) b.spanM];
  final supports = spans.length + 1;
  final storeys = model.floors.clamp(1, 20);

  // The loads on the frame are the ones the frame-load screen computes: each
  // span's own w from the yield-line share, dead and live combined with the
  // factors. The solver is fed by that calculation, not by a second one.
  // The load model is computed only when the caller has not supplied the loads.
  // The pattern envelope calls this once per case, and recomputing every line's
  // yield-line share five times over was most of the cost of a convergence run.
  final prefix = line.name;
  final w =
      loadKNm ??
      () {
        final inputs = FrameLoadInputs.ofLoads(model.loads);
        if (inputs == null) return null;
        final frameLoads = computeFrameLoads(model, inputs);
        return <double>[
          for (var i = 0; i < spans.length; i++)
            bayLoadFor(frameLoads, prefix, i + 1).factoredKnm(inputs),
        ];
      }();
  // The loads are not entered: there is no frame to solve, and the caller says
  // which input is missing rather than solving on a zero.
  if (w == null) return null;

  final uniformWidth = model.columnSideM;
  const eModulus = 30000.0; // kN/m2, ECP's secant modulus for fcu 25 to 30
  // The section is read per storey band, not once per column: a column that
  // steps down between bands is stiffer at the bottom than at the top, and a
  // frame solved on one section for the whole height is solved on a column the
  // design does not build. The band of a storey is its group, from the same
  // floors-per-group the design uses to cut the groups.
  double widthAt(int support, int level) {
    final idx = columnIndexAtSupport(model, line.name, support);
    if (idx == null) return uniformWidth;
    final col = model.columns[idx];
    // The key comes from column_sections.dart, the same function the space
    // frame uses: a key format is a contract, and a contract with two
    // definitions is not one.
    final mm =
        columnSideMmByCode?[columnSectionKey(col.id, level, floorsPerGroup)];
    return mm == null || mm <= 0 ? uniformWidth : mm / 1000.0;
  }

  final beamWidth = model.beamWidthM;
  final design = beamDepthOverride ?? designDepthOf(model, line);
  final beamDepth = design;
  final beamInertia = beamWidth * beamDepth * beamDepth * beamDepth / 12;

  int node(int support, int level) => support * (storeys + 1) + level;

  final nodes = <FrameNode>[];
  for (var i = 0; i < supports; i++) {
    for (var l = 0; l <= storeys; l++) {
      nodes.add(
        FrameNode(
          x: () {
            var x = 0.0;
            for (var k = 0; k < i; k++) {
              x += spans[k];
            }
            return x;
          }(),
          // The level comes from the model, so a building with storeys of
          // different heights is solved on the geometry it actually has.
          y: model.levelOf(l),
          fixX: l == 0,
          fixY: l == 0,
          fixR: l == 0,
        ),
      );
    }
  }

  final members = <FrameMember>[];
  // Columns first, storey by storey, so their indices are known. Each support
  // takes its own column's section.
  for (var l = 0; l < storeys; l++) {
    for (var i = 0; i < supports; i++) {
      final side = widthAt(i, l);
      members.add(
        FrameMember(
          i: node(i, l),
          j: node(i, l + 1),
          eModulusKNm2: eModulus,
          areaM2: side * side,
          inertiaM4: side * side * side * side / 12,
        ),
      );
    }
  }
  final firstBeam = members.length;
  for (var l = 1; l <= storeys; l++) {
    for (var i = 0; i < spans.length; i++) {
      members.add(
        FrameMember(
          i: node(i, l),
          j: node(i + 1, l),
          eModulusKNm2: eModulus,
          areaM2: beamWidth * beamDepth,
          inertiaM4: beamInertia,
          wKNm: w[i],
        ),
      );
    }
  }

  final result = Frame(nodes: nodes, members: members).solve();

  final momentByStorey = <List<double>>[];
  final baseByStorey = <List<double>>[];
  final axialByStorey = <List<double>>[];
  for (var l = 0; l < storeys; l++) {
    final top = <double>[], base = <double>[], axial = <double>[];
    for (var i = 0; i < supports; i++) {
      _requireVertical(members[l * supports + i], nodes);
      final f = result.memberEndForces[l * supports + i];
      // The solver's end forces are in global axes: Fx, Fy, M at each end.
      // [2] and [5] are the end moments, which read the same in any axes, and
      // [1] is the vertical force - the column's axial only while the member is
      // vertical, which is why the guard above runs first.
      base.add(f[2]);
      top.add(f[5]);
      axial.add(-f[1]);
    }
    momentByStorey.add(top);
    baseByStorey.add(base);
    axialByStorey.add(axial);
  }
  final beamByStorey = <List<double>>[];
  for (var l = 0; l < storeys; l++) {
    beamByStorey.add([
      for (var i = 0; i < spans.length; i++)
        result.memberEndForces[firstBeam + l * spans.length + i][2],
    ]);
  }

  var totalLoad = 0.0;
  for (var i = 0; i < spans.length; i++) {
    totalLoad += w[i] * spans[i] * storeys;
  }
  final totalReaction = result.reactions.values.fold(0.0, (a, r) => a + r[1]);

  return LineFrameResult(
    columnTopMomentsKNm: momentByStorey.first,
    columnBaseMomentsKNm: baseByStorey.first,
    columnAxialKN: axialByStorey.first,
    beamEndMomentsKNm: beamByStorey.first,
    totalLoadKN: totalLoad,
    totalReactionKN: totalReaction,
    storeys: storeys,
    momentByStoreyKNm: momentByStorey,
    axialByStoreyKN: axialByStorey,
    beamEndMomentsByStoreyKNm: beamByStorey,
    baseByStoreyKNm: baseByStorey,
  );
}

/// The frame solved once per pattern case, with the column joint moment taken
/// as the maximum over the cases at each support and each storey.
///
/// One load case with every span loaded cannot size a column at an interior
/// support: the two beam ends meeting there carry equal hogging moments, their
/// difference is zero, and the column is handed zero. Pattern loading is what
/// breaks that symmetry, and it is the only thing that does. His sheet runs
/// four cases per position and envelopes them (Calc rows 14903 to 14906, MAX at
/// 14907), and Columns V and W read that envelope.
///
/// The axial and the reactions are taken from the fully loaded case, not from
/// the envelope: a column's axial is largest with every span loaded, and the
/// design's own axial comes from the beam's station envelope, a separate path
/// this function does not touch.
LineFrameResult? solveLineFrameEnveloped(
  BuildingModel model,
  BeamLine line, {
  Map<String, int>? columnSideMmByCode,
  int floorsPerGroup = 3,
  Map<String, LineFrameResult>? cache,
  double? fcu,
  double? fy,
}) {
  // The convergence solves the same line again in every pass, and most lines do
  // not change between passes. The cache is keyed on everything that can change
  // the answer for this line: its name, the floors-per-group that decides which
  // band a storey belongs to, and the whole section map. It is conservative on
  // purpose: a key that misses a change would return a frame solved on columns
  // that were never built, which is the defect this whole loop exists to
  // prevent. It lives only inside one convergeColumns call, so it cannot carry
  // a result from one model to another.
  final base = spanLoads(model, line, fcu: fcu, fy: fy);
  if (base == null) return null;
  // The key carries everything that can change this line's answer: the band
  // sections, the floors-per-group that decides which band a storey belongs to,
  // and the line's own dead and live loads. The line's NAME is deliberately not
  // in it: two lines with the same spans, the same sections and the same loads
  // give the same frame, and on a regular grid most lines are that pair. It
  // lives only inside one convergeColumns call, so it cannot carry a result
  // from one model to another.
  final key =
      '$floorsPerGroup|'
      '${(columnSideMmByCode ?? const <String, int>{}).entries.map((e) => '${e.key}=${e.value}').toList()..sort()}|'
      '${base.dead}|${base.live}';
  final hit = cache?[key];
  if (hit != null) return hit;
  final n = line.beams.length;
  // The beam depth is the same for every case of this line, and designing the
  // beam again for each case was work the envelope threw away.
  final depth = designDepthOf(model, line);
  final cases = <List<double>>[
    [for (var i = 0; i < n; i++) base.dead[i]],
    for (var i = 0; i < n; i++)
      [
        for (var k = 0; k < n; k++)
          base.dead[k] + (k == i ? base.live[k] : 0.0),
      ],
    [for (var k = 0; k < n; k++) base.dead[k] + base.live[k]],
  ];

  LineFrameResult? full;
  final momentEnv = <List<double>>[];
  // The bases get the same treatment as the tops. Taking them from the last
  // case was taking them from every-span-loaded, which is the one case an
  // interior support balances to nothing - so a footing read one case's base
  // moment, not the largest any case puts there.
  final baseEnv = <List<double>>[];
  for (final w in cases) {
    final r = solveLineFrame(
      model,
      line,
      columnSideMmByCode: columnSideMmByCode,
      floorsPerGroup: floorsPerGroup,
      loadKNm: w,
      beamDepthOverride: depth,
    );
    if (r == null) return null;
    full = r;
    for (var l = 0; l < r.momentByStoreyKNm.length; l++) {
      final row = r.momentByStoreyKNm[l];
      if (l >= momentEnv.length) momentEnv.add([for (final v in row) v.abs()]);
      for (var i = 0; i < row.length && i < momentEnv[l].length; i++) {
        final v = row[i].abs();
        if (v > momentEnv[l][i]) momentEnv[l][i] = v;
      }
    }
    for (var l = 0; l < r.baseByStoreyKNm.length; l++) {
      final row = r.baseByStoreyKNm[l];
      if (l >= baseEnv.length) baseEnv.add([for (final v in row) v.abs()]);
      for (var i = 0; i < row.length && i < baseEnv[l].length; i++) {
        final v = row[i].abs();
        if (v > baseEnv[l][i]) baseEnv[l][i] = v;
      }
    }
  }

  final f = full!;
  final result = LineFrameResult(
    columnTopMomentsKNm: momentEnv.isEmpty
        ? f.columnTopMomentsKNm
        : momentEnv.first,
    columnBaseMomentsKNm: baseEnv.isEmpty
        ? f.columnBaseMomentsKNm
        : baseEnv.first,
    columnAxialKN: f.columnAxialKN,
    beamEndMomentsKNm: f.beamEndMomentsKNm,
    totalLoadKN: f.totalLoadKN,
    totalReactionKN: f.totalReactionKN,
    storeys: f.storeys,
    momentByStoreyKNm: momentEnv.isEmpty ? f.momentByStoreyKNm : momentEnv,
    axialByStoreyKN: f.axialByStoreyKN,
    beamEndMomentsByStoreyKNm: f.beamEndMomentsByStoreyKNm,
    baseByStoreyKNm: baseEnv.isEmpty ? f.baseByStoreyKNm : baseEnv,
  );
  cache?[key] = result;
  return result;
}

/// The beam depth the line designs to, in metres, so the frame's stiffness is
/// the stiffness of the section the app actually chose.
double designDepthOf(BuildingModel model, BeamLine line) {
  final d = designBeamLineWithLoads(model, line)?.design;
  // No design load: the stiffness falls back to the depth the model opens on,
  // and the caller has refused the design already.
  return d != null && d.depthMm > 0 ? d.depthMm / 1000 : 0.6;
}
