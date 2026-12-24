// One tally for the open project.
//
// Every module screen used to work out its own state and print it, and nothing
// added those states up: there was no one number that described the project,
// and two screens could describe the same element in two ways without anyone
// noticing. This holds the result each screen already computed - it does not
// compute anything itself, and it does not run an engine to fill a gap.
//
// Three rules, because a stale number is worse than no number:
//
//  * the tally belongs to one project. Opening another project throws the
//    previous one's results away instead of leaving them under a new name.
//  * an element whose inputs change loses its result, and the block says
//    nothing about it until the screen computes it again.
//  * the number is labelled as the last computation, not as a final verdict.

import 'design/element_status.dart';

class ProjectVerdict {
  ProjectVerdict._();

  static final ProjectVerdict instance = ProjectVerdict._();

  String? _projectId;
  final Map<String, ElementStatus> _elements = <String, ElementStatus>{};
  DateTime? _at;

  /// The project these numbers belong to.
  String? get projectId => _projectId;

  /// When the last element was computed, or null when nothing has been.
  DateTime? get at => _at;

  /// True when no screen has computed an element of this project yet. The home
  /// block prints a dash then, not zeros: zero passed means every element was
  /// checked and none passed.
  bool get isEmpty => _elements.isEmpty;

  int get total => _elements.length;

  int get passed =>
      _elements.values.where((s) => s == ElementStatus.working).length;

  int get review =>
      _elements.values.where((s) => s == ElementStatus.review).length;

  int get failed =>
      _elements.values.where((s) => s == ElementStatus.fail).length;

  /// Records what a screen just computed for one element. The key is the
  /// screen's own name for the element, so a second computation of the same
  /// element replaces the first instead of counting twice.
  void record(String element, ElementStatus status) {
    _elements[element] = status;
    _at = DateTime.now();
  }

  /// The element changed, so its result is no longer true. Called from the
  /// screens when an input, a span or a load moves.
  void forget(String element) {
    if (_elements.remove(element) != null) _at = DateTime.now();
  }

  /// The project changed. Another project's numbers must not hang under this
  /// project's name, so the tally starts empty.
  void openProject(String? id) {
    if (_projectId == id) return;
    _projectId = id;
    _elements.clear();
    _at = null;
  }

  void clear() {
    _elements.clear();
    _at = null;
  }
}
