// One place that states every value a beam design requires.
//
// Eight test files built BeamDesignInputs by hand. When the steel type became a
// required input they drifted; when the exposure class did, they drifted again -
// and silently, because a refused beam still returns a struct: width 0, depth 0,
// every number zero, and a test that asserts a relation rather than a value
// passes on it. Two of them only failed because they happened to compare against
// 400.
//
// So the required values live here once. A new required input breaks this file
// loudly, and every test that designs a beam goes through it.
import 'package:astruct/beam_design.dart';
import 'package:astruct/cover_inputs.dart';

/// The values a beam cannot be designed without, plus the ones the tests vary.
///
/// The defaults are the sheet's own beam - 250 wide, f_cu 30, f_y 400, 25 mm
/// cover, 16 mm bars, an 8 mm link - with deformed steel and exposure class 1,
/// which is what his Beams sheet designs. Every default here is a stated value
/// for the test, not a fallback in the engine: the engine has no defaults for
/// either.
BeamDesignInputs beamInputs({
  bool mildSteel = false,
  int exposureClass = 1,
  double widthMm = 250,
  double fcu = 30,
  double fy = 400,
  double coverMm = 25,
  double bottomBarMm = 16,
  double topBarMm = 16,
  double stirrupMm = 8,
  double flangeWidthMm = 0,
  double flangeLimitMm = 0,
  double flangeThicknessMm = 0,
  double supportWidthMm = 0,
  double unbracedLengthMm = 0,
  double maxDepthMm = 0,
  double columnWidthM = 0.5,
  double shearOverrideKN = 0,
  double momentOverrideKNm = 0,
  double hoggingOverrideKNm = 0,
  double torsionKNm = 0,
  bool? seismicBeam,
  double? firePeriodHours = CoverInputs.firePeriodHours,
}) => BeamDesignInputs(
  mildSteel: mildSteel,
  exposureClass: exposureClass,
  widthMm: widthMm,
  fcu: fcu,
  fy: fy,
  coverMm: coverMm,
  bottomBarMm: bottomBarMm,
  topBarMm: topBarMm,
  stirrupMm: stirrupMm,
  flangeWidthMm: flangeWidthMm,
  flangeLimitMm: flangeLimitMm,
  flangeThicknessMm: flangeThicknessMm,
  supportWidthMm: supportWidthMm,
  unbracedLengthMm: unbracedLengthMm,
  maxDepthMm: maxDepthMm,
  columnWidthM: columnWidthM,
  shearOverrideKN: shearOverrideKN,
  momentOverrideKNm: momentOverrideKNm,
  hoggingOverrideKNm: hoggingOverrideKNm,
  torsionKNm: torsionKNm,
  seismicBeam: seismicBeam,
  // Passed straight through, null included: an explicitly unset period is a
  // test asserting the fire row is not evaluated, and a builder that turned
  // null into the default would hide it.
  firePeriodHours: firePeriodHours,
);
