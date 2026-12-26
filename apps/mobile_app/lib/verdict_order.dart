/// The order a set of check lines is reduced to one verdict in.
///
/// FAIL first, then REVIEW, then anything that has no word at all, and PASS
/// only when every line is a pass. The order matters and it is not cosmetic: a
/// set holding one failure and one uncomputed check is a failure, not a review,
/// and a line that never ran must not be quieter than a line that passed.
///
/// This exists because a report reduced its checks with `startsWith` and
/// returned a pass for everything that matched nothing, so a check that never
/// ran - an empty string - read as a pass.
String worstVerdict(
  List<String> checks, {
  required String passLine,
  String emptyLine =
      'REVIEW: a check on this element has no verdict at all, so it is not closed',
}) {
  for (final c in checks) {
    if (c.startsWith('FAIL')) return c;
  }
  for (final c in checks) {
    if (c.startsWith('REVIEW')) return c;
  }
  for (final c in checks) {
    if (c.trim().isEmpty) return emptyLine;
  }
  return passLine;
}
