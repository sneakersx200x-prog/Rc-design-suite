// The project's material quantities and what they cost at his prices.
//
// One place, so the card, the prices screen and the report cannot disagree:
// all three read this. The quantities are the engines' - the concrete from the
// model's geometry plus the footings design, the steel from the bar schedules,
// and cement, sand, dolomite and brick from `engineering_core`'s takeoff - and
// the prices are the project's own stored values, which start empty.

import '../app_state.dart';
import '../bar_schedules_screen.dart' show elementsFromProject;
import '../development_length.dart';
import '../footing_engine.dart';
import '../l10n.dart';
import 'steel_schedule.dart';
import 'building_concrete.dart';
import 'material_cost.dart';
import 'project_materials.dart';
import 'quantity_board.dart';
import 'steel_quantity.dart';

/// What the project's card shows: the quantities, or the reason there are none.
class ProjectCost {
  const ProjectCost({
    this.quantities,
    this.missingReason,
    this.note,
    this.board,
    this.steelBill,
  });

  final MaterialQuantities? quantities;

  /// The input that is missing, in words. Null when the quantities are real.
  final String? missingReason;

  /// What is not in the figures even though they are real: the footings, when
  /// the project has no soil report to size them from. A quantity that leaves
  /// something out says what it left out.
  final String? note;

  /// The results board's six tiles and the cement split by use, from the same
  /// run as the quantities above. The dashboard reads this.
  final QuantityBoard? board;

  /// The steel bill: the designed bars plus the laps, the anchored ends and the
  /// waste, each part with its own basis. The board's steel tile is the designed
  /// fold only, which is the right number for a bar list and not for a price.
  final SteelQuantity? steelBill;

  bool get computed => quantities != null;

  /// The card's lines. The quantities come from [board] - the same tiles the
  /// results screen prints - so the card and the tiles cannot disagree. The
  /// takeoff's own figures are only the fallback for a build that has a board
  /// without tiles.
  MaterialCost? withPrices(MaterialPrices prices) {
    // The card prices this project's own six, the ones the tiles read - not a
    // second set built from the board here. The steel among them is the bill.
    final q = quantities ??
        (board == null ? null : MaterialQuantities.fromBoard(board!));
    return q == null ? null : MaterialCost.of(q, prices);
  }
}

/// The project's six quantities, from its own design.
ProjectCost projectCost() {
  final state = AppState.instance;
  final model = state.model;
  final footings = footingsForModel(
    model,
    config: footingsConfigFromAppState(),
    lateralCases: state.lateralCasesForFrame,
  );

  final rcConcrete = buildingConcreteM3(
    model,
    footingsConcreteM3: footings.totalConcreteM3,
  );

  final footingNote = footings.refusal == null
      ? null
      : trf(
          'The footings are not designed yet ({0}), so the concrete under the '
          'ground is not in these figures.',
          [footings.refusal!],
        );

  // The tie beams are not a designed element in this app: the seismic engine
  // takes their presence as an input to its footing factor and designs no
  // section for them, so there is nothing to count. Saying so is the whole of
  // what can be done until they are an element of their own; a section chosen
  // here would be a number nobody designed.
  final tieNote = tr(
    'Tie beams are not counted: the app designs no tie beam yet, so the '
    'concrete of the tie beams is not in these figures.',
  );
  final omissionNote = [
    if (footingNote != null) footingNote,
    tieNote,
  ].join(' ');

  final materials = projectMaterialsFor(
    project: state.project,
    rcConcreteM3: rcConcrete,
    // The pile cap is not in this sum. It is a separate element the engineer
    // places and designs on its own screen, and the cap module's own result is
    // a calculation, not a volume the building takes by default; adding a
    // number read off the wrong object is worse than saying the cap is not
    // counted. The sheet's D17 adds it because the sheet's cap belongs to the
    // sheet's building.
    pileCapM3: 0,
    perimeterM: 2 * (model.widthM + model.depthM),
    planAreaM2: model.planAreaM2,
    floors: model.floors,
    beamSoffitAreaM2: beamSoffitAreaM2(model),
  );

  // The steel the schedules cut, summed the way the schedule page sums it.
  final schedules = elementsFromProject();
  var steelKg = 0.0;
  for (final element in schedules) {
    steelKg += element.totalKg;
  }

  // The bill behind that fold: the laps, the anchored ends and the waste, each
  // computed from the row's own facts and the lengths the tree holds. Ld is
  // resolved per bar diameter, because Ld moves with the bar. The lap is the
  // sheet's own 800 mm (FM8) and the waste is the app's 8 %.
  final grades = projectMaterialsForSchedule();
  final bill = SteelQuantity.of(
    schedules: schedules,
    ldMm: null,
    ldMmFor: grades.fcu == null || grades.fy == null
        ? null
        : (d) => developmentLengthMm(
            phiMm: d,
            fy: grades.fy!,
            fcu: grades.fcu!,
            surface: BarSurface.deformed,
          ),
    lapMm: 800,
    wastePercent: 8,
  );

  final takeoff = materials.takeoff;
  final concrete = materials.concreteVolumeM3 ?? 0;

  // The board is built even when the takeoff could not run: the concrete and
  // the steel are the building's own and are worth showing, and the four tiles
  // that need the mix say which input is missing instead of the whole board
  // going blank because one input is.
  final board = QuantityBoard.of(
    materials: materials,
    concreteM3: concrete,
    steelKg: steelKg,
    builtAreaM2: model.planAreaM2 * model.floors,
  );

  if (takeoff == null || materials.concreteVolumeM3 == null) {
    return ProjectCost(
      missingReason: materials.missingReason,
      note: omissionNote,
      board: board,
      steelBill: bill,
    );
  }

  return ProjectCost(
    note: omissionNote,
    // The card prices the board's own six figures, not a second set computed
    // beside it. The takeoff and the mix used to give one page two answers for
    // the same material - 303.5 m3 of concrete on the tile and 335.25 on the
    // cost card, 3,843 bags of cement and 4,107 - so the card now reads the
    // board and there is one figure per material on the page.
    quantities: quantitiesFromBoard(
      board,
      steelTon: bill != null && bill.complete ? bill.computedKg / 1000 : null,
    ),
    board: board,
    steelBill: bill,
  );
}

/// The six quantities the cost card prices, read off the board's own tiles.
///
/// Null when the board has no figure for that material: a line with no quantity
/// prints nothing rather than a zero, and the card says which one is missing.
MaterialQuantities quantitiesFromBoard(QuantityBoard board, {double? steelTon}) {
  double? v(String key) {
    for (final t in board.tiles) {
      if (t.key == key) return t.value;
    }
    return null;
  }

  return MaterialQuantities(
    concreteM3: v('concrete') ?? 0,
    // The steel the card prices is the bill, not the designed fold: the tile
    // above it prints the bill, and one material carries one figure on a page.
    steelTon: steelTon ?? v('steel') ?? 0,
    cementBags: v('cement') ?? 0,
    sandM3: v('sand') ?? 0,
    dolomiteM3: v('gravel') ?? 0,
    bricks: v('brick') ?? 0,
  );
}

/// The prices the project carries, read from its own storage.
MaterialPrices projectPrices() {
  final p = AppState.instance.project;
  if (p == null) return const MaterialPrices.empty();
  return MaterialPrices.fromJson(p.modules[MaterialPrices.module]);
}

/// Writes one price into the project. A price cleared back to empty is removed,
/// not stored as zero: zero is a price a man could mean, and "not entered" is
/// not.
void setProjectPrice(CostItem item, double? price) {
  final p = AppState.instance.project;
  if (p == null) return;
  p.setValue(
    MaterialPrices.module,
    item.key,
    price == null || price <= 0 ? null : price,
  );
  AppState.instance.store.saveSoon(p);
  AppState.instance.valueRevision.value++;
}
