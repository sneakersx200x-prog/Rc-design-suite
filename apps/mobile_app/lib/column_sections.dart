// The key a column's section is stored under, in one place.
//
// Two readers need it: the plane frame, which solves one line at a time, and
// the space frame, which solves the whole building. Both have to find the same
// section for the same column at the same storey, or they are solving two
// different buildings and calling it a comparison.
//
// It is per storey BAND, not per column, and the reason is written where it was
// first needed: a column that steps down between bands is stiffer at the bottom
// than at the top, and a frame solved on one section for the whole height is
// solved on a column the design does not build. The band of a storey is its
// group, cut by the same floors-per-group the design uses.

/// The storey's band number, 1-based, at [floorsPerGroup] storeys a band.
///
/// [level] is 0 for the storey between the base and the first floor, which is
/// the convention both frames already use.
int columnBandFor(int level, int floorsPerGroup) {
  // A group of zero floors is not a group. A caller that passes 0 is either
  // uninitialised or means "no grouping", and those are not the same building;
  // guessing "no grouping" hands back a frame nobody asked for. Pass 1 for one
  // storey per band.
  if (floorsPerGroup < 1) {
    throw ArgumentError.value(
      floorsPerGroup,
      'floorsPerGroup',
      'a storey band needs at least one storey: pass 1 for one storey per band',
    );
  }
  return (level ~/ floorsPerGroup) + 1;
}

/// The key a column's section is stored under: `C3-G2`, column C3 in band 2.
String columnSectionKey(String columnId, int level, int floorsPerGroup) =>
    '$columnId-G${columnBandFor(level, floorsPerGroup)}';
