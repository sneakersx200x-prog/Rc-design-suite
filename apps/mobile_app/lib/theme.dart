import 'package:material_ui/material_ui.dart';

/// Palette: the workbook's black and gold, plus the component colours the
/// reinforcement drawings use.
const Color cNav = Color(0xFF0B1B2B);
const Color cPanel = Color(0xFF12283C);
const Color cGold = Color(0xFFC9A227);
const Color cInk = Color(0xFF0A0F14);
const Color cPass = Color(0xFF3FB950);
const Color cFail = Color(0xFFD64545);
const Color cReview = Color(0xFFD29922);

const Color kConcrete = Color(0xFF4A4234);
const Color kConcreteLine = Color(0xFF8A7B58);
const Color kMainBar = Color(0xFFF0CE63);
const Color kStirrup = Color(0xFF9C7B2E);

/// The element the reader is standing on: the selected column in a plan, the
/// selected member on a sheet.
///
/// One olive, defined once. It means "selected" and nothing else, so no painter
/// may carry its own copy of the value: if a second olive appears in the app,
/// the two will drift and the meaning goes with them. The design palette holds
/// the same value under the same meaning.
const Color kSelected = Color(0xFF8C9A32);
const Color kCoverFace = Color(0xFF7E93A8);
const Color kDimLine = Color(0xFFB9C7D4);
