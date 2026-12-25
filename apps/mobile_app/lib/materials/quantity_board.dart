// The results board's numbers, in one place.
//
// Every figure here is the engine's. The concrete is the building's own
// geometry plus the footings design; the steel is the bar schedules' total; and
// cement, sand, gravel and brick come from `engineering_core`'s takeoff, which
// is ported from the workbook's `الخلطة Mix` (row 28) and `الكميات BOQ` (rows
// 52 to 86). The mix that gives them is the workbook's own: cement 417.1 kg per
// cubic metre, sand 0.414 m3 and gravel 0.720 m3 per cubic metre, sand to
// gravel 1 : 1.74 - the numbers his board shows, from the same chain.
//
// A tile whose input is missing says which input, and why. Nothing here is a
// percentage somebody chose: the cement split by use is the takeoff's own four
// lines, and the brick split is the external and internal walls' own counts.

import 'package:engineering_core/engineering_core.dart';

import 'project_materials.dart';

/// One tile of the board: what it is, what it is worth, and - when it is worth
/// nothing yet - which input is missing.
class QuantityTile {
  const QuantityTile({
    required this.key,
    required this.value,
    required this.unit,
    this.rate,
    this.missing,
    this.extra = const [],
  });

  /// concrete, steel, cement, sand, gravel, brick.
  final String key;

  /// Null when the figure cannot be computed; [missing] then says why.
  final double? value;
  final String unit;

  /// The secondary line: a rate the board prints beside the figure, computed
  /// from the same numbers, never typed.
  final String? rate;

  final String? missing;

  /// Further figures the same tile carries: bags and tonnes for the cement,
  /// the two walls for the brick.
  final List<(String, double)> extra;

  bool get computed => value != null;
}

/// The six tiles, and the cement split by use.
class QuantityBoard {
  const QuantityBoard({
    required this.tiles,
    required this.cementByUse,
    required this.sandByUse,
    required this.concreteM3,
    required this.steelKg,
    required this.builtAreaM2,
    required this.mix,
    this.brickExternalShare,
    this.mortarShare,
  });

  final List<QuantityTile> tiles;

  /// Tonnes of cement by where it goes: structural concrete, masonry, plaster,
  /// floors. The takeoff's own four lines.
  final Map<String, double> cementByUse;

  /// m3 of sand: in the concrete, in the mortars, as fill under the floors.
  final Map<String, double> sandByUse;

  final double? concreteM3;
  final double? steelKg;
  final double builtAreaM2;

  /// The mix the cement, sand and gravel are per cubic metre of. Null when the
  /// project's mix inputs cannot make a cubic metre.
  final MixDesign? mix;

  /// The share of the brick count that goes into the external walls, 0 to 1.
  /// A number, not a formatted string: the sentence that prints it is written
  /// in the reader's own language, and an English "79 % external" inside an
  /// Arabic line breaks the line.
  final double? brickExternalShare;

  /// The mortar's share of the wall volume, 0 to 1, from `mortarVolumeM3`.
  final double? mortarShare;

  QuantityTile? tile(String key) =>
      tiles.where((t) => t.key == key).firstOrNull;

  /// The board for one building.
  ///
  /// [materials] is the takeoff chain's own result, [concreteM3] is the
  /// building's concrete including the footings design, [steelKg] the schedule
  /// total, and [builtAreaM2] the built area the per-m2 rates are taken on.
  static QuantityBoard of({
    required ProjectMaterials materials,
    required double concreteM3,
    required double steelKg,
    required double builtAreaM2,
  }) {
    final takeoff = materials.takeoff;
    final walls = materials.walls;
    final mix = _mixOf(materials);
    final concrete = concreteM3 > 0 ? concreteM3 : null;
    final steel = steelKg > 0 ? steelKg : null;
    final area = builtAreaM2 > 0 ? builtAreaM2 : 0.0;
    final why = materials.missingReason;

    // The mortar inside the brickwork, over the wall volume: the sheet's own
    // two lines, so the board can print what share of the wall is mortar and
    // what share is brick. Null when the walls are not there to divide by.
    double? mortarShare;
    if (walls != null) {
      final wallVolume = walls.externalVolumeM3 + walls.internalVolumeM3;
      if (wallVolume > 0) {
        final mortar = mortarVolumeM3(
          externalWallVolumeM3: walls.externalVolumeM3,
          internalWallVolumeM3: walls.internalVolumeM3,
          externalBrick: materials.inputs.externalBrick,
          internalBrick: materials.inputs.internalBrick,
          brickWastePercent: materials.inputs.brickWastePercent,
        );
        mortarShare = mortar / wallVolume;
      }
    }

    String? missingFor(String what) =>
        takeoff != null ? null : (why ?? 'the takeoff has not run');

    final tiles = <QuantityTile>[
      QuantityTile(
        key: 'concrete',
        value: concrete,
        unit: 'm3',
        rate: concrete != null && area > 0
            ? '${(concrete / area).toStringAsFixed(3)} m3 per m2 built'
            : null,
        missing: concrete == null ? 'no concrete in the model yet' : null,
      ),
      QuantityTile(
        key: 'steel',
        value: steel == null ? null : steel / 1000,
        unit: 'ton',
        rate: steel == null
            ? null
            : [
                if (concrete != null && concrete > 0)
                  '${(steel / concrete).toStringAsFixed(1)} kg per m3',
                if (area > 0) '${(steel / area).toStringAsFixed(1)} kg per m2',
              ].join(' · '),
        missing: steel == null ? 'no bar schedule yet' : null,
      ),
      QuantityTile(
        key: 'cement',
        value: takeoff == null ? null : takeoff.cementBags,
        unit: 'bag',
        rate: takeoff == null
            ? null
            : [
                '${(takeoff.cementTotalT).toStringAsFixed(1)} t',
                if (mix != null)
                  '${mix.cementKgM3.toStringAsFixed(1)} kg per m3 of concrete',
              ].join(' · '),
        missing: missingFor('cement'),
        extra: [if (takeoff != null) ('kg', takeoff.cementTotalT * 1000)],
      ),
      QuantityTile(
        key: 'sand',
        value: takeoff?.sandTotalM3,
        unit: 'm3',
        rate: takeoff == null || concrete == null || concrete <= 0
            ? null
            : '${(takeoff.sandTotalM3 / concrete).toStringAsFixed(3)} m3 per m3 of concrete',
        missing: missingFor('sand'),
      ),
      QuantityTile(
        key: 'gravel',
        value: takeoff?.gravelM3,
        unit: 'm3',
        rate: takeoff == null || takeoff.sandTotalM3 <= 0
            ? null
            : 'sand : gravel = 1 : '
                  '${(takeoff.gravelM3 / takeoff.sandConcreteM3).toStringAsFixed(2)}',
        missing: missingFor('gravel'),
      ),
      QuantityTile(
        key: 'brick',
        value: takeoff?.bricksTotal,
        unit: 'pcs',
        rate: takeoff == null || takeoff.bricksTotal <= 0
            ? null
            : [
                '${(100 * takeoff.bricksExternal / takeoff.bricksTotal).toStringAsFixed(0)} % external walls',
                if (mortarShare != null)
                  '${(100 * mortarShare).toStringAsFixed(0)} % mortar joints',
              ].join(' · '),
        missing: missingFor('brick'),
        extra: [
          if (takeoff != null) ('external', takeoff.bricksExternal),
          if (takeoff != null) ('internal', takeoff.bricksInternal),
          // The masonry itself, in cubic metres: the walls the bricks fill.
          if (walls != null) ('external walls', walls.externalVolumeM3),
          if (walls != null) ('internal walls', walls.internalVolumeM3),
        ],
      ),
    ];

    final brickShare = takeoff == null || takeoff.bricksTotal <= 0
        ? null
        : takeoff.bricksExternal / takeoff.bricksTotal;

    return QuantityBoard(
      tiles: tiles,
      brickExternalShare: brickShare,
      mortarShare: mortarShare,
      concreteM3: concrete,
      steelKg: steel,
      builtAreaM2: area,
      mix: mix,
      cementByUse: takeoff == null
          ? const {}
          : {
              'structural concrete': takeoff.cementConcreteT,
              'masonry': takeoff.cementMasonryT,
              'plaster': takeoff.cementPlasterT,
              'floors': takeoff.cementFloorT,
            },
      sandByUse: takeoff == null
          ? const {}
          : {
              'concrete': takeoff.sandConcreteM3,
              'mortars': takeoff.sandMortarsM3,
              'fill': takeoff.sandFillM3,
            },
    );
  }

  /// The mix the takeoff multiplies, from the project's own inputs. A mix that
  /// cannot make a cubic metre is absent, not a default.
  static MixDesign? _mixOf(ProjectMaterials materials) {
    try {
      return MixDesign.compute(materials.inputs.mix);
    } on ArgumentError {
      return null;
    }
  }
}
