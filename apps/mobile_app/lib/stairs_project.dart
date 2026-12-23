// The stair the project holds, in one place.
//
// One object holds the two halves of the stair: the space it has to live in,
// which decides the riser, the going, the flights and the landing, and the
// material and load numbers the flight is designed with. Everything else - the
// design, the steel, the four views - is computed from those two, so a number
// typed once cannot be shown differently on two screens.
//
// It is written into the project file under `stairs`, through AppState, so a
// stair survives closing the app. Before this it lived in a static and was lost
// on every reload, which is the gap the caps and the combined footings still
// have.
import 'stair_detailing.dart';
import 'stair_drawings.dart';
import 'stair_engine.dart';
import 'stair_space.dart';
import 'project_store.dart';

class StairsProject {
  StairsProject({StairSpaceInput? space, StairInput? base})
    : space = space ?? const StairSpaceInput(),
      base = base ?? const StairInput();

  static StairsProject shared = StairsProject();

  static void resetShared() => shared = StairsProject();

  /// The room the stair has, and the choices that are his.
  StairSpaceInput space;

  /// The flight's materials, loads and bar.
  StairInput base;

  StairSpaceResult get layout => StairSpaceSolver.solve(space);

  /// The design, with the waist the design itself asks for when he has not
  /// typed one: a waist thinner than the minimum is not a design, it is a
  /// drawing of a slab that will deflect.
  StairDetail get detail {
    final l = layout;
    return StairDetailer.detail(spaceInput: space, base: base, space: l);
  }

  StairSheets get sheets => StairDrawing.sheets(detail);

  void setSpace(StairSpaceInput next) => space = next;

  void setBase(StairInput next) => base = next;

  Map<String, dynamic> toJson() => {
    'space': space.toJson(),
    'base': base.toJson(),
  };

  /// Writes the stair into the project's own module map. Kept here rather than
  /// in AppState so the shape that is written and the shape that is read sit
  /// next to each other, and a test can round-trip them without touching disk.
  void writeInto(Project p) {
    p.setValue('stairs', 'space', space.toJson());
    p.setValue('stairs', 'base', base.toJson());
  }

  void loadJson(Map<String, dynamic> j) {
    final s = j['space'];
    if (s is Map) {
      space = StairSpaceInput.fromJson(s.map((k, v) => MapEntry('$k', v)));
    }
    final b = j['base'];
    if (b is Map) {
      base = StairInput.fromJson(b.map((k, v) => MapEntry('$k', v)));
    }
  }
}
