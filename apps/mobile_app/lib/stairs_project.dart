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
import 'cover_inputs.dart';
import 'stair_cover.dart';
import 'stair_detailing.dart';
import 'stair_drawings.dart';
import 'stair_engine.dart';
import 'stair_space.dart';
import 'project_store.dart';

class StairsProject {
  StairsProject({StairSpaceInput? space, StairInput? base})
    : space = space ?? const StairSpaceInput(),
      // No grade: the project's own is put on it before anything is
      // designed, and a stair without one is refused rather than designed on
      // the 25 MPa this used to carry.
      base =
          base ??
          StairInput(coverMm: const CoverInputs().slab.governingCoverMm);

  static StairsProject shared = StairsProject();

  static void resetShared() => shared = StairsProject();

  /// The room the stair has, and the choices that are his.
  StairSpaceInput space;

  /// The flight's materials, loads and bar.
  StairInput base;

  /// The covers the project holds, when the app has read them. The stair takes
  /// its cover from here: a stair that falls back on its own default is a stair
  /// designed to a number no table asked for.
  CoverInputs? covers;

  /// The width of the beams in the project's own model, in mm. The landing's
  /// anchorage is developed into the bearing plus the support, so the support
  /// width is the project's number: this is where it comes from when the stair
  /// has not been given one of its own. Null means the project has not stated a
  /// beam width either, and then the check fails and names it.
  double? modelBeamWidthMm;

  /// The cover this stair is designed to, and what decided it.
  StairCover get cover => covers == null
      ? StairCover(
          mm: base.coverMm,
          governs: 'input',
          requiredMm: base.coverMm,
          fireMm: 0,
          durabilityMm: 0,
          plasterEquivalentMm: 0,
        )
      : StairCover.forStair(covers!);

  StairSpaceResult get layout => StairSpaceSolver.solve(space);

  /// The design, with the waist the design itself asks for when he has not
  /// typed one: a waist thinner than the minimum is not a design, it is a
  /// drawing of a slab that will deflect.
  StairDetail get detail {
    final l = layout;
    return StairDetailer.detail(
      spaceInput: space,
      base: baseWithGoverningCover,
      space: l,
    );
  }

  /// The flight's cover, taken from the cover module the columns read: fire and
  /// durability, the greater of the two. A stair is a structural element inside
  /// the building, so its cover is not the notes' 20 mm and not a number typed
  /// here; the module decides it and the screen prints which case governs.
  StairInput get baseWithGoverningCover {
    // The number the stair is designed to is the one [cover] decided, so the
    // sheet, the check and the steel cannot disagree about it: when the module
    // holds the covers, its governing value is used; when it does not, the
    // value he typed is used and [cover] says 'input'.
    final governing = cover.mm;
    final withCover = governing > 0 ? base.copyWith(coverMm: governing) : base;
    // The landing's support width is the project's beam, not a constant in the
    // detailer: `const supportWidth = 350.0` there was a number nobody
    // measured, and at bearing 200 it made a 450 mm anchorage read as 550 and
    // turned the real failure into a pass.
    if (withCover.supportWidthMm != null) return withCover;
    final fromModel = modelBeamWidthMm;
    return fromModel == null || fromModel <= 0
        ? withCover
        : withCover.copyWith(supportWidthMm: fromModel);
  }

  StairSheets get sheets {
    final d = detail;
    if (d.refused) throw StairDetailUnsupported(d.refusal!);
    // A stair with no bar marks has no steel: its grade is not entered, so
    // nothing was designed. The drawings would come back blank, which reads as
    // a drawing with nothing on it rather than as a missing input, so the
    // refusal is named here instead. This used to fall through into the views
    // and throw `Bad state: No element` from the S1 lookup.
    if (d.marks.isEmpty) {
      throw const StairDetailUnsupported(
        'this stair has no steel to draw: the concrete grade and the steel '
        'grade are not entered in the project, so no bar is designed',
      );
    }
    return StairDrawing.sheets(d);
  }

  /// Why there is no stair, when the space refused it. The screen prints this
  /// instead of a schedule, and the drawings are not built at all.
  String? get refusal => detail.refusal;

  /// The flight the steel is designed on: the worst one, which is the flight
  /// the detailer details and the DXF writer draws. The old stair object held
  /// this as `design` and the DXF code still reads it by that name.
  StairResult get design {
    final d = detail;
    if (d.flights.isEmpty) throw StairDetailUnsupported(d.refusal!);
    return d.flights.reduce((a, b) => a.spanMm >= b.spanMm ? a : b).design;
  }

  /// The flight's materials, loads and bar, under the name the DXF code and
  /// the set's sources still read them by.
  StairInput get input => base;
  set input(StairInput next) => base = next;

  void setSpace(StairSpaceInput next) => space = next;

  /// True once the engineer has changed the flight himself. The grades the app
  /// puts on it from the project are not an edit, so they do not make the
  /// schedule claim a stair he never set.
  bool flightEdited = false;

  void setBase(StairInput next) {
    base = next;
    flightEdited = true;
  }

  /// The project's grades, put on the flight before anything is designed.
  ///
  /// The stair used to be designed on the engine's own 25 MPa whatever the
  /// project carried, and its cover on a 20 mm nobody had asked a table for.
  /// Both now come from the project: the grade from the project's materials,
  /// the cover from the cover module through [baseWithGoverningCover]. A
  /// project that has not entered a grade gets no stair, and the screen says
  /// which value it is waiting for.
  void applyProjectMaterials({double? fcu, double? fy}) {
    if (base.fcu == fcu && (fy == null || base.fy == fy)) return;
    base = base.copyWith(fcu: fcu, fy: fy ?? base.fy);
  }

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
