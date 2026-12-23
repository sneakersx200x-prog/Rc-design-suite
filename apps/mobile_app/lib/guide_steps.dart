// One guide, five elements: walls, beams, columns, footings, pile caps.
//
// The walls guide is a screen of its own, built from wall_guide.dart. The beams
// and columns guides are data files of the same shape, so they are shown by the
// same screen and the same card: a step number, the step's title, its status,
// the check line, the sheet cell it comes from, the note, and the clauses with
// their pages. Three guides that look like three different documents would make
// the reader learn the format twice.
import 'package:material_ui/material_ui.dart';

import 'beam_guide.dart';
import 'design/eq_view.dart';
import 'eq/eq_node.dart';
import 'column_guide.dart';
import 'footing_guide.dart';
import 'design/sheet_scaffold.dart';
import 'design/system/tokens.dart';
import 'design/tokens.dart';
import 'l10n.dart';

/// A clause reference is read left to right even inside an Arabic sentence: the
/// code prints ٦-٧-٢-٢-٥ with the ٦ on the left, and a bidi paragraph reverses
/// an Arabic-Indic number run on its own. Each run is set as its own LTR span,
/// which the layout engine honours, rather than left to the paragraph.
final RegExp _numberRun = RegExp('[\u0660-\u0669]+(?:-[\u0660-\u0669]+)*');

/// A run of Latin letters, Western digits, or the symbols a law is made of. A
/// guide sentence is Arabic and carries laws inside it, and the layout engine
/// reorders a Latin or numeric run that sits in a right-to-left paragraph: the
/// words stay where they were written and the numbers move, so the sentence
/// prints something nobody wrote and reads as correct while it does it. Each
/// such run is set as its own left-to-right span.
final RegExp _latinRun = RegExp(
  r'[A-Za-z0-9][A-Za-z0-9._\-+/=<>≤≥√·×%()^ ]*[A-Za-z0-9%)\]]|[A-Za-z]',
);

/// True when the string mixes Arabic and Latin script, which is the only case
/// that needs the isolation: a pure Arabic line and a pure Latin line are each
/// laid out in their own direction and neither reorders.
bool mixesScripts(String s) =>
    RegExp('[\u0600-\u06FF]').hasMatch(s) && RegExp('[A-Za-z]').hasMatch(s);

/// Isolates every Latin or numeric run inside an Arabic sentence, so the runs
/// keep their own order. Arabic-Indic numbers are isolated too, for the same
/// reason and with the same pair, which the layout engine honours inside a
/// right-to-left paragraph unlike the isolate pair it drops.
String isolateRuns(String s) {
  if (!mixesScripts(s)) return citeNumber(s);
  final out = StringBuffer();
  var i = 0;
  for (final m in _latinRun.allMatches(s)) {
    out.write(citeNumber(s.substring(i, m.start)));
    out.write('\u202D${m[0]}\u202C');
    i = m.end;
  }
  out.write(citeNumber(s.substring(i)));
  return out.toString();
}

/// The base direction a guide string is set in. The app's own direction is left
/// to right, so an Arabic paragraph left to inherit it is laid out with a
/// left-to-right base and every number and punctuation mark at a run boundary
/// lands in the wrong place: a reader sees «٠٫٢٤ أو أو ٧٠٪» and clause numbers
/// written backwards. An Arabic line is set right to left, on purpose, wherever
/// it is drawn.
TextDirection directionOf(String s) => RegExp('[\u0600-\u06FF]').hasMatch(s)
    ? TextDirection.rtl
    : TextDirection.ltr;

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

/// The strong left-to-right override (U+202D) and its pop (U+202C), which the
/// layout engine honours inside a right-to-left paragraph, unlike the isolate
/// pair that Skia drops.
String citeNumber(String s) =>
    s.replaceAllMapped(_numberRun, (m) => '\u202D${m[0]}\u202C');

Widget citeText(String s, TextStyle style) => Text(citeNumber(s), style: style);

/// The guide data carries ** around emphasised words. The cards do not render
/// markdown, so the marks are dropped rather than shown to the reader as stars.
String plain(String s) => s.replaceAll('**', '');

String citeLine(String ref, String page) =>
    '${citeNumber(ref)} · p ${citeNumber(page)}';

/// Where a step's number comes from. The words and the colours are the walls
/// guide's own, so the three guides read the same.
enum GuideStatus { missing, sheetOnly, inApp, assumption, notRead }

const _statusAr = {
  GuideStatus.missing: 'مفيش خانة',
  GuideStatus.sheetOnly: 'في الشيت بس',
  GuideStatus.inApp: 'منفّذ',
  GuideStatus.assumption: 'افتراض',
  GuideStatus.notRead: 'لسه مقروء',
};

const _statusFg = {
  GuideStatus.missing: Color(0xFF9B3B2E),
  GuideStatus.sheetOnly: Color(0xFF8A6412),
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
}

GuideStatus _beamStatus(BeamStepStatus s) => switch (s) {
  BeamStepStatus.missing => GuideStatus.missing,
  BeamStepStatus.sheetOnly => GuideStatus.sheetOnly,
  BeamStepStatus.inApp => GuideStatus.inApp,
  BeamStepStatus.assumption => GuideStatus.assumption,
};

GuideStatus _footingStatus(FootingStepStatus s) => switch (s) {
  FootingStepStatus.missing => GuideStatus.missing,
  FootingStepStatus.sheetOnly => GuideStatus.sheetOnly,
  FootingStepStatus.inApp => GuideStatus.inApp,
  FootingStepStatus.assumption => GuideStatus.assumption,
  FootingStepStatus.notRead => GuideStatus.notRead,
};

GuideStatus _columnStatus(ColumnStepStatus s) => switch (s) {
  ColumnStepStatus.missing => GuideStatus.missing,
  ColumnStepStatus.sheetOnly => GuideStatus.sheetOnly,
  ColumnStepStatus.inApp => GuideStatus.inApp,
  ColumnStepStatus.assumption => GuideStatus.assumption,
  ColumnStepStatus.notRead => GuideStatus.notRead,
};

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
    final p = Sheet.p;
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
            fontFamilyFallback: const ['NotoSansArabic'],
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
    final p = Sheet.p;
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
                  tr('مش منفّذ'),
                  style: const TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: ['NotoSansArabic'],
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
                    fontFamilyFallback: const ['NotoSansArabic'],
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
              fontFamilyFallback: const ['NotoSansArabic'],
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
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 11.5,
              height: 1.5,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${tr('التطبيق دلوقتي')}: ${plain(tr(gap.app))}',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 11,
              height: 1.5,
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
    final p = Sheet.p;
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
                    fontFamilyFallback: ['NotoSansArabic'],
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
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 11,
              height: 1.5,
              color: p.muted,
              decoration: TextDecoration.lineThrough,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            plain(tr(move.now)),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 12,
              height: 1.5,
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
      footer: 'غير مُتحقَّق منه — لا يُستخدم في تصميم نهائي',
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
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 11.5,
                  height: 1.5,
                  color: Sheet.p.inkSoft,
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
    final p = Sheet.p;
    const manrope = ['Manrope'];
    const arabic = ['NotoSansArabic'];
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
                height: 1.45,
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
                height: 1.4,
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
              widget.text,
              widget.style,
              maxLines: _open || !overflows ? null : 4,
            ),
            if (overflows)
              GestureDetector(
                onTap: () => setState(() => _open = !_open),
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    _open ? tr('أقل') : tr('الباقي'),
                    style: widget.style.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Sheet.p.muted,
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
