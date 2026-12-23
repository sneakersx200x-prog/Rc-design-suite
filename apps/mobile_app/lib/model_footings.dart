// The footings the model carries, from the footings the app designed.
//
// The 3D screens draw a pad only when the model holds a FootingNode, and
// nothing used to build one: the model carried the grid, the floors, the storey
// height and the design load, so the pads the engine designs could not reach a
// pixel. This is that producer, and it is read-only for the view: nothing here
// changes a design, it only says where the pads stand and how big they are.
//
// The pads are placed on the grid the model already has, in the order the
// project lists them, one per intersection. That is where a column stands, and
// the footing under it is the one the engine designed for it.
import 'building_model.dart';
import 'footing_engine.dart';

/// The grid lines, in metres, from the spans.
List<double> gridLines(List<double> spans) {
  final lines = <double>[0];
  for (final s in spans) {
    lines.add(lines.last + s);
  }
  return lines;
}

/// One FootingNode per designed footing, on the model's own grid.
///
/// Null when there is nothing to draw, which is the model's own convention: a
/// screen draws what is here and says so when it is not.
/// The column number a footing's own code names, or null.
///
/// A footing code is a column code, sometimes with a group suffix: 'C1' and
/// 'C1-G1' both name column C1. Anything else names no column, and a footing
/// that names no column is not placed.
int? columnNumberIn(String code) {
  final m = RegExp(r'^C(\d+)').firstMatch(code);
  return m == null ? null : int.parse(m.group(1)!);
}

/// What the resolver found: the pads to draw, and the two lists the screen has
/// to say in words.
class FootingsOnModel {
  const FootingsOnModel({
    required this.pads,
    required this.unresolved,
    required this.shared,
  });

  /// Every footing, in project order. A footing whose column is not in the
  /// model keeps its place here with no column and no geometry: he designed it,
  /// so it does not vanish, but nothing draws it at a guessed position.
  final List<FootingNode> pads;

  /// Footing codes whose column is not in the model.
  final List<String> unresolved;

  /// Columns claimed by more than one footing, with every code that claims it.
  final Map<String, List<String>> shared;

  bool get clean => unresolved.isEmpty && shared.isEmpty;
}

/// One FootingNode per designed footing, placed at the column its code names.
FootingsOnModel footingsOnModel(BuildingModel model, FootingsDesign design) {
  final byId = {for (final c in model.columns) c.id: c};
  final pads = <FootingNode>[];
  final unresolved = <String>[];
  final claims = <String, List<String>>{};

  for (final r in design.results) {
    final n = columnNumberIn(r.code);
    final column = n == null ? null : byId['C$n'];
    if (column == null) unresolved.add(r.code);
    if (column != null) claims.putIfAbsent(column.id, () => []).add(r.code);
    pads.add(
      FootingNode(
        id: r.code,
        // An unresolved footing keeps a position of zero that nothing reads:
        // the drawing skips a pad with no column.
        xM: column?.xM ?? 0,
        yM: column?.yM ?? 0,
        widthM: r.sizeBM,
        lengthM: r.sizeLM,
        depthM: r.thicknessMm / 1000,
        columnId: column?.id,
      ),
    );
  }

  return FootingsOnModel(
    pads: pads,
    unresolved: unresolved,
    shared: {
      for (final e in claims.entries)
        if (e.value.length > 1) e.key: e.value,
    },
  );
}

/// The pads alone, for callers that only draw.
List<FootingNode>? modelFootings(BuildingModel model, FootingsDesign design) {
  final resolved = footingsOnModel(model, design);
  if (resolved.pads.isEmpty) return null;
  return resolved.pads;
}
