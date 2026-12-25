// The app's own words, in one list.
//
// The assistant answers from the guides the app already ships: every step of
// every element guide, with its check line, the sheet cell it comes from, its
// note and the clauses it cites. Nothing in this file is written by hand. A
// sentence here that is not in a guide is a sentence the assistant would be
// making up, and making up a clause number is the one thing he said not to do.
//
// What is deliberately absent: the guide's gaps, moves and "not read" lists.
// Those are about the guide's own coverage, not about a member the engineer is
// designing, and answering a question with them would read as an answer about
// his beam.

import '../beam_guide.dart';
import '../guide_numbers.dart' show GuideNumber;
import '../column_guide.dart';
import '../footing_guide.dart';
import '../slab_guide.dart';
import '../stair_guide.dart';
import '../wall_guide.dart';

/// One clause exactly as the guide prints it: the reference and its page.
class KbClause {
  const KbClause(this.ref, this.page);
  final String ref, page;

  /// "٤-٢-٢-٧ ص ٤-٣٩" in the app's own order: reference first, page after.
  @override
  String toString() => '$ref · $page';
}

/// One step of one element's guide, in the shape the search reads.
class KbEntry {
  const KbEntry({
    required this.module,
    required this.moduleAr,
    required this.id,
    required this.n,
    required this.title,
    required this.check,
    this.cell,
    this.note,
    required this.clauses,
    required this.status,
    this.numbers = const [],
  });

  /// The element, in the guide's own key: beams, columns, footings, pile caps,
  /// slabs, stairs, walls.
  final String module;
  final String moduleAr;

  /// The guide's step id (`BEAM-02`). Stable across releases, so a report can
  /// name a step the reader can find again.
  final String id;

  /// The step number as the guide prints it, in the language it was written in.
  final String n;

  final String title;

  /// The line the guide prints under the title: what the step checks.
  final String check;

  /// The sheet cell this step's number comes from, when it has one.
  final String? cell;

  /// The guide's note: what the number means and where it comes from.
  final String? note;

  final List<KbClause> clauses;

  /// The numbers this step prints, each with the guide's own label for it.
  /// This is where a symbol earns its Arabic: `q_u` is not explained by a
  /// dictionary the assistant wrote, it is labelled by the step that uses it.
  final List<GuideNumber> numbers;

  /// The guide's own status word (`inApp`, `partial`, `assumption`, …). Kept as
  /// a string so the assistant never grows its own vocabulary for it.
  final String status;

  /// Everything this step says, for the search to read.
  String get haystack => [
    title,
    check,
    ?note,
    ?cell,
    for (final c in clauses) '${c.ref} ${c.page}',
  ].join(' \n ');

  /// The first clause, or null when the guide cites none. A step with no clause
  /// is answered with "no clause" rather than with the nearest one.
  KbClause? get firstClause => clauses.isEmpty ? null : clauses.first;
}

List<KbEntry> _entriesFor({required String module, required String moduleAr}) =>
    [
      for (final s in _stepsOf(module))
        KbEntry(
          module: module,
          moduleAr: moduleAr,
          id: s.id,
          n: s.n,
          title: s.title,
          check: s.check,
          cell: s.cell,
          note: s.note,
          clauses: [for (final c in s.clauses) KbClause(c.ref, c.page)],
          status: s.status,
        ),
    ];

/// The guide steps of one element, flattened to the six fields every guide
/// shares. Each guide has its own step class, so this is the one place the app
/// lists them; adding an element means one line here and nothing else.
Iterable<_Step> _stepsOf(String module) sync* {
  switch (module) {
    case 'beams':
      for (final s in beamGuideSteps) {
        yield _Step(
          s.id,
          s.n,
          s.title,
          s.check,
          s.cell,
          s.note,
          [for (final c in s.clauses) _Ref(c.ref, c.page)],
          s.status.name,
          s.numbers,
        );
      }
    case 'columns':
      for (final s in columnGuideSteps) {
        yield _Step(
          s.id,
          s.n,
          s.title,
          s.check,
          s.cell,
          s.note,
          [for (final c in s.clauses) _Ref(c.ref, c.page)],
          s.status.name,
          s.numbers,
        );
      }
    case 'footings':
      for (final s in footingGuideSteps) {
        yield _Step(
          s.id,
          s.n,
          s.title,
          s.check,
          s.cell,
          s.note,
          [for (final c in s.clauses) _Ref(c.ref, c.page)],
          s.status.name,
          s.numbers,
        );
      }
    case 'pile caps':
      for (final s in capGuideSteps) {
        yield _Step(
          s.id,
          s.n,
          s.title,
          s.check,
          s.cell,
          s.note,
          [for (final c in s.clauses) _Ref(c.ref, c.page)],
          s.status.name,
          s.numbers,
        );
      }
    case 'slabs':
      for (final s in slabGuideSteps) {
        yield _Step(
          s.id,
          s.n,
          s.title,
          s.check,
          s.cell,
          s.note,
          [for (final c in s.clauses) _Ref(c.ref, c.page)],
          s.status.name,
          s.numbers,
        );
      }
    case 'stairs':
      for (final s in stairGuideSteps) {
        yield _Step(
          s.id,
          s.n,
          s.title,
          s.check,
          s.cell,
          s.note,
          [for (final c in s.clauses) _Ref(c.ref, c.page)],
          s.status.name,
          // The stair guide carries no numbers list; a step with none shows no
          // legend rather than an empty heading.
          const [],
        );
      }
    case 'walls':
      for (final s in wallGuideSteps) {
        yield _Step(
          s.id,
          s.n,
          s.title,
          s.check,
          s.cell,
          s.note,
          [for (final c in s.clauses) _Ref(c.ref, c.page)],
          s.status.name,
          s.numbers,
        );
      }
  }
}

class _Step {
  const _Step(
    this.id,
    this.n,
    this.title,
    this.check,
    this.cell,
    this.note,
    this.clauses,
    this.status,
    this.numbers,
  );
  final String id, n, title, check;
  final String? cell, note;
  final List<_Ref> clauses;
  final String status;
  final List<GuideNumber> numbers;
}

class _Ref {
  const _Ref(this.ref, this.page);
  final String ref, page;
}

/// The modules the assistant can answer about, in the order the app lists them.
const Map<String, String> kAssistantModules = {
  'slabs': 'البلاطات',
  'beams': 'الكمرات',
  'columns': 'الأعمدة',
  'footings': 'القواعد',
  'pile caps': 'قواعد الخوازيق',
  'stairs': 'السلالم',
  'walls': 'الحوائط',
};

/// The module a screen is about, from that screen's own title.
///
/// The assistant is opened while the reader is standing on a screen, and the
/// question "why did this fail" is about that screen. A title that is none of
/// the modules returns null: a screen that is not an element must not bend the
/// ranking toward an element it has nothing to do with.
String? moduleForScreenTitle(String? title) {
  final t = (title ?? '').trim();
  if (t.isEmpty) return null;
  for (final e in kAssistantModules.entries) {
    if (t.toLowerCase() == e.key || t == e.value) return e.key;
  }
  // The bar's title is the element's name, sometimes with the tab after it.
  for (final e in kAssistantModules.entries) {
    if (t.startsWith(e.value)) return e.key;
  }
  return null;
}

/// Every step of every guide. Built once, on first use: the guides are const
/// lists, but the flattened copy is not, and rebuilding it per keystroke is
/// work on the frame the reader is typing into.
final List<KbEntry> kAssistantKb = List<KbEntry>.unmodifiable([
  for (final e in kAssistantModules.entries)
    ..._entriesFor(module: e.key, moduleAr: e.value),
]);
