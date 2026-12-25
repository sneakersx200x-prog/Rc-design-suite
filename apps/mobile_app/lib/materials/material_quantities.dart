// The four quantities the sheet's bill takes from the mix and the brickwork,
// plus the two the design itself gives: the concrete volume and the steel.
//
// The mix arithmetic is `engineering_core`'s (ported from the workbook's
// `الخلطة Mix` and `الكميات BOQ` sheets). This file only names the six numbers
// the cost card prices, so a line on the card and a line in the engine cannot
// drift: the card reads this, and this reads the engine.

import 'package:engineering_core/engineering_core.dart';

import 'material_cost.dart';

/// The six quantities, from the project's own design.
///
/// [concreteM3] is the sheet's D17 volume - RC concrete plus the pile cap with
/// its waste - and [steelKg] is the steel the schedules cut, in kilograms.
/// Everything else is the takeoff's own figure: cement by the bag, sand and
/// dolomite by the cubic metre, brick by the piece.
MaterialQuantities quantitiesOf({
  required MaterialTakeoff takeoff,
  required double concreteM3,
  required double steelKg,
}) => MaterialQuantities(
  concreteM3: concreteM3,
  steelTon: steelKg / 1000,
  cementBags: takeoff.cementBags,
  sandM3: takeoff.sandTotalM3,
  dolomiteM3: takeoff.gravelM3,
  bricks: takeoff.bricksTotal,
);
