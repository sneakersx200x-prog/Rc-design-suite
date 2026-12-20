// The project model: the one place the geometry and the loads live, so every
// screen reads the same numbers and no screen keeps its own copy.
//
// It starts from what his workbook actually carries: a grid of spans in two
// directions, and a column at each intersection. What his file does not carry
// is connectivity, so the tributary area is computed here by geometry, and the
// area his schedule states for each column is kept beside it as the check.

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

class BuildingModel {
  BuildingModel({
    List<double>? xSpans,
    List<double>? ySpans,
    this.designLoadKnm2 = 12.853,
    this.floors = 5,
    this.storeyHeightM = 3.1,
  })  : xSpans = xSpans ?? const [5, 5, 5],
        ySpans = ySpans ?? const [6, 6];

  /// The clear spans between grid lines, in metres, in each direction.
  final List<double> xSpans;
  final List<double> ySpans;

  /// The design areal load the columns carry, from the Loads screen.
  final double designLoadKnm2;

  /// How many floors the building has, and the storey height. His file states
  /// five floors and 15.5 m overall.
  final int floors;
  final double storeyHeightM;

  double get heightM => floors * storeyHeightM;

  double get widthM => xSpans.fold(0.0, (a, b) => a + b);
  double get depthM => ySpans.fold(0.0, (a, b) => a + b);
  double get planAreaM2 => widthM * depthM;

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
        final kind = onEdgeX && onEdgeY ? 'corner' : (onEdgeX || onEdgeY ? 'edge' : 'interior');
        out.add(ColumnNode(
          id: 'C$k',
          i: i,
          j: j,
          xM: xs[i],
          yM: ys[j],
          tributaryM2: area,
          kind: kind,
        ));
        k++;
      }
    }
    return out;
  }

  /// What one column carries at one floor.
  double loadPerFloorOn(ColumnNode c) => c.tributaryM2 * designLoadKnm2;

  /// What the column at the base carries: every floor above it. This is the
  /// accumulation he asked for, and it is arithmetic on the same model rather
  /// than a second set of numbers.
  double loadAtBaseOn(ColumnNode c) => loadPerFloorOn(c) * floors;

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
