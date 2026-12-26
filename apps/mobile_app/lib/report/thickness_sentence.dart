// What set a thickness, said in the order the engine tried its candidates.
//
// A report that says "the depth check fixed the thickness" is wrong on every
// member whose thickness came from the anchorage, and it is wrong in the worst
// way: it reads as a reason and it is not one. So the sentence is built from the
// engine's own answer. The candidates are tried in one order - the 300 mm floor,
// the column section, the minimum thickness, the dowel anchorage, then the
// governing depth check - the winner is named, and the three depth demands are
// printed as numbers beside it so a reader can see how far the depth checks were
// from deciding.
//
// One sentence for footings, pile caps and combined footings, because the same
// question comes up on all three.
library;

/// The engine's candidates, in the order it takes them.
const List<String> kThicknessCandidateOrder = [
  'minimum',
  'column section',
  'minimum thickness',
  'depth',
];

/// Names the requirement that set [adoptedMm] and prints the depth demands.
///
/// [governing] is the engine's own key for the winning candidate:
/// 'punching', 'shear', 'flexure', 'anchorage' or 'minimum'.
String thicknessSentence({
  required double adoptedMm,
  required String governing,
  required double punchMm,
  required double shearMm,
  required double flexureMm,
  required double anchorageMm,
  /// The project's bottom cover, mm. Null when the caller does not hold it: the
  /// sentence then leaves the cover out rather than printing a number that
  /// belongs to another project.
  double? coverMm,
}) {
  final adopted = adoptedMm.toStringAsFixed(0);
  final demands =
      'punching would have needed ${punchMm.toStringAsFixed(0)}, '
      'one-way shear ${shearMm.toStringAsFixed(0)} and flexure '
      '${flexureMm.toStringAsFixed(0)}';
  switch (governing) {
    // Kept out of the order above, and the case is unreachable: a thickness is
    // never set by an anchorage. cl 6-7-1 (p.6-69) sets it; cl 4-2-5-1-ج
    // sets the bar. The branch stays so a stored design from before the
    // change still prints a sentence rather than nothing.
    case 'anchorage':
      // Named as an assumption with its clause, because that is what it is: the
      // embedment the engine uses, not a development length the page states.
      return 'The adopted $adopted mm is set by the dowel anchorage, at '
          '${anchorageMm.toStringAsFixed(0)} mm, not by a depth check: $demands. '
          'The 40 bar diameters are cl. 4-2-5-1-ج, p 4-51: a ribbed bar in '
          'compression is not to be anchored in less than 40 phi or 300 mm, '
          'whichever is greater, and nothing shortens it - a hook takes no '
          'reduction in compression and the 4-66 route comes out shorter, so '
          'the floor governs.'
          '${coverMm == null ? '' : ' The ${coverMm.toStringAsFixed(0)} mm bottom '
                    'cover and the 1.5 phi bar-layer allowance added to it are '
                    'the engine\'s own assumptions, not the clause\'s.'}';
    case 'minimum':
      return 'The adopted $adopted mm is the floor the engine will not go under '
          '(the 300 mm minimum, the column section or the configured minimum '
          'thickness, whichever is largest), not a depth check: $demands.';
    case 'punching':
    case 'shear':
    case 'flexure':
      final which = governing == 'shear' ? 'one-way shear' : governing;
      return 'The adopted $adopted mm is set by the $which depth, which was the '
          'deepest of the three demands: $demands.';
    default:
      return 'The adopted $adopted mm has no named requirement behind it: '
          '$demands.';
  }
}
