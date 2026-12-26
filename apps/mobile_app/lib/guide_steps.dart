// One guide, five elements: walls, beams, columns, footings, pile caps.
//
// The walls guide is a screen of its own, built from wall_guide.dart. The beams
// and columns guides are data files of the same shape, so they are shown by the
// same screen and the same card: a step number, the step's title, its status,
// the check line, the sheet cell it comes from, the note, and the clauses with
// their pages. Three guides that look like three different documents would make
// the reader learn the format twice.
import 'guide_numbers.dart';

import 'package:material_ui/material_ui.dart';

import 'beam_guide.dart';
import 'design/eq_view.dart';
import 'text/bidi.dart';
export 'text/bidi.dart' show citeNumber, directionOf, isolateRuns, mixesScripts;
import 'eq/eq_node.dart';
import 'column_guide.dart';
import 'footing_guide.dart';
import 'slab_guide.dart';
import 'stair_guide.dart';
import 'wall_guide.dart';
import 'waffle_guide.dart';
import 'ribbed_guide.dart';
import 'panelled_guide.dart';
import 'design/sheet_scaffold.dart';
import 'design/system/tokens.dart';
import 'design/tokens.dart';
import 'l10n.dart';

/// A clause reference is read left to right even inside an Arabic sentence: the
/// code prints 6-7-2-2-5 with the 6 on the left, and a bidi paragraph reverses
/// an Arabic-Indic number run on its own. Each run is set as its own LTR span,
/// which the layout engine honours, rather than left to the paragraph.
/// The one way a guide string reaches the reader: its own base direction, the
/// Latin and numeric runs isolated, and then drawn.
Widget guideText(String s, TextStyle style, {int? maxLines, TextAlign? align}) {
  final dir = directionOf(s);
  return Directionality(
    textDirection: dir,
    child: Text(
      isolateRuns(s),
      style: style,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      textAlign: align ?? (dir == TextDirection.rtl ? TextAlign.right : null),
    ),
  );
}

Widget citeText(String s, TextStyle style) => Text(citeNumber(s), style: style);

/// The guide data carries ** around emphasised words. The cards do not render
/// markdown, so the marks are dropped rather than shown to the reader as stars.
String plain(String s) => s.replaceAll('**', '');

String citeLine(String ref, String page) =>
    '${citeNumber(ref)} · p ${citeNumber(page)}';

/// Where a step's number comes from. The words and the colours are the walls
/// guide's own, so the three guides read the same.
/// Where a card's number stands. [partial] is a card the app computes part of
/// and does not compute the rest: it is not "in app" and it is not "missing",
/// and showing it as either is a claim the card cannot support.
enum GuideStatus { missing, sheetOnly, partial, inApp, assumption, notRead }

const _statusAr = {
  GuideStatus.missing: 'مفيش خانة',
  GuideStatus.sheetOnly: 'في الشيت بس',
  GuideStatus.partial: 'جزئي',
  GuideStatus.inApp: 'منفذ',
  GuideStatus.assumption: 'افتراض',
  GuideStatus.notRead: 'لسه مقروء',
};

const _statusFg = {
  GuideStatus.missing: Color(0xFF9B3B2E),
  GuideStatus.sheetOnly: Color(0xFF8A6412),
  // Between the sheet-only and the built green: a card with half a number is
  // not a card that is done, and its colour must not say it is.
  GuideStatus.partial: Color(0xFF2E6B7A),
  GuideStatus.inApp: Color(0xFF2F6B3C),
  GuideStatus.assumption: Color(0xFF5B3F7A),
  GuideStatus.notRead: Color(0xFF52667D),
};

const _statusTint = {
  GuideStatus.missing: Color(0xFFF0E2E0),
  GuideStatus.sheetOnly: Color(0xFFF5EBD4),
  GuideStatus.inApp: Color(0xFFDFEBDD),
  GuideStatus.assumption: Color(0xFFF3EDF8),
  GuideStatus.notRead: Color(0xFFE4E9F2),
};

/// One step, flattened so a wall, a beam and a column step can share a card.
class GuideStepData {
  const GuideStepData({
    required this.n,
    required this.title,
    required this.check,
    required this.clauses,
    required this.status,
    this.cell,
    this.note,
    this.eq,
    this.numbers = const [],
  });

  final String n, title, check;
  final String? cell, note;

  /// Each clause as 'reference · page'.
  final List<String> clauses;
  final GuideStatus status;

  /// The law this step applies, as parts, with the clause and page it was read
  /// from. A step the guide has no equation for simply has none, and the card
  /// draws no equation area at all: no placeholder, no empty fraction.
  final EqRef? eq;

  /// The numbers this step prints, each with the clause and page it came from.
  /// Empty when the step prints none, which is most of them.
  final List<GuideNumber> numbers;
}

/// A generated guide's status, matched by name against the renderer's own
/// states. The generator emits only the states a guide actually uses, so a
/// switch that names them would stop compiling the moment a guide loses one;
/// the name is the contract instead.
GuideStatus _statusOf(Enum s) {
  for (final g in GuideStatus.values) {
    if (g.name == s.name) return g;
  }
  return GuideStatus.missing;
}

GuideStatus _beamStatus(BeamStepStatus s) => _statusOf(s);

GuideStatus _footingStatus(FootingStepStatus s) => _statusOf(s);

GuideStatus _columnStatus(ColumnStepStatus s) => _statusOf(s);

GuideStatus _stairStatus(StairStepStatus s) => _statusOf(s);

List<GuideStepData> beamGuideStepData() => [
  for (final s in beamGuideSteps)
    GuideStepData(
      n: s.n,
      title: s.title,
      check: s.check,
      cell: s.cell,
      note: s.note,
      clauses: [for (final c in s.clauses) citeLine(c.ref, c.page)],
      status: _beamStatus(s.status),
      eq: s.eq,
    ),
];

GuideStatus _slabStatus(SlabStepStatus s) => _statusOf(s);

List<GuideStepData> slabGuideStepData() => [
  for (final s in slabGuideSteps)
    GuideStepData(
      n: s.n,
      title: s.title,
      check: s.check,
      cell: s.cell,
      note: s.note,
      clauses: [for (final c in s.clauses) citeLine(c.ref, c.page)],
      status: _slabStatus(s.status),
      eq: s.eq,
    ),
];

List<GuideStepData> stairGuideStepData() => [
  for (final s in stairGuideSteps)
    GuideStepData(
      n: s.n,
      title: s.title,
      check: s.check,
      cell: s.cell,
      note: s.note,
      clauses: [for (final c in s.clauses) citeLine(c.ref, c.page)],
      status: _stairStatus(s.status),
      eq: s.eq,
    ),
];

List<GuideStepData> columnGuideStepData() => [
  for (final s in columnGuideSteps)
    GuideStepData(
      n: s.n,
      title: s.title,
      check: s.check,
      cell: s.cell,
      note: s.note,
      clauses: [for (final c in s.clauses) citeLine(c.ref, c.page)],
      status: _columnStatus(s.status),
      eq: s.eq,
      numbers: s.numbers,
    ),
];

List<GuideStepData> footingGuideStepData() => [
  for (final s in footingGuideSteps)
    GuideStepData(
      n: s.n,
      title: s.title,
      check: s.check,
      cell: s.cell,
      note: s.note,
      clauses: [for (final c in s.clauses) citeLine(c.ref, c.page)],
      status: _footingStatus(s.status),
      eq: s.eq,
      numbers: s.numbers,
    ),
];

GuideStatus _waffleStatus(WaffleStepStatus s) => _statusOf(s);

GuideStatus _ribbedStatus(RibbedStepStatus s) => _statusOf(s);

GuideStatus _panelledStatus(PanelledStepStatus s) => _statusOf(s);

/// The waffle slab's guide. The app designs a ribbed slab on the hollow block
/// screen and has no waffle screen yet, so the guide is the only place the
/// waffle's clauses (6-2-3 p.6-15) are read together.
List<GuideStepData> waffleGuideStepData() => [
  for (final s in waffleGuideSteps)
    GuideStepData(
      n: s.n,
      title: s.title,
      check: s.check,
      cell: s.cell,
      note: s.note,
      clauses: [for (final c in s.clauses) citeLine(c.ref, c.page)],
      status: _waffleStatus(s.status),
      eq: s.eq,
    ),
];

List<GuideStepData> ribbedGuideStepData() => [
  for (final s in ribbedGuideSteps)
    GuideStepData(
      n: s.n,
      title: s.title,
      check: s.check,
      cell: s.cell,
      note: s.note,
      clauses: [for (final c in s.clauses) citeLine(c.ref, c.page)],
      status: _ribbedStatus(s.status),
      eq: s.eq,
    ),
];

List<GuideStepData> panelledGuideStepData() => [
  for (final s in panelledGuideSteps)
    GuideStepData(
      n: s.n,
      title: s.title,
      check: s.check,
      cell: s.cell,
      note: s.note,
      clauses: [for (final c in s.clauses) citeLine(c.ref, c.page)],
      status: _panelledStatus(s.status),
      eq: s.eq,
    ),
];

GuideStatus _wallStatus(WallStepStatus s) => _statusOf(s);

List<GuideStepData> wallGuideStepData() => [
  for (final s in wallGuideSteps)
    GuideStepData(
      n: s.n,
      title: s.title,
      check: s.check,
      cell: s.cell,
      note: s.note,
      clauses: [for (final c in s.clauses) citeLine(c.ref, c.page)],
      status: _wallStatus(s.status),
      eq: s.eq,
      numbers: s.numbers,
    ),
];

List<GuideStepData> capGuideStepData() => [
  for (final s in capGuideSteps)
    GuideStepData(
      n: s.n,
      title: s.title,
      check: s.check,
      cell: s.cell,
      note: s.note,
      clauses: [for (final c in s.clauses) citeLine(c.ref, c.page)],
      status: _footingStatus(s.status),
      eq: s.eq,
      numbers: s.numbers,
    ),
];

/// A gap the guide states: what the app does not do, under which clause, and
/// why it matters. Flattened like a step so the card is the same card.
class GuideGapData {
  const GuideGapData({
    required this.title,
    required this.clause,
    required this.app,
    required this.why,
  });
  final String title, clause, app, why;
}

/// A citation the page moved: what was believed, and what the page says.
class GuideMoveData {
  const GuideMoveData({
    required this.ref,
    required this.was,
    required this.now,
  });
  final String ref, was, now;
}

List<GuideGapData> footingGuideGapData() => [
  for (final g in footingGuideGaps)
    GuideGapData(title: g.title, clause: g.clause, app: g.app, why: g.why),
];

List<GuideMoveData> footingGuideMoveData() => [
  for (final m in footingGuideMoves)
    GuideMoveData(ref: m.ref, was: m.was, now: m.now),
];

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.ar,
    required this.count,
    required this.color,
  });

  final String ar;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          tr(ar),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: p.ink,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '$count',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}

class GuideGapCard extends StatelessWidget {
  const GuideGapCard({super.key, required this.gap});

  final GuideGapData gap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0E2E0),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  tr('NOT DONE'),
                  style: const TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF9B3B2E),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isolateRuns(plain(tr(gap.title))),
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: p.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          citeText(
            plain(tr(gap.clause)),
            TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: p.muted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            plain(tr(gap.why)),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11.5,
              height: lineHeight(1.5),
              color: p.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${tr('THE APP NOW')}: ${plain(tr(gap.app))}',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11,
              height: lineHeight(1.5),
              color: p.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class GuideMoveCard extends StatelessWidget {
  const GuideMoveCard({super.key, required this.move});

  final GuideMoveData move;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5EBD4),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: citeText(
                  move.ref,
                  const TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF8A6412),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            plain(tr(move.was)),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11,
              height: lineHeight(1.5),
              color: p.muted,
              decoration: TextDecoration.lineThrough,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            plain(tr(move.now)),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 12,
              height: lineHeight(1.5),
              fontWeight: FontWeight.w600,
              color: p.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// The steps, as cards. Same card for every element.
class GuideStepsScreen extends StatelessWidget {
  const GuideStepsScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.steps,
    this.gaps = const [],
    this.moves = const [],
    this.intro = const [],
  });

  final String title, subtitle;
  final List<GuideStepData> steps;

  /// What the guide wants said before the steps: the shape of the law, the trap
  /// in the wording, what the numbers have to satisfy. Drawn above them.
  final List<String> intro;

  /// What the app still does not do, and what the page says rather than the
  /// sheet. Empty for a guide that has neither.
  final List<GuideGapData> gaps;
  final List<GuideMoveData> moves;

  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      title: title,
      subtitle: subtitle,
      stateWord: trf('{0} STEPS', ['${steps.length}']),
      stateColor: MColors.blue500,
      tabs: const [],
      tabIndex: 0,
      // One sentence, one key: this footer was a second copy of the sheet's
      // banner, and the two drifted apart on the dash.
      footer: tr('NOT VERIFIED - DO NOT USE FOR FINAL DESIGN'),
      onTab: (_) {},
      children: [
        if (intro.isNotEmpty) ...[
          for (final line in intro)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                plain(tr(line)),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 11.5,
                  height: lineHeight(1.5),
                  color: context.palette.inkSoft,
                ),
              ),
            ),
          const SizedBox(height: Space.sm),
        ],
        for (final s in steps) ...[
          GuideStepCard(step: s),
          const SizedBox(height: Space.sm),
        ],
        if (gaps.isNotEmpty) ...[
          const SizedBox(height: Space.md),
          _SectionTitle(
            ar: 'نواقص لسه في التطبيق',
            count: gaps.length,
            color: const Color(0xFF9B3B2E),
          ),
          const SizedBox(height: Space.sm),
          for (final g in gaps) ...[
            GuideGapCard(gap: g),
            const SizedBox(height: Space.sm),
          ],
        ],
        if (moves.isNotEmpty) ...[
          const SizedBox(height: Space.md),
          _SectionTitle(
            ar: 'إحالات اتصلحت من الورق',
            count: moves.length,
            color: const Color(0xFF8A6412),
          ),
          const SizedBox(height: Space.sm),
          for (final m in moves) ...[
            GuideMoveCard(move: m),
            const SizedBox(height: Space.sm),
          ],
        ],
      ],
    );
  }
}

class GuideStepCard extends StatelessWidget {
  const GuideStepCard({super.key, required this.step});

  final GuideStepData step;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    const arabic = ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'];
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.fill.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  step.n,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: arabic,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: p.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: guideText(
                  plain(tr(step.title)),
                  TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: arabic,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: p.ink,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: _statusTint[step.status],
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _statusAr[step.status] ?? '',
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: arabic,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: _statusFg[step.status],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // A check that states several cases is written one case per line,
          // and the line breaks are kept: joined into a paragraph they reorder
          // into an order the formula does not have.
          for (final line in plain(tr(step.check)).split('\n'))
            guideText(
              line,
              TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: arabic,
                fontSize: 11.5,
                height: lineHeight(1.45),
                color: p.inkSoft,
              ),
            ),
          if (step.eq != null) ...[
            const SizedBox(height: 8),
            EqCard(
              step.eq!,
              size: 13,
              color: p.ink,
              background: p.fill.withValues(alpha: 0.04),
              border: p.hairline,
              cite: step.eq!.ref.isEmpty && step.eq!.page.isEmpty
                  ? null
                  : citeLine(step.eq!.ref, step.eq!.page),
            ),
          ],
          if (step.cell != null) ...[
            const SizedBox(height: 5),
            guideText(
              plain(step.cell!),
              TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: arabic,
                fontSize: 10.5,
                color: p.muted,
              ),
            ),
          ],
          if (step.note != null) ...[
            const SizedBox(height: 5),
            // A note is a paragraph, and some of them are long enough to bury
            // the step under them. Four lines, and the rest behind a tap.
            _FoldableNote(
              text: plain(tr(step.note!)),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: arabic,
                fontSize: 10.5,
                height: lineHeight(1.4),
                color: p.mutedDeep,
              ),
            ),
          ],
          if (step.clauses.isNotEmpty) ...[
            const SizedBox(height: 7),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final c in step.clauses)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: p.fill.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: citeText(
                      c,
                      TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: arabic,
                        fontSize: 9.5,
                        color: p.muted,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          // The numbers this step prints, each with the clause and page it came
          // from. A refused number is drawn in the review colour and says it is
          // refused: the step needs a value the app does not produce, and that
          // is a gap to see, not a blank to fill.
          if (step.numbers.isNotEmpty) ...[
            const SizedBox(height: 7),
            for (final num in step.numbers)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      num.value,
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: arabic,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: num.kind == NumberKind.refused
                            ? p.review
                            : p.fill,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        // A word as well as a colour: orange reads as
                        // "warning" to one reader and "error" to another, and a
                        // colour is a label only for people who already know
                        // the convention.
                        '${num.label} · ${num.cite}'
                        '${num.kind == NumberKind.refused ? ' · مرفوض' : ''}',
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: arabic,
                          fontSize: 9.5,
                          color: p.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// A note, four lines by default, the rest behind a tap.
class _FoldableNote extends StatefulWidget {
  const _FoldableNote({required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  State<_FoldableNote> createState() => _FoldableNoteState();
}

/// The text as far as the fold shows it, cut back to the last whole word.
String _upToWholeWord(String text, TextPainter painter, double width) {
  final at = painter
      .getPositionForOffset(Offset(width, painter.height - 1))
      .offset
      .clamp(0, text.length);
  if (at >= text.length) return text;
  final space = text.lastIndexOf(' ', at);
  final cut = space > 0 ? space : at;
  return '${text.substring(0, cut).trimRight()}…';
}

class _FoldableNoteState extends State<_FoldableNote> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // The tap only exists when there is something behind it: a short note
        // that fits in four lines gets no control at all.
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: widget.style),
          textDirection: directionOf(widget.text),
          maxLines: 4,
        )..layout(maxWidth: constraints.maxWidth);
        final overflows = painter.didExceedMaxLines;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            guideText(
              _open || !overflows
                  ? widget.text
                  // The fold stops at a whole word. Clipping at the glyph cut
                  // the sentence inside an identifier - "panelled_bea..." - and
                  // a name with no end reads as a broken string rather than as
                  // a paragraph with more behind it.
                  : _upToWholeWord(widget.text, painter, constraints.maxWidth),
              widget.style,
            ),
            if (overflows)
              GestureDetector(
                onTap: () => setState(() => _open = !_open),
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    _open ? tr('LESS') : tr('THE REST'),
                    style: widget.style.copyWith(
                      fontWeight: FontWeight.w700,
                      color: context.palette.muted,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
