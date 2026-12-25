/// Code-grounded engineering primitives.
///
/// Every value in this package is either (a) read from the reference workbook
/// and cited to the cell it came from, or (b) returns [CalcStatus.review]
/// because the clause could not be verified. Nothing is invented.
library;

export 'src/calc_status.dart';
export 'src/result.dart';
export 'src/materials.dart';
export 'src/mix_design.dart';
export 'src/material_takeoff.dart';
export 'src/anchorage.dart';
