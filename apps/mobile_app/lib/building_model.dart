// The project model: the one place the geometry and the loads live, so every
// screen reads the same numbers and no screen keeps its own copy.
//
// It starts from what his workbook actually carries: a grid of spans in two
// directions, and a column at each intersection. What his file does not carry
// is connectivity, so the tributary area is computed here by geometry, and the
// area his schedule states for each column is kept beside it as the check.

import 'beam_loads.dart';
import 'design/site_geometry.dart';
import 'slab_load_distribution.dart';
import 'layout_engine.dart';
import 'load_model.dart';

class ColumnNode {
  const ColumnNode({
    required this.id,
    required this.i,
    required this.j,
    required this.xM,
    required this.yM,
    required this.tributaryM2,
    required this.kind,
  });

  final String id;
  final int i, j; // grid index in X and Y
  final double xM, yM; // position, metres
  final double tributaryM2; // computed by geometry, not read from a file
  final String kind; // corner, edge, interior

  bool get isCorner => kind == 'corner';
  bool get isEdge => kind == 'edge';
}

class PanelNode {
  const PanelNode({
    required this.id,
    required this.i,
    required this.j,
    required this.x0,
    required this.x1,
    required this.y0,
    required this.y1,
    required this.areaM2,
    required this.loadKN,
  });
  final String id;
  final int i, j;
  final double x0, x1, y0, y1;
  final double areaM2;

  /// What the panel carries, or null while the project has no design load: a
  /// panel with a load of zero would print as a panel carrying nothing.
  final double? loadKN;
}

class BeamNode {
  const BeamNode({
    required this.id,
    required this.axis,
    required this.spanM,
    required this.tributaryWidthM,
    required this.lineLoadKNm,
    this.slabMomentKNm,
    this.slabShearKNm,
    this.fromPanels = false,
  });
  final String id;
  final String axis;
  final double spanM;
  final double tributaryWidthM;

  /// The load that reaches the frame and the columns, kN/m: his Beams!Q, the
  /// shear-equivalent share of the panels beside this span. It is the share
  /// rather than the tributary width times the areal load, because the slab is
  /// two-way and the full tributary in both directions counts the floor twice.
  ///
  /// Null while the project has no design load.
  final double? lineLoadKNm;

  /// His Beams!P on this span, the moment-equivalent share, which is what the
  /// beam's moment is designed on. Null with [lineLoadKNm].
  final double? slabMomentKNm;

  /// His Beams!Q on this span, the same number as [lineLoadKNm] where both are
  /// computed, kept so the shear side reads the rule directly.
  final double? slabShearKNm;

  /// False when no panel touches the span: the shares are then absent rather
  /// than zero, and a caller can say the line carries no slab.
  final bool fromPanels;

  /// The moment a fully loaded simple span carries, w L² / 8, which is the
  /// number the beam design will start from. Null with the line load.
  double? get simpleMomentKNm {
    // The moment is designed on his P, not on the shear share that reaches the
    // columns: two different equivalent loads for two different jobs.
    final w = slabMomentKNm ?? lineLoadKNm;
    return w == null ? null : w * spanM * spanM / 8;
  }
}

/// A wall the project holds: a straight run in plan, the thickness it stands
/// at, and how high it goes.
///
/// The model carries no size for walls yet, so [BuildingModel.walls] is null
/// until something fills it. Nothing here invents a wall: a screen that draws
/// walls draws the ones the project has, and a model without them draws none.
class WallNode {
  const WallNode({
    required this.id,
    required this.x0,
    required this.y0,
    required this.x1,
    required this.y1,
    required this.thicknessM,
    required this.heightM,
    this.floor,
  });

  final String id;

  /// The run, in plan, in metres: from (x0, y0) to (x1, y1). A wall is axis
  /// aligned, so one of the two differences is zero.
  final double x0, y0, x1, y1;
  final double thicknessM;
  final double heightM;

  /// The storey this wall stands on, 0 for the lowest, or null when nobody
  /// said. A wall is drawn on the storey it was drawn on: the same wall on the
  /// ground floor and on the fourth are two walls, and a picture that stands a
  /// wall on every storey puts walls in a building that does not have them.
  /// Null is a model that does not say, and it keeps the old drawing: the wall
  /// stands on every storey rather than nowhere.
  final int? floor;
}

/// A footing the project holds: where it sits in plan, and the footprint and
/// depth it was designed to.
///
/// As with walls, this is null on a model that has no footings rather than a
/// made-up default, so a drawing can say what it does not know.
class FootingNode {
  const FootingNode({
    required this.id,
    required this.xM,
    required this.yM,
    required this.widthM,
    required this.lengthM,
    required this.depthM,
    this.columnId,
  });

  final String id;

  /// The column this footing resolves to, or null when its own code names a
  /// column the model does not have. The field exists so that anything
  /// downstream can tell "no column" from "wrong place" without re-parsing a
  /// code string, and a pad with no column is not drawn at all.
  final String? columnId;

  /// The centre of the footing, in plan, in metres.
  final double xM, yM;
  final double widthM, lengthM, depthM;

  double get x0 => xM - widthM / 2;
  double get x1 => xM + widthM / 2;
  double get y0 => yM - lengthM / 2;
  double get y1 => yM + lengthM / 2;
}

/// A hole in the floors: a light well, a stair shaft, a riser shaft.
///
/// It belongs to the building and not to the site: the ground has no hole in
/// it, the floors do. The polygon is in the site's own coordinates, the floors
/// it opens through are counted from the ground, and its [id] is the key an
/// edit holds on to - matching a hole by its corners breaks the first time a
/// corner moves.
class BuildingOpening {
  const BuildingOpening({
    required this.id,
    required this.points,
    required this.fromFloor,
    this.toFloor,
    this.kind = OpeningKind.lightwell,
  });

  final String id;

  /// The hole in plan, in the site's metres, counter-clockwise.
  final List<(double, double)> points;
  final int fromFloor;

  /// The last floor it opens through, or null for every floor above
  /// [fromFloor]. Null rather than a sentinel like 999: a floor count is his.
  final int? toFloor;
  final OpeningKind kind;

  bool covers(int floor) =>
      floor >= fromFloor && (toFloor == null || floor <= toFloor!);

  Map<String, dynamic> toJson() => {
    'id': id,
    'points': [
      for (final p in points) [p.$1, p.$2],
    ],
    'fromFloor': fromFloor,
    'toFloor': toFloor,
    'kind': kind.name,
  };

  static BuildingOpening fromJson(Map<String, dynamic> j) => BuildingOpening(
    id: j['id'] as String,
    points: [
      for (final p in (j['points'] as List))
        (((p as List)[0] as num).toDouble(), (p[1] as num).toDouble()),
    ],
    fromFloor: (j['fromFloor'] as num).toInt(),
    toFloor: (j['toFloor'] as num?)?.toInt(),
    kind: switch (j['kind']) {
      'stair' => OpeningKind.stair,
      'shaft' => OpeningKind.shaft,
      _ => OpeningKind.lightwell,
    },
  );
}

/// A member the plan drew: the run it makes between two columns.
///
/// The grid's beams are generated from the spans, one per bay per line. This is
/// the other kind: a member whose ends are where he put them, which is what a
/// column off the grid needs to be reachable at all.
class DrawnBeam {
  const DrawnBeam({
    required this.id,
    required this.x0,
    required this.y0,
    required this.x1,
    required this.y1,
  });

  final String id;
  final double x0, y0, x1, y1;
}

/// A column the plan placed by hand: where it stands and the ground it carries.
///
/// It is a column of the building - the drawing places it, the 3D draws it and
/// the footing schedule sees it - but it is not in [BuildingModel.columns],
/// because that list is the grid and every entry in it has a frame. A column
/// off the grid has no frame, and the column engine reads one from the grid
/// indices; giving it the nearest frame would be the app choosing which frame
/// carries his column.
class DrawnColumn {
  const DrawnColumn({
    required this.id,
    required this.xM,
    required this.yM,
    required this.cellM2,
    required this.kind,
  });

  final String id;
  final double xM, yM;

  /// The area of its cell: the plot closer to this column than to any other.
  final double cellM2;

  /// corner, edge or interior, read from where it stands on the plot.
  final String kind;
}

enum OpeningKind { lightwell, stair, shaft }

/// The concrete's own weight, kN/m3, where a section's own weight is taken.
const double kConcreteKnm3 = 25.0;

class BuildingModel {
  BuildingModel({
    List<double>? xSpans,
    List<double>? ySpans,
    // Deprecated in practice, and kept only until BuildingModel is next opened
    // for its own sake: the model's loads are the one source of the design
    // load, and a number handed in here is checked against them rather than
    // used. A recipe that passes one that disagrees is refused by name - and a
    // refusal that reads as an empty sweep is how a cycle guard looked dead for
    // a day: every model built with `designLoadKnm2: 35` refused, passes 0,
    // cycles empty, and the loop was fine all along. Pass a LoadModel.
    double? designLoadKnm2,
    LoadModel? loads,
    this.floors = 5,
    this.storeyHeightM = 3.1,
    this.storeyHeights,
    this.columnSideM = 0.50,
    this.beamWidthM = 0.25,
    this.slabThicknessM = 0.14,
    this.stairI,
    this.stairJ,
    this.walls,
    this.columnSectionsMm = const {},
    this.beamWidthMmPerLine = const {},
    this.footings,
    this.site,
    this.openings = const [],
    this.explicitColumns,
    this.drawnColumns,
    this.drawnBeams,
  }) : xSpans = xSpans ?? const [5, 5, 5],
       ySpans = ySpans ?? const [6, 6],
       loads = loads ?? LoadModel.reference(),
       // A design load handed in beside the loads is checked against them, not
       // stored beside them. A model that holds a number and a set of loads
       // that disagree is two answers to one question, and the element
       // designed from it inherits whichever one its author happened to read.
       designLoadConflict =
           designLoadKnm2 != null &&
               (loads ?? LoadModel.reference()).factoredKnm2 != null &&
               (designLoadKnm2 - (loads ?? LoadModel.reference()).factoredKnm2!)
                       .abs() >
                   1e-6
           ? 'it was given ${designLoadKnm2.toStringAsFixed(3)} kN/m2 and its '
                 'loads give '
                 '${(loads ?? LoadModel.reference()).factoredKnm2!.toStringAsFixed(3)}'
           : null;

  /// A copy of this building with the named fields replaced.
  ///
  /// Added so a test can hold one building and change one input - the slab
  /// thickness - and see what the chain does with it. It changes no existing
  /// behaviour: nothing calls it, and the constructor's own checks still run,
  /// including the one that refuses a design load its loads do not produce.
  BuildingModel copyWith({LoadModel? loads, double? slabThicknessM}) =>
      BuildingModel(
        xSpans: xSpans,
        ySpans: ySpans,
        loads: loads ?? this.loads,
        floors: floors,
        storeyHeightM: storeyHeightM,
        storeyHeights: storeyHeights,
        columnSideM: columnSideM,
        beamWidthM: beamWidthM,
        slabThicknessM: slabThicknessM ?? this.slabThicknessM,
        stairI: stairI,
        stairJ: stairJ,
        walls: walls,
        columnSectionsMm: columnSectionsMm,
        beamWidthMmPerLine: beamWidthMmPerLine,
        footings: footings,
        site: site,
        openings: openings,
        explicitColumns: explicitColumns,
        drawnColumns: drawnColumns,
        drawnBeams: drawnBeams,
      );

  /// The project's one load model. A typed areal figure does not stand on its
  /// own any more: the design load is this model's own factored result.
  final LoadModel loads;

  /// Set when a design load was handed in that its loads do not produce. The
  /// design refuses on it, with this sentence, rather than choosing between the
  /// two numbers.
  final String? designLoadConflict;

  /// The clear spans between grid lines, in metres, in each direction.
  final List<double> xSpans;
  final List<double> ySpans;

  /// The design areal load the columns carry: the loads' own factored result,
  /// never a stored number. Null while a load is missing, or while the model
  /// was given a design load its loads do not produce.
  double? get designLoadKnm2 =>
      designLoadConflict != null ? null : loads.factoredKnm2;

  /// Why there is no design load, in one sentence, or null when there is one.
  String? get designLoadMissing {
    if (designLoadConflict != null) {
      return 'the design load and the loads disagree: $designLoadConflict';
    }
    if (!loads.complete) {
      return 'the project has no ${loads.missing.join(" and ")}';
    }
    return null;
  }

  /// The section each column is designed to, when a design has run: one entry
  /// per column per storey, because a column that steps down with height is two
  /// sections and not one. The drawing reads this; the single [columnSideM] is
  /// only what the screen opens on, and a picture drawn on it is a picture of a
  /// building that was never designed.
  final Map<String, (double, double)> columnSectionsMm;

  /// The width each beam line is designed to, by line name. [beamDepthPerLine]
  /// already carries the depths; this is the other half of the section.
  final Map<String, double> beamWidthMmPerLine;

  /// The walls and the footings the project holds, when it holds any. Null, not
  /// empty, when the project has none: a screen draws what is here and says so
  /// when it is not.
  final List<WallNode>? walls;
  final List<FootingNode>? footings;

  /// The plot the building stands on, as the project stores it: the outline,
  /// the setbacks and the datum. Null means the rectangle the spans make, which
  /// is what every project had before the site existed.
  final SiteModel? site;

  /// The site as geometry: his polygon when he drew one, the rectangle from his
  /// spans when he did not, with every setback pushed in. Everything that places
  /// or clips a column reads this, so a column outside the buildable polygon is
  /// not in the model at all.
  SiteGeometry? get siteGeometry => _siteGeometry ??= site != null
      ? SiteGeometry.of(site!)
      : SiteGeometry.of(SiteModel.rectangle(widthM: widthM, depthM: depthM));
  SiteGeometry? _siteGeometry;

  /// Openings in the slab (a light well, a shaft). A column inside one is not a
  /// column: it is removed from the model.
  final List<List<SitePoint>> openings;

  /// The columns the plan placed by hand, with their cells. Null when the
  /// drawing placed none, and then the grid's own columns are the whole list.
  /// The 3D draws these where he put them, and the screens say the source: a
  /// model that silently switched from the grid to the drawing would be a
  /// building nobody can name.
  final List<DrawnColumn>? drawnColumns;

  /// The members the plan drew. Null when it drew none, and then every member
  /// in the building is a grid beam generated from the spans.
  final List<DrawnBeam>? drawnBeams;

  /// The columns the site layout put down, when a grid was taken from it. A grid
  /// the engine placed on a plot that is not a rectangle cannot be written as
  /// two lists of spans, so the columns themselves are what the model keeps.
  final List<ColumnNode>? explicitColumns;

  /// The wall line load on an exterior beam line, kN/m. His Loads C43 gives
  /// 11.024, and his Beams sheet adds it, factored, to every exterior line.
  ///
  /// It is not a constant here any more: it is the wall's weight per square
  /// metre times the height it stands in, the same product the load chain uses.
  /// A wall weighed twice, differently, in two modules is a number nobody can
  /// trust.
  double get wallLoadKNm => loads.wallKnm;

  /// His dead-load factor, Tables C9, from the load model and nowhere else.
  double get deadFactor => loads.deadFactor;

  /// The sections the drawing uses, and his to set. They open on the numbers
  /// from his own workbook - his column schedule gives 500 x 500 for the lower
  /// group, his 3D summary block gives 250 mm beam width and a 140 mm slab - and
  /// they are inputs, not constants: a dimension on the drawing that he did not
  /// enter is a design decision the app made for him.
  final double columnSideM;
  final double beamWidthM;

  /// The beam depth the engine designs for the heaviest line in this model, in
  /// metres. It is computed from the model's own spans and loads, so changing a
  /// span or a floor changes the depth everywhere it is drawn, with no rebuild.
  /// The provisional 700 mm from his workbook is used only if no line can be
  /// sized, and the screens say when that happened.
  double get beamDepthM {
    final depths = beamDepthPerLine;
    final deepest = depths.values.fold(0.0, (a, b) => b > a ? b : a);
    return deepest > 0 ? deepest / 1000 : 0.70;
  }

  /// The depth each line was designed to, in mm, by line name. A line that
  /// could not be sized is absent rather than zero, so nothing reads it as a
  /// section.
  Map<String, double> get beamDepthPerLine {
    final out = <String, double>{};
    for (final line in beamLines) {
      final line_ = designBeamLineWithLoads(this, line);
      if (line_ == null) continue;
      final d = line_.design;
      if (d.depthMm > 0) out[line.name] = d.depthMm;
    }
    return out;
  }

  /// True only when no line could be sized and the provisional 700 mm is what
  /// is being drawn, so a screen can say which it is showing.
  bool get beamDepthIsProvisional => beamDepthPerLine.isEmpty;

  /// The depth each line was designed to, in metres, by line name.
  ///
  /// The chain and the frame both need this and neither may build its own: the
  /// frame used to weigh every line at the deepest line's depth, and the two
  /// numbers ended up 61% apart on the same building.
  Map<String, double> get beamDepthPerLineM => {
    for (final e in beamDepthPerLine.entries) e.key: e.value / 1000,
  };

  /// One beam line's own weight, in kN per metre of its length.
  ///
  /// The depth is the line's own, from the design that sized it, and a line the
  /// design could not size falls back to the provisional depth. The slab is
  /// deducted: the floor already carries that concrete, and taking the full
  /// depth puts it in twice.
  ///
  /// One law, called by the frame and by the chain. Two copies of this
  /// arithmetic is how the frame came to weigh every line at the deepest line's
  /// depth with no slab deducted - 406.9 kN of beam a floor against the chain's
  /// 252.375 - and every joint load and column moment sits on that number.
  double beamSelfWeightKnm(
    String lineName, {
    Map<String, double>? depthPerLineM,
  }) =>
      beamSelfWeightKnmAtDepth((depthPerLineM?[lineName] ?? beamDepthM) * 1000);

  /// The same law for a depth that is not a line's: the beam design sizes its
  /// own section in a loop, and the weight of the depth it is trying has to be
  /// the weight the chain and the frame will use for the depth it settles on.
  double beamSelfWeightKnmAtDepth(double depthMm) {
    final net = depthMm / 1000 - slabThicknessM;
    return net <= 0 ? 0 : beamWidthM * net * kConcreteKnm3;
  }

  /// The net depth below the slab, in metres, for one line.
  double beamNetDepthM(String lineName, {Map<String, double>? depthPerLineM}) {
    final depthM = depthPerLineM?[lineName] ?? beamDepthM;
    final net = depthM - slabThicknessM;
    return net <= 0 ? 0 : net;
  }

  /// The slab thickness, his to set. It opens on the 140 mm his 3D summary
  /// block states.
  final double slabThicknessM;

  /// The bay he marked for the stair, by its two grid indices. Null when he has
  /// marked none: a drawing shows what is here and says so when it is not.
  ///
  /// The stair is his. The app places none, and the drawing shows the opening
  /// where he put it - not a stair the app designed.
  final int? stairI;
  final int? stairJ;

  /// True when the mark names a bay this grid actually has.
  bool get hasStair =>
      stairI != null &&
      stairJ != null &&
      stairI! >= 0 &&
      stairJ! >= 0 &&
      stairI! < xSpans.length &&
      stairJ! < ySpans.length;

  /// The marked bay in plan, in metres: (x0, y0, x1, y1). Null when he marked
  /// no bay, or marked one this grid does not have.
  (double, double, double, double)? get stairBayM {
    if (!hasStair) return null;
    final xs = xLines, ys = yLines;
    final i = stairI!, j = stairJ!;
    return (xs[i], ys[j], xs[i + 1], ys[j + 1]);
  }

  /// How many floors the building has, and how tall each one is. His file
  /// states five floors and 15.5 m overall.
  ///
  /// [storeyHeightM] is the single height a project starts with, and it stays
  /// the value every screen reads while the heights are equal. [storeyHeights]
  /// is the per-storey list: one height per storey, top of storey n at the sum
  /// of the first n. A project saved before the list existed opens on the
  /// single height repeated, which is the same building it was.
  final int floors;
  final double storeyHeightM;
  final List<double>? storeyHeights;

  /// One height per storey, whatever the project holds.
  List<double> get heightsM {
    final list = storeyHeights;
    if (list == null || list.isEmpty) {
      return List<double>.filled(floors, storeyHeightM);
    }
    if (list.length == floors) return List<double>.unmodifiable(list);
    // A list that disagrees with the floor count is not a height list; the
    // single height is what the building was drawn and designed on.
    return List<double>.filled(floors, storeyHeightM);
  }

  /// True when the storeys are not all the same height, so a screen can say
  /// which building it is showing.
  bool get storeysDiffer => heightsM.toSet().length > 1;

  /// The level of the top of storey [storey], 1-based. Storey 0 is the ground.
  double levelOf(int storey) {
    if (storey <= 0) return 0;
    final h = heightsM;
    final n = storey > h.length ? h.length : storey;
    var z = 0.0;
    for (var i = 0; i < n; i++) {
      z += h[i];
    }
    return z;
  }

  /// The top of the highest storey.
  double get heightM => levelOf(floors);

  double get widthM => xSpans.fold(0.0, (a, b) => a + b);
  double get depthM => ySpans.fold(0.0, (a, b) => a + b);

  /// The floor the columns carry: the buildable area of the site, less the
  /// floor an opening takes out.
  double get planAreaM2 {
    final g = siteGeometry;
    var a = g?.buildableAreaM2 ?? (widthM * depthM);
    for (final o in openings) {
      a -= polygonArea(o);
    }
    return a;
  }

  List<double> get xLines {
    final out = <double>[0];
    for (final s in xSpans) {
      out.add(out.last + s);
    }
    return out;
  }

  List<double> get yLines {
    final out = <double>[0];
    for (final s in ySpans) {
      out.add(out.last + s);
    }
    return out;
  }

  /// A column at every intersection of the grid lines.
  List<ColumnNode> get columns {
    final explicit = explicitColumns;
    if (explicit != null) return explicit;
    final xs = xLines, ys = yLines;
    final out = <ColumnNode>[];
    var k = 1;
    for (var i = 0; i < xs.length; i++) {
      for (var j = 0; j < ys.length; j++) {
        // Half the span to each side, and the whole span where there is no
        // neighbour: that is the tributary rectangle a column really carries.
        final left = i == 0 ? 0.0 : xSpans[i - 1] / 2;
        final right = i == xs.length - 1 ? 0.0 : xSpans[i] / 2;
        final down = j == 0 ? 0.0 : ySpans[j - 1] / 2;
        final up = j == ys.length - 1 ? 0.0 : ySpans[j] / 2;
        final area = (left + right) * (down + up);
        final onEdgeX = i == 0 || i == xs.length - 1;
        final onEdgeY = j == 0 || j == ys.length - 1;
        final kind = onEdgeX && onEdgeY
            ? 'corner'
            : (onEdgeX || onEdgeY ? 'edge' : 'interior');
        final at = SitePoint(xs[i], ys[j]);
        final g = siteGeometry;
        if (g != null && !g.contains(at.x, at.y)) continue;
        if (openings.any((o) => pointInPolygon(o, at))) continue;
        out.add(
          ColumnNode(
            id: 'C$k',
            i: i,
            j: j,
            xM: xs[i],
            yM: ys[j],
            tributaryM2: area,
            kind: kind,
          ),
        );
        k++;
      }
    }
    return out;
  }

  /// What one column carries at one floor, or null while there is no design
  /// load: a column designed on nothing is a column nobody sized.
  double? loadPerFloorOn(ColumnNode c) {
    final w = designLoadKnm2;
    return w == null ? null : c.tributaryM2 * w;
  }

  /// What the column at the base carries: every floor above it. This is the
  /// accumulation he asked for, and it is arithmetic on the same model rather
  /// than a second set of numbers.
  double? loadAtBaseOn(ColumnNode c) {
    final per = loadPerFloorOn(c);
    return per == null ? null : per * floors;
  }

  /// A slab panel: one bay of the grid, with the load it carries.
  List<PanelNode> get panels {
    final xs = xLines, ys = yLines;
    final out = <PanelNode>[];
    var k = 1;
    for (var i = 0; i < xSpans.length; i++) {
      for (var j = 0; j < ySpans.length; j++) {
        final area = xSpans[i] * ySpans[j];
        out.add(
          PanelNode(
            id: 'S$k',
            i: i,
            j: j,
            x0: xs[i],
            x1: xs[i + 1],
            y0: ys[j],
            y1: ys[j + 1],
            areaM2: area,
            loadKN: designLoadKnm2 == null ? null : area * designLoadKnm2!,
          ),
        );
        k++;
      }
    }
    return out;
  }

  /// The panels as plain geometry, so the one distribution rule can be asked
  /// about them without going back through the model.
  List<SlabPanelGeometry> get slabPanels => [
    for (final p in panels)
      SlabPanelGeometry(x0: p.x0, x1: p.x1, y0: p.y0, y1: p.y1),
  ];

  /// A beam on a grid line between two adjacent lines of columns.
  ///
  /// Its load is not its tributary width times the areal load. The slab is
  /// two-way: in this plan the X lines' tributaries add up to the whole depth
  /// and the Y lines' to the whole width, so both directions at full tributary
  /// carry the floor twice. What each line carries is his Beams!Q, the
  /// shear-equivalent share of the panels beside the span, computed by
  /// [slabShareOnBeam] in slab_load_distribution.dart. [tributaryWidthM] stays
  /// as geometry, for the plan and for a line outside the slab.
  List<BeamNode> get beams {
    final xs = xLines, ys = yLines;
    final geometry = slabPanels;
    final wu = designLoadKnm2;
    final out = <BeamNode>[];
    var k = 1;
    // Beams running in X, one per grid line in Y, between adjacent X lines.
    for (var j = 0; j < ys.length; j++) {
      final down = j == 0 ? 0.0 : ySpans[j - 1] / 2;
      final up = j == ys.length - 1 ? 0.0 : ySpans[j] / 2;
      final width = down + up;
      final shares = beamLineShares(
        xLines: xs,
        yLines: ys,
        alongX: true,
        gridIndex: j,
        panels: geometry,
        wuKnm2: wu,
      );
      for (var i = 0; i < xSpans.length; i++) {
        final share = shares[i];
        out.add(
          BeamNode(
            id: 'B$k',
            axis: 'X',
            spanM: xSpans[i],
            tributaryWidthM: width,
            lineLoadKNm: share.shearKnm,
            slabMomentKNm: share.momentKnm,
            slabShearKNm: share.shearKnm,
            fromPanels: share.fromPanels,
          ),
        );
        k++;
      }
    }
    // Beams running in Y, one per grid line in X.
    for (var i = 0; i < xs.length; i++) {
      final left = i == 0 ? 0.0 : xSpans[i - 1] / 2;
      final right = i == xs.length - 1 ? 0.0 : xSpans[i] / 2;
      final width = left + right;
      final shares = beamLineShares(
        xLines: xs,
        yLines: ys,
        alongX: false,
        gridIndex: i,
        panels: geometry,
        wuKnm2: wu,
      );
      for (var j = 0; j < ySpans.length; j++) {
        final share = shares[j];
        out.add(
          BeamNode(
            id: 'B$k',
            axis: 'Y',
            spanM: ySpans[j],
            tributaryWidthM: width,
            lineLoadKNm: share.shearKnm,
            slabMomentKNm: share.momentKnm,
            slabShearKNm: share.shearKnm,
            fromPanels: share.fromPanels,
          ),
        );
        k++;
      }
    }
    return out;
  }

  /// The area his workbook's own column schedule states, for the columns it
  /// names. It is the yardstick for the geometry above.
  static const Map<String, double> scheduleAreaM2 = {
    'C1': 7.5,
    'C2': 15,
    'C3': 7.5,
    'C4': 15,
    'C5': 30,
    'C6': 15,
  };

  /// The load his Columns sheet states for the same columns, where it states one.
  static const Map<String, double> schedulePuKN = {};
}

/// One grid line's worth of beams: the spans of a single continuous member,
/// taken in order along the line. This is what the beam engine solves and what
/// a tap on a beam opens.
class BeamLine {
  BeamLine({required this.name, required this.axis, required this.beams});
  final String name;
  final String axis;
  final List<BeamNode> beams;

  double get totalSpanM => beams.fold(0.0, (a, b) => a + b.spanM);

  /// The line's first span's line load, or null while the project has no
  /// design load.
  double? get lineLoadKNm => beams.first.lineLoadKNm;
  bool get continuous => beams.length > 1;
}

extension BeamLines on BuildingModel {
  /// Every beam line in the model, X lines first and then Y lines, each named
  /// by the grid line it sits on.
  List<BeamLine> get beamLines {
    final out = <BeamLine>[];
    final n = beams;
    var i = 0;
    for (var j = 0; j < yLines.length; j++) {
      final line = n.sublist(i, i + xSpans.length);
      out.add(
        BeamLine(
          name: 'X${j + 1}',
          axis: 'along X, on grid line ${(yLines[j]).toStringAsFixed(1)} m',
          beams: line,
        ),
      );
      i += xSpans.length;
    }
    for (var k = 0; k < xLines.length; k++) {
      final line = n.sublist(i, i + ySpans.length);
      out.add(
        BeamLine(
          name: 'Y${k + 1}',
          axis: 'along Y, on grid line ${(xLines[k]).toStringAsFixed(1)} m',
          beams: line,
        ),
      );
      i += ySpans.length;
    }
    return out;
  }
}
