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
List<FootingNode>? modelFootings(BuildingModel model, FootingsDesign design) {
  if (design.results.isEmpty) return null;
  final xs = gridLines(model.xSpans);
  final ys = gridLines(model.ySpans);
  final places = <(double, double)>[
    for (var j = 0; j < ys.length; j++)
      for (var i = 0; i < xs.length; i++) (xs[i], ys[j]),
  ];
  if (places.isEmpty) return null;

  return [
    for (var k = 0; k < design.results.length; k++)
      FootingNode(
        id: design.results[k].code,
        xM: places[k % places.length].$1,
        yM: places[k % places.length].$2,
        widthM: design.results[k].sizeBM,
        lengthM: design.results[k].sizeLM,
        depthM: design.results[k].thicknessMm / 1000,
      ),
  ];
}
