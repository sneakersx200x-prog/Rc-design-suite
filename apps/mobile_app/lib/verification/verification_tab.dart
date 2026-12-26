// The tab itself: two sections, one per question the engineer asks of an
// element.
//
//  1. What was verified - every check the element's engine makes, with this
//     project's number, the limit it was compared with, the verdict, and the
//     clause and page it stands on.
//  2. What has to be tested on site - the tests the code requires for this
//     work, with the condition or frequency the clause states.
//
// The two are drawn by one widget so a module cannot present the first and
// forget the second, and so the same words are used for a verdict on every
// screen. A row carries no mark that is only a colour: the verdict is a word.
import 'package:material_ui/material_ui.dart';

import '../design/sheet_scaffold.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../l10n.dart';
import '../source_ref.dart';
import 'site_tests.dart';
import 'verification_check.dart';

/// A number and its unit are one run, and it reads left to right even inside an
/// Arabic sentence. Left to the paragraph's own direction the unit is laid out
/// before the digits it belongs to, and the row prints «kNm 112.5» where it
/// means 112.5 kNm: the same figure, read as a different one. The isolate is
/// invisible; it only stops the paragraph reordering the run.
final RegExp _numberUnitRun = RegExp(
  r'[-+]?\d[\d,]*(?:\.\d+)?\s?(?:kNm|kN\.m|kN/m²|kN/m2|kN|MPa|mm²|mm2|mm|m³|m3|m|%|°|kg)',
);

String _ltrRuns(String s) =>
    s.replaceAllMapped(_numberUnitRun, (m) => '\u2066${m[0]}\u2069');

class VerificationTab extends StatelessWidget {
  const VerificationTab({
    super.key,
    required this.sheet,
    this.siteTestsOpen = true,
    this.onToggleSiteTests,
  });

  final ElementVerification sheet;

  /// Whether the site tests are showing. Forty rows of laboratory clauses
  /// between the checks and the drawing is the same fault as an input below the
  /// fold: the thing a man needs is off the bottom of the screen. A screen that
  /// has somewhere else to go passes a toggle and starts closed.
  final bool siteTestsOpen;

  /// Null leaves the section as it was, open and not collapsible.
  final VoidCallback? onToggleSiteTests;

  Color _verdictColour(BuildContext context, CheckVerdict v) {
    final p = context.palette;
    switch (v) {
      case CheckVerdict.pass:
        return p.pass;
      case CheckVerdict.fail:
        return p.fail;
      case CheckVerdict.review:
        return p.review;
      case CheckVerdict.notComputed:
        return p.mutedDeep;
      case CheckVerdict.silent:
        return p.muted;
      // The engine's own gap is painted like a review, not like a silence: a
      // reader scanning the colours must not read "nothing to see here".
      case CheckVerdict.notChecked:
        return p.review;
      case CheckVerdict.notApplicable:
        return p.mutedDeep;
    }
  }

  // The type comes from the theme's own body style, not from a TextStyle built
  // here, and that is a rendering requirement rather than a taste one: a style
  // constructed from scratch with `fontFamily: 'Manrope'` plus the Arabic
  // fallback paints every Arabic glyph twice, a sub-pixel apart, so a
  // paragraph reads as two paragraphs on top of each other. The same family
  // list carried by the theme's style draws it once. Measured side by side in
  // `test/zz` experiments on 26 Dec: the theme style is clean, the hand-built
  // one is doubled at every size, weight and device pixel ratio.
  TextStyle _type(
    BuildContext context, {
    double size = 10.5,
    double height = 1.4,
    FontWeight weight = FontWeight.w400,
    double spacing = 0,
    Color? colour,
  }) {
    final base = Theme.of(context).textTheme.bodyMedium ?? const TextStyle();
    return base.copyWith(
      fontSize: size,
      height: height,
      fontWeight: weight,
      letterSpacing: spacing,
      color: colour ?? context.palette.ink,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          tr('VERIFICATION'),
          trailing: tr('WHAT THE ENGINE CHECKED'),
        ),
        const SizedBox(height: 6),
        _evidenceLegend(context),
        const SizedBox(height: 8),
        if (sheet.checks.isEmpty)
          _plain(
            context,
            pickText(
              'مفيش فحص واحد على العنصر ده — المحرك لسه مابيحسبش حاجة عليه.',
              'Nothing on this element is checked yet: its engine computes no check to show.',
            ),
          )
        else ...[
          _tableHead(context, actualAgainstBound: sheet.checks.first.atMost),
          for (var i = 0; i < sheet.checks.length; i++) ...[
            if (i > 0 && sheet.checks[i].atMost != sheet.checks[i - 1].atMost)
              _tableHead(context, actualAgainstBound: sheet.checks[i].atMost),
            _checkRow(context, sheet.checks[i]),
          ],
          if (sheet.checksNote().isNotEmpty)
            _plain(context, sheet.checksNote()),
        ],
        const SizedBox(height: 20),
        GestureDetector(
          onTap: onToggleSiteTests,
          behavior: HitTestBehavior.opaque,
          child: SectionLabel(
            tr('SITE TESTS'),
            trailing: onToggleSiteTests == null
                ? tr('WHAT THE CODE REQUIRES')
                : (siteTestsOpen
                      ? tr('OPEN, TAP TO CLOSE')
                      : trf('{0} TESTS, TAP TO OPEN', [
                          '${sheet.siteTests.length}',
                        ])),
          ),
        ),
        if (!siteTestsOpen) const SizedBox(height: 8),
        if (siteTestsOpen && sheet.siteTests.isEmpty)
          _plain(
            context,
            sheet.siteTestsNote().isEmpty
                ? pickText(
                    'بنود اختبارات الموقع للعنصر ده لسه ما اتقريتش، فمفيش صف هنا. مش معناها إن مفيش اختبار مطلوب.',
                    'The site-test clauses for this element have not been read yet, so no row is shown. That is not the same as no test being required.',
                  )
                : sheet.siteTestsNote(),
          )
        else if (siteTestsOpen) ...[
          ..._siteRows(context),
          if (sheet.siteTestsNote().isNotEmpty)
            _plain(context, sheet.siteTestsNote()),
        ],
        if (sheet.pendingClauses.isNotEmpty) ...[
          const SizedBox(height: 14),
          SectionLabel(
            tr('NOT READ YET'),
            trailing: tr('NAMED, WITH ITS PAGE'),
          ),
          const SizedBox(height: 6),
          for (final c in sheet.pendingClauses) _pendingRow(context, c),
          _plain(context, kChapter8PendingNote()),
        ],
      ],
    );
  }

  /// The three ways a number can be verified, said once at the top of the tab.
  /// He has asked for this difference since the first day: a check the app made
  /// by arithmetic, a check held to a clause of the print, and a number that
  /// comes back from a cube are three different claims and read as one.
  Widget _evidenceLegend(BuildContext context) {
    final p = context.palette;
    return Text(
      pickText(
        'الحساب ≠ الكود ≠ المعمل: الفحص اللي جنبه «حساب» اتحقق منه حسابياً ومفيش بند '
            'وراه، واللي جنبه «كود» متحقق من بند مقروء من الطبعة، واللي جنبه «معمل» '
            'جاي من عينة أو قلب أو هبوط — والتلاتة مش حاجة واحدة.',
        'Calculation is not the code and not the laboratory: a row marked '
            'CALCULATION was checked by arithmetic with no clause behind it, a row '
            'marked CODE is held to a clause read off the print, and a row marked '
            'LABORATORY comes back from a cube, a core or a slump. They are three '
            'different claims.',
      ),
      style: _type(context, size: 9.5, height: 1.45, colour: p.mutedDeep),
    );
  }

  /// One clause that applies here and has not been read: its number, its page
  /// and its title, and no verdict - a title is not a reading.
  Widget _pendingRow(BuildContext context, UnreadClause c) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            MNumberUnit.inText(c.title()),
            style: _type(context, size: 10.2, height: 1.35),
          ),
          const SizedBox(height: 2),
          SourceLine(c.source, dense: true),
        ],
      ),
    );
  }

  Widget _plain(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.only(top: 2, bottom: 6),
    child: Text(
      MNumberUnit.inText(text),
      // 1.6, not the 1.4 the rows use: this is a paragraph, and Arabic at 1.4
      // with its descenders and its diacritics sets its lines against each
      // other until the block reads as one smudge. A paragraph nobody can read
      // is the same as a paragraph that is not there.
      style: _type(context, height: 1.6, colour: context.palette.mutedDeep),
    ),
  );

  /// One card: a coloured spine, the words, and the source line under them.
  Widget _card(BuildContext context, Color spine, List<Widget> body) {
    final p = context.palette;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        // No radius: a decoration with a non-uniform border cannot carry one,
        // and the spine is what tells the rows apart at a glance.
        border: Border(left: BorderSide(color: spine, width: 2.5)),
        color: p.fill.withValues(alpha: 0.35),
      ),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: body,
      ),
    );
  }

  /// The first number in a display string, so the bar can be drawn from the
  /// same figures the row prints. Null when the cell holds no number - a
  /// «مش محسوب» row gets no bar, because a bar is a comparison and there was
  /// none.
  static double? _numberIn(String s) {
    final m = RegExp(r'-?\d+(?:\.\d+)?').firstMatch(s);
    return m == null ? null : double.tryParse(m.group(0)!);
  }

  static const double _valueW = 66;
  static const double _limitW = 66;
  static const double _statusW = 64;

  /// The table's head: CHECK | VALUE | LIMIT | STATUS.
  ///
  /// The two middle words are not the same on every row, and a head that names
  /// them once names them wrongly on half the table. A row that compares a
  /// capacity with a demand has «المتاح» over the capacity and «المطلوب» over
  /// the demand; a row that compares what is there with the bound it must stay
  /// inside - a stirrup spacing, an eccentricity against the kern - has the
  /// actual in the first cell and the allowance in the second. The percentage
  /// line under every row already switches its words for the same reason. So
  /// the head is drawn again whenever the shape of the row changes, and each
  /// row is read under the words that belong to it.
  Widget _tableHead(BuildContext context, {required bool actualAgainstBound}) {
    final p = context.palette;
    final style = _type(
      context,
      size: 8.5,
      height: 1.2,
      spacing: 0.7,
      weight: FontWeight.w700,
      colour: p.mutedDeep,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Expanded(child: Text(pickText('الفحص', 'CHECK'), style: style)),
          SizedBox(
            width: _valueW,
            child: Text(
              actualAgainstBound
                  ? pickText('الواقع', 'ACTUAL')
                  : pickText('المتاح', 'PROVIDED'),
              textAlign: TextAlign.right,
              style: style,
            ),
          ),
          SizedBox(
            width: _limitW,
            child: Text(
              actualAgainstBound
                  ? pickText('المسموح', 'ALLOWED')
                  : pickText('المطلوب', 'REQUIRED'),
              textAlign: TextAlign.right,
              style: style,
            ),
          ),
          SizedBox(
            width: _statusW,
            child: Text(
              pickText('الحالة', 'STATUS'),
              textAlign: TextAlign.right,
              style: style,
            ),
          ),
        ],
      ),
    );
  }

  /// The row's own sentence, in words only.
  ///
  /// No digits and no ≥ or ≤ on purpose. Inside an Arabic sentence the two
  /// numbers and the operator form runs that bidi reorders, and a reader then
  /// sees «المتاح 373 ≥ المطلوب 650» on a row that passes - the numbers were
  /// right and the sentence lied about them. The figures are in the cells
  /// above; this line says only which way the comparison went.
  String? _comparison(VerificationCheck c) {
    final agree = c.numbersAgree;
    if (agree == null) return null;
    final passed = c.verdict == CheckVerdict.pass;
    if (c.atMost) {
      return passed
          ? pickText(
              'عدّى: المتاح مش أكتر من السقف المسموح.',
              'Passed: provided is not above the ceiling.',
            )
          : pickText(
              'فشل: المتاح أكتر من السقف المسموح.',
              'Failed: provided is above the ceiling.',
            );
    }
    return passed
        ? pickText(
            'عدّى: المتاح يساوي المطلوب أو أكتر منه.',
            'Passed: provided is at or above the requirement.',
          )
        : pickText(
            'فشل: المتاح أقل من المطلوب.',
            'Failed: provided is below the requirement.',
          );
  }

  /// A table cell. A number and its unit are set left to right whatever the
  /// page's direction is, so the unit cannot be laid out in front of its
  /// digits; the words that stand in for a missing number stay in the page's
  /// direction, because they are Arabic words and not a figure.
  Widget _cell(BuildContext context, String text, {required bool numeric}) {
    final style = _type(context, size: 10, height: 1.25);
    final parts = numeric ? MNumberUnit.split(text) : null;
    if (parts == null) {
      return Text(text, textAlign: TextAlign.right, style: style);
    }
    return MNumberUnit(
      parts.$1,
      unit: parts.$2,
      textAlign: TextAlign.right,
      style: style,
    );
  }

  Widget _checkRow(BuildContext context, VerificationCheck c) {
    final p = context.palette;
    final colour = _verdictColour(context, c.verdict);
    final value = _numberIn(c.value);
    final limit = _numberIn(c.limit);
    // The bar measures how close the row stands to the bound it must not
    // cross: it fills as the value approaches that bound, reads 100 % at it,
    // and passes 100 % only when the row fails. One instrument for every row.
    //
    // Which way round the division goes is not a table of cases: every row
    // already declares it with [VerificationCheck.atMost]. A floor row - steel,
    // cover, anchorage, a capacity against its demand - fills as the
    // requirement approaches what is provided, so the bar is required over
    // provided. A ceiling row - a stirrup spacing, an unbraced length, an
    // eccentricity against the kern - fills as the value approaches the limit,
    // so it is provided over limit.
    //
    // The other way round, provided over required on every row, made a passing
    // floor row print 174 % and a failing ceiling row print 267 %: two rows,
    // one green and one red, both above a hundred, and no way to tell from the
    // number which was which.
    final double? ratio = c.atMost
        ? (value != null && limit != null && limit > 0 ? value / limit : null)
        : (value != null && limit != null && value > 0 ? limit / value : null);
    final sentenceOnly = c.value.isEmpty && c.limit.isEmpty;
    // At the bound the badge says so. A row at exactly its limit is a pass, and
    // it is also the one row where a reader wants to know he is AT the limit
    // and not inside it - a full bar and a green word do not say which.
    final atBound =
        ratio != null &&
        c.verdict == CheckVerdict.pass &&
        (ratio - 1.0).abs() <= 0.005;
    final verdictWord = atBound
        ? pickText('عند الحد', 'at the limit')
        : c.verdict.label();
    return _card(context, colour, [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              MNumberUnit.inText(c.name()),
              style: _type(
                context,
                size: 11,
                height: 1.3,
                weight: FontWeight.w600,
              ),
            ),
          ),
          // A check the engine states as a sentence has no two numbers to put
          // under VALUE and LIMIT. It gets no empty cells: the sentence is the
          // finding and it is printed in full below, so the row never reads as
          // a number that is missing.
          if (!sentenceOnly) ...[
            SizedBox(
              width: _valueW,
              child: _cell(
                context,
                c.value.isEmpty
                    ? pickText('مش محسوب', 'NOT COMPUTED')
                    : c.value,
                numeric: c.value.isNotEmpty,
              ),
            ),
            SizedBox(
              width: _limitW,
              child: _cell(
                context,
                c.limit.isEmpty ? pickText('مفيش حد', 'NO LIMIT') : c.limit,
                numeric: c.limit.isNotEmpty,
              ),
            ),
          ] else
            const Spacer(),
          SizedBox(
            width: _statusW,
            child: Text(
              verdictWord,
              textAlign: TextAlign.right,
              style: _type(
                context,
                size: 9.2,
                height: 1.2,
                spacing: 0.5,
                weight: FontWeight.w700,
                colour: colour,
              ),
            ),
          ),
        ],
      ),
      // The bar and its percentage: the comparison the row made, drawn once.
      if (ratio != null) ...[
        const SizedBox(height: 5),
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: Stack(
                  children: [
                    // The track is NEUTRAL, not the verdict colour at low
                    // alpha. Tinted, the track and the fill were two greens a
                    // shade apart on a dark ground: at phone brightness every
                    // bar read as full, and a row at 11 % looked exactly like a
                    // row at 100 %. The length has to be the message, so the
                    // ground it is measured against carries no colour of its
                    // own.
                    Container(
                      height: 5,
                      color: p.muted.withValues(alpha: 0.28),
                    ),
                    FractionallySizedBox(
                      widthFactor: ratio.clamp(0.0, 1.0),
                      child: Container(height: 5, color: colour),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),
            // The words around the figure, because the figure alone is read
            // backwards. A bare 60 % over a floor row is read as "I provided
            // 60 % of what is needed" - a fail, on a row badged OK - and it is
            // the other way round: the requirement is 60 % of what is there.
            //
            //   floor    «المطلوب ٦٠٪ من المتاح»   required, as a share of what
            //                                      is provided
            //   ceiling  «١٠٠٪ من المسموح»         what is there, as a share of
            //                                      the limit
            //
            // At the bound both read 100 %, which is the one property the bar
            // is for.
            if (!c.atMost) ...[
              Text(
                pickText('المطلوب', 'required'),
                style: _type(
                  context,
                  size: 8.8,
                  height: 1.2,
                  weight: FontWeight.w600,
                  colour: p.mutedDeep,
                ),
              ),
              const SizedBox(width: 3),
            ],
            // The percent sign is the Latin one, in a run of its own set
            // left to right. The Arabic sign (٪) is the correct mark in Arabic
            // prose, but at nine points its two circles and its stroke read as
            // a letter - the tab printed «168Z» on every row - and a percentage a
            // reader can mistake for a letter is a number he will misread. The
            // run is LTR so the sign cannot be moved to the front of the digits
            // by the paragraph's direction.
            Text(
              '${(ratio * 100).toStringAsFixed(0)}%',
              textDirection: TextDirection.ltr,
              // Ten and a half, not nine: at nine points Manrope's percent sign
              // collapses into a shape that reads as a letter, and a reader
              // reported «168Z» on every row. The size is what makes the sign a
              // sign; the Latin mark and the LTR run keep it in its place.
              style: _type(
                context,
                size: 10.5,
                height: 1.2,
                weight: FontWeight.w800,
                colour: colour,
              ),
            ),
            const SizedBox(width: 3),
            Text(
              c.atMost
                  ? pickText('من المسموح', 'of allowed')
                  : pickText('من المتاح', 'of provided'),
              style: _type(
                context,
                size: 8.8,
                height: 1.2,
                weight: FontWeight.w600,
                colour: p.mutedDeep,
              ),
            ),
          ],
        ),
      ],
      // Why the row says what it says, in words, before any colour or bar: a
      // pass with no reason is a word the reader has to take on trust.
      if (_comparison(c) != null) ...[
        const SizedBox(height: 3),
        Text(
          _comparison(c)!,
          style: _type(
            context,
            size: 9.2,
            height: 1.3,
            weight: FontWeight.w600,
            colour: colour,
          ),
        ),
      ],
      if (c.note().isNotEmpty) ...[
        const SizedBox(height: 3),
        _Note(
          MNumberUnit.inText(c.note()),
          style: _type(context, size: 9.4, height: 1.35, colour: p.mutedDeep),
        ),
      ],
      const SizedBox(height: 3),
      Row(
        children: [
          Expanded(child: SourceLine(c.source, dense: true)),
          Text(
            c.evidence.label(),
            style: _type(
              context,
              size: 8.5,
              height: 1.2,
              spacing: 0.6,
              colour: p.mutedDeep,
            ),
          ),
        ],
      ),
    ]);
  }

  /// The site rows, with a heading each time the stage changes: a list that
  /// mixes a cement certificate with a 28-day cube reads as one checklist and
  /// it is not one.
  List<Widget> _siteRows(BuildContext context) {
    final out = <Widget>[];
    var stage = '';
    for (final t in sheet.siteTests) {
      if (t.stage() != stage) {
        stage = t.stage();
        if (stage.isNotEmpty) {
          out.add(
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 4),
              child: Text(
                stage,
                style: _type(
                  context,
                  size: 9.5,
                  spacing: 1.0,
                  weight: FontWeight.w700,
                  colour: context.palette.mutedDeep,
                ),
              ),
            ),
          );
        }
      }
      out.add(_siteTestRow(context, t));
    }
    return out;
  }

  Widget _siteTestRow(BuildContext context, SiteTest t) {
    final p = context.palette;
    return _card(context, p.brand, [
      Text(
        MNumberUnit.inText(t.name()),
        style: _type(
          context,
          size: 11.5,
          height: 1.35,
          weight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 3),
      Text(
        MNumberUnit.inText(t.condition()),
        style: _type(context, size: 10.2, height: 1.45),
      ),
      const SizedBox(height: 3),
      Row(
        children: [
          Text(
            t.evidence.label(),
            style: _type(
              context,
              size: 8.5,
              height: 1.2,
              spacing: 0.6,
              colour: p.mutedDeep,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(child: SourceLine(t.source, dense: true)),
        ],
      ),
    ]);
  }
}

/// A row's reason: the first sentence always, the rest behind a tap.
///
/// A twelve-row tab with a paragraph between every row is three screens of
/// scrolling before a reader has seen his beam. One sentence is enough to say
/// why the word beside it is what it is; the rest is there for the reader who
/// wants the clause's detail, and it is one tap away rather than gone.
class _Note extends StatefulWidget {
  const _Note(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  State<_Note> createState() => _NoteState();
}

class _NoteState extends State<_Note> {
  bool _open = false;

  /// The first sentence, cut at the first full stop that is followed by a
  /// space, so a decimal point is not a sentence end.
  String get _firstSentence {
    final t = widget.text;
    for (var i = 0; i < t.length - 1; i++) {
      if (t[i] == '.' && t[i + 1] == ' ') return t.substring(0, i + 1);
    }
    return t;
  }

  @override
  Widget build(BuildContext context) {
    final short = _firstSentence;
    final hasMore = short.length < widget.text.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(_open ? widget.text : short, style: widget.style),
        if (hasMore)
          GestureDetector(
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                _open ? pickText('أقل', 'less') : pickText('التفصيل', 'more'),
                style: widget.style.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 9,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
