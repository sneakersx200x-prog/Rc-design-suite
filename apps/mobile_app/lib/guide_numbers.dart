// A number a guide step prints, with where it came from.
//
// The guide was text: a step said "use 0.5 %" and nothing in the model carried
// that number as a number, so nothing could be checked, counted or cited. This
// is the shape the generator emits behind --numbers, and the card renders it.

/// What kind of number this is.
enum NumberKind {
  /// Printed in the code or the sheet: it can be cited to a page.
  printed,

  /// Computed by the app's own engine from the step's inputs.
  computed,

  /// A number the step needs and the app does not produce. It is named so the
  /// gap is visible, not so a value can be assumed.
  refused,
}

/// One number on a step, with the clause and page it comes from.
///
/// Seven positional values, in the order the generator writes them:
/// [value], [label], [clause], [page], [kind], [source], [file].
class GuideNumber {
  const GuideNumber(
    this.value,
    this.label,
    this.clause,
    this.page,
    this.kind,
    this.source,
    this.file,
  );

  /// The number as the guide prints it, in the surface's own digits.
  final String value;

  /// What the number is for, in one phrase.
  final String label;

  /// The clause that prints it, e.g. '٦-٥-٢-٢-١'.
  final String clause;

  /// The printed page, e.g. '٦-٦١'.
  final String page;

  final NumberKind kind;

  /// Where the value came from: 'code', 'workbook', or the engineer.
  final String source;

  /// The file it was read from, with its digest when there is one.
  final String file;

  /// The clause and page as one string, for the card.
  String get cite => '$clause · ص.$page';
}
