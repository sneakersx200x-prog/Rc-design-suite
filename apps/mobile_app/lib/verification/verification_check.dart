// What an element was checked for, and what it has to be tested for on site.
//
// A check that did not pass is not one thing. It can fail the code, it can fail
// to be evaluated because an input is missing, or the code can be silent about
// it - and a reader takes a red mark as a verdict on his element, so the three
// are three states with three words, never one "no". The same goes for the site
// side: a test the code does not require for this element is not a test the app
// forgot, and it is not a test borrowed from a neighbouring element either.
//
// Nothing here computes an engineering number. A row is written from an object
// an engine already produced - a verdict, a capacity, a spacing - so the tab and
// the module it sits in cannot say two different things about one element.
import '../l10n.dart';
import '../source_ref.dart';

/// How a check came out. Five states, because "no" is five different answers.
enum CheckVerdict {
  /// Compared against its limit and inside it.
  pass('PASS', 'عدّى'),

  /// Compared against its limit and outside it. The only state that is a
  /// verdict on the element itself.
  fail('FAIL', 'فشل'),

  /// Not compared: an input the comparison needs is not held, so nothing was
  /// computed. Not a failure, and never a pass.
  notComputed('NOT COMPUTED', 'مش محسوب'),

  /// Computed, with a question the engineer has to answer before it counts.
  review('REVIEW', 'مراجعة'),

  /// The code has no requirement for this element at all. Named so a reader
  /// sees that the silence is the code's, not the app's.
  ///
  /// Only for a case where no clause exists. Where a clause exists and the
  /// engine does not apply it, the state is [notChecked]: a requirement that
  /// exists and is never applied is the app's defect, and a word that says the
  /// code is silent would send the reader away from it.
  silent('CODE SILENT', 'الكود ساكت'),

  /// A clause exists and the engine does not apply it.
  ///
  /// This is the app's gap, not the code's, and it reads that way on the sheet:
  /// the row names the clause it is missing, so the reader can see what should
  /// have been checked and ask for it instead of moving on.
  notChecked('NOT CHECKED BY THE ENGINE', 'المحرك مابيفحصه'),

  /// The check does not apply to this design: the condition it tests is not
  /// present (every pile in compression, so there is no uplift to check).
  ///
  /// Not a pass - nothing was compared - and not a gap either.
  notApplicable('NOT APPLICABLE', 'مش منطبق');

  const CheckVerdict(this.en, this.ar);

  final String en, ar;

  String label() => pickText(ar, en);

  /// True only for the state that says the element itself is over a limit.
  bool get isFailure => this == fail;
}

/// How the thing was verified, which is not one question but three.
///
/// A number the app worked out is verified by calculation: the arithmetic is
/// checked, and nothing in the code says it. A number held to a clause of the
/// print is verified by the code. A number that comes back from a cube, a core
/// or a slump is verified by the laboratory, and no amount of arithmetic makes
/// it one of the other two. He has asked for the difference since the first day,
/// so every row says which one it is in a word.
enum CheckEvidence {
  code('CODE', 'كود'),
  calculation('CALCULATION', 'حساب'),
  laboratory('LABORATORY', 'معمل');

  const CheckEvidence(this.en, this.ar);

  final String en, ar;

  String label() => pickText(ar, en);
}

/// One check, as the element's own engine made it.
class VerificationCheck {
  const VerificationCheck({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.verdict,
    required this.source,
    this.value = '',
    this.limit = '',
    this.noteAr = '',
    this.noteEn = '',
    this.atMost = false,
    this.qualitative = false,
  });

  /// Stable id: the row is looked up by it in the tests, not by its position.
  final String id;

  final String nameAr, nameEn;

  /// True where the clause puts a ceiling on the value rather than a floor: a
  /// stirrup spacing is a ceiling, and a bar drawn from value/limit would read
  /// backwards for it - 200 mm against a 75 mm floor is not 267 % of a limit.
  final bool atMost;

  /// True where the two cells hold the things compared in words rather than
  /// two numbers under one rule: a band with a floor and a ceiling, or a
  /// condition on a stated input. The cells are still both filled - a
  /// qualitative row is not a licence for an empty one - and the numeric
  /// agreement test does not apply to it, because there is no single rule to
  /// read the two numbers against.
  final bool qualitative;

  /// This project's number, already formatted by the engine that produced it.
  /// Empty when the check was not computed, which is the honest state and not
  /// a zero.
  final String value;

  /// The limit it was compared with, with its unit. Empty only where the check
  /// has no numeric limit to state.
  final String limit;

  final CheckVerdict verdict;

  /// The clause and the printed page, or the word that says there is none.
  final SourceRef source;

  /// One line on what produced the verdict. Both halves are whole sentences:
  /// a screen set to English never draws an Arabic judgement inside it.
  final String noteAr, noteEn;

  String name() => pickText(nameAr, nameEn);

  String note() => pickText(noteAr, noteEn);

  /// The two numbers the row prints, parsed. Null when the cell holds no
  /// number, which is not the same as a zero.
  static double? numberIn(String s) {
    final m = RegExp(r'-?\d+(?:\.\d+)?').firstMatch(s);
    return m == null ? null : double.tryParse(m.group(0)!);
  }

  double? get providedNumber => numberIn(value);
  double? get requiredNumber => numberIn(limit);

  /// True when the verdict agrees with the two numbers under the rule the row
  /// declares: a floor passes when provided ≥ required, a ceiling when
  /// provided ≤ required. Null when the row holds no two numbers.
  ///
  /// This is the check the table cannot be trusted without. A row whose word
  /// disagrees with its own figures is worse than no row, because the word is
  /// what a reader believes.
  bool? get numbersAgree {
    if (qualitative) return null;
    final v = providedNumber;
    final l = requiredNumber;
    if (v == null || l == null || l <= 0) return null;
    if (verdict != CheckVerdict.pass && verdict != CheckVerdict.fail)
      return null;
    final within = atMost ? v <= l + 1e-9 : v >= l - 1e-9;
    return within == (verdict == CheckVerdict.pass);
  }

  /// Where the check stands. A clause that was read makes it the code's; with no
  /// clause behind it the number is the app's own arithmetic, and it says so.
  CheckEvidence get evidence =>
      source.isPrintedCode ? CheckEvidence.code : CheckEvidence.calculation;
}

/// One test the code requires on site for this element.
///
/// A row exists only where a clause was read: its condition or frequency is
/// quoted from the print, and a page is carried with it. An element the code is
/// silent about carries no rows and says so in [ElementVerification], rather
/// than borrowing a neighbouring element's test.
/// What a site test is attached to.
///
/// Chapter 8 attaches its tests to the work, not to a member: the cubes are
/// taken per pour, the steel tests are taken per consignment, and the steam
/// cycle belongs to a precast element. So the scope is the thing the clause
/// names, and an element's tab carries the scopes the element actually has -
/// a precast row cannot land on a cast-in-situ slab, and a reinforcement row
/// cannot land on an element with no steel in it.
enum SiteScope {
  /// The concrete of the element: its materials, its trial mix, its slump, its
  /// cubes, its curing, its formwork, its tolerances.
  pour,

  /// The reinforcement in it: the bar properties, the rust and the mill scale,
  /// the cover and the spacers that hold it, the welded crossing bars.
  reinforcement,

  /// A precast member's own steam cycle. No element of this app is precast, so
  /// no tab carries it - and the row stays in the catalogue with the page that
  /// prints it rather than being deleted as if the code never asked.
  precast,
}

class SiteTest {
  const SiteTest({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.conditionAr,
    required this.conditionEn,
    required this.source,
    this.stageAr = '',
    this.stageEn = '',
    this.scope = SiteScope.pour,
  });

  final String id;
  final String nameAr, nameEn;

  /// When in the pour the test happens: before, during, after. Rows are shown
  /// under it, because a list that mixes a cement certificate with a 28-day
  /// cube reads as one checklist and it is not one.
  final String stageAr, stageEn;

  /// The condition, the frequency, or the acceptance rule, as the clause states
  /// it. Quoted from the print, not paraphrased into a rule of the app's own.
  final String conditionAr, conditionEn;

  final SourceRef source;

  /// What the clause attaches this test to. See [SiteScope].
  final SiteScope scope;

  String name() => pickText(nameAr, nameEn);

  String condition() => pickText(conditionAr, conditionEn);

  String stage() => pickText(stageAr, stageEn);

  /// A site test is verified in the laboratory or on the site. The clause that
  /// requires it is the code's, and the result that satisfies it is not.
  CheckEvidence get evidence => CheckEvidence.laboratory;
}

/// A clause that applies to this element and has not been read yet: named with
/// its page so the reader sees the gap instead of a shorter list that looks
/// complete.
class UnreadClause {
  const UnreadClause({
    required this.source,
    required this.titleAr,
    required this.titleEn,
  });

  final SourceRef source;
  final String titleAr, titleEn;

  String title() => pickText(titleAr, titleEn);
}

/// One element's whole tab: what was verified, and what has to be tested.
class ElementVerification {
  const ElementVerification({
    required this.elementId,
    required this.checks,
    this.siteTests = const <SiteTest>[],
    this.siteTestsNoteAr = '',
    this.siteTestsNoteEn = '',
    this.pendingClauses = const <UnreadClause>[],
    this.checksNoteAr = '',
    this.checksNoteEn = '',
  });

  /// The module id the tab belongs to, e.g. 'slabs'.
  final String elementId;

  final List<VerificationCheck> checks;
  final List<SiteTest> siteTests;

  /// What the check list does not contain, and why. Printed under the rows, so
  /// a reader who expects a row finds the sentence that says why it is not
  /// there instead of adding one to fill the space.
  final String checksNoteAr, checksNoteEn;

  String checksNote() => pickText(checksNoteAr, checksNoteEn);

  /// Clauses that apply here and nobody has read yet. Shown by name and page,
  /// never counted as a row that passed.
  final List<UnreadClause> pendingClauses;

  /// Why the site section holds what it holds. Printed under the rows, so an
  /// empty section reads as "not read yet" rather than "nothing required".
  final String siteTestsNoteAr, siteTestsNoteEn;

  /// The worst thing on the tab, in the order a reader cares about: a failure
  /// first, then a question, then an unevaluated check, then the code's silence.
  CheckVerdict get verdict {
    for (final v in [
      CheckVerdict.fail,
      CheckVerdict.review,
      CheckVerdict.notComputed,
      CheckVerdict.silent,
    ]) {
      if (checks.any((c) => c.verdict == v)) return v;
    }
    return CheckVerdict.pass;
  }

  int countOf(CheckVerdict v) => checks.where((c) => c.verdict == v).length;

  String siteTestsNote() => pickText(siteTestsNoteAr, siteTestsNoteEn);
}
