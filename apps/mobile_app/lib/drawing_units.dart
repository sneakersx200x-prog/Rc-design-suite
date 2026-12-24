// One number, one spelling.
//
// A drawing is read in a workshop: the sheet prints millimetres, bare, because
// the unit is stated once on the sheet and not after every number. The screen
// that draws the line is a picture of that sheet, so it prints the same digits,
// the same separator and the same rounding - not "12.00 m" where the sheet says
// "12000".
//
// Two formatters is how one length gets two spellings. They agree until one of
// them is edited, and then a drawing and its own dimension disagree about the
// building with nothing on the sheet to say which one is wrong.

/// A length in millimetres, as a drawing prints it: whole millimetres, no unit
/// suffix. A value that is not whole keeps one decimal rather than being
/// rounded into agreement with a figure that differs from it.
String dimText(double mm) {
  final r = mm.roundToDouble();
  if ((mm - r).abs() < 0.05) return r.toStringAsFixed(0);
  return mm.toStringAsFixed(1);
}

/// The same drawing's number, from a length in metres: the model works in
/// metres, the paper works in millimetres, and the conversion lives here once.
String dimTextOfMetres(double m) => dimText(m * 1000);
