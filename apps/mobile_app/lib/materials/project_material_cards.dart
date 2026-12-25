// The six material cards the project data page shows, as one list.
//
// The numbers come from `engineering_core`'s mix design and takeoff, which port
// `الكميات BOQ` rows 72 to 86 and `الخلطة Mix` row 28 of his workbook
// (b501t1d4c_gk-fix, read 2026-12-25). This file holds no arithmetic of its own
// and no default: a number nobody computed stays null and the card prints the
// design's dash, with the reason under it. A zero is a computed zero, and the
// two must not look alike.
//
// Wiring, once the app depends on `engineering_core`:
//
//   final mix = MixDesign.compute(MixInputs.fromWorkbookB501t1d4c);
//   final t = MaterialTakeoff.compute(MaterialTakeoffInputs(...));
//   final cards = projectMaterialCards(
//     concreteM3: concreteM3,
//     steelKg: steelKg,
//     cementT: t.cementTotalT,
//     cementBags: t.cementBags,
//     sandM3: t.sandTotalM3,
//     gravelM3: t.gravelM3,
//     bricks: t.bricksTotal,
//   );
//
// The five volumes the takeoff needs are the sheet's own cells: D17 (concrete
// including waste), D63 (mortar in the brickwork), D65 (plaster), D67 (floor
// mortar), D68 (sand fill), and the wall volumes D55 and D57. Openings
// percentage and brick type are not in the app's project model, so the screen
// asks for them; until they are given the four material cards stay null with
// that reason.

import 'package:flutter/material.dart';

import '../design/material_tokens.dart';

/// One material's figure, with the second number that belongs beside it.
class MaterialAmount {
  const MaterialAmount({
    required this.value,
    required this.unit,
    this.secondary,
  });

  /// Null when the project has no number for it.
  final double? value;
  final String unit;

  /// A second real number about the same material, already formatted, such as
  /// the bag count under a cement tonnage.
  final String? secondary;
}

/// The six cards in the order his design prints them: concrete, steel, cement,
/// sand, gravel, bricks.
///
/// [missingReason] is printed under every card that has no number, and only
/// there: it names the input that is missing, so "not computed" never stands
/// without a reason. A card whose value is a real zero still prints 0.
List<Widget> projectMaterialCards({
  required double? concreteM3,
  required double? steelKg,
  required double? cementT,
  required double? cementBags,
  required double? sandM3,
  required double? gravelM3,
  required double? bricks,
  String? missingReason,
  String? concreteNote,
  String? steelNote,
}) {
  final reason = missingReason == null || missingReason.trim().isEmpty
      ? null
      : missingReason.trim();
  return <Widget>[
    MaterialCard(
      name: 'Concrete',
      colour: MaterialTokens.concrete,
      icon: Icons.view_in_ar_outlined,
      value: concreteM3,
      unit: 'm³',
      note: concreteM3 == null ? reason : concreteNote,
    ),
    MaterialCard(
      name: 'Steel',
      colour: MaterialTokens.steel,
      icon: Icons.blur_on_outlined,
      value: steelKg,
      unit: 'kg',
      secondary: steelKg != null && concreteM3 != null && concreteM3 > 0
          ? '${(steelKg / concreteM3).toStringAsFixed(1)} kg / m³ concrete'
          : null,
      note: steelKg == null ? reason : steelNote,
    ),
    MaterialCard(
      name: 'Cement',
      colour: MaterialTokens.cement,
      icon: Icons.inventory_2_outlined,
      value: cementT,
      unit: 't',
      secondary: cementT == null
          ? null
          : (cementBags == null
                ? null
                : '${cementBags.toStringAsFixed(0)} bags of 50 kg'),
      note: cementT == null ? reason : null,
    ),
    MaterialCard(
      name: 'Sand',
      colour: MaterialTokens.aggregate,
      icon: Icons.grain_outlined,
      value: sandM3,
      unit: 'm³',
      note: sandM3 == null ? reason : null,
    ),
    MaterialCard(
      name: 'Gravel / dolomite',
      colour: MaterialTokens.aggregate,
      icon: Icons.landscape_outlined,
      value: gravelM3,
      unit: 'm³',
      note: gravelM3 == null ? reason : null,
    ),
    MaterialCard(
      name: 'Bricks',
      colour: MaterialTokens.formwork,
      icon: Icons.grid_view_outlined,
      value: bricks,
      unit: 'pc',
      note: bricks == null ? reason : null,
    ),
  ];
}
