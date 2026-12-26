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
import '../l10n.dart';
import '../source_ref.dart';
import 'site_tests.dart';
import 'verification_check.dart';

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

  TextStyle _type(
    BuildContext context, {
    double size = 10.5,
    double height = 1.4,
    FontWeight weight = FontWeight.w400,
    double spacing = 0,
    Color? colour,
  }) => TextStyle(
    fontFamily: 'Manrope',
    fontFamilyFallback: const ['NotoSansArabic'],
    fontSize: size,
    height: height,
    fontWeight: weight,
    letterSpacing: spacing,
    color: colour ?? context.palette.ink,
  );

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
          for (final c in sheet.checks) _checkRow(context, c),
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
          Text(c.title(), style: _type(context, size: 10.2, height: 1.35)),
          const SizedBox(height: 2),
          SourceLine(c.source, dense: true),
        ],
      ),
    );
  }

  Widget _plain(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.only(top: 2, bottom: 6),
    child: Text(text, style: _type(context, colour: context.palette.mutedDeep)),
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

  Widget _checkRow(BuildContext context, VerificationCheck c) {
    final p = context.palette;
    final colour = _verdictColour(context, c.verdict);
    final facts = <String>[
      if (c.value.isNotEmpty) '${tr('VALUE')} ${c.value}',
      if (c.limit.isNotEmpty) '${tr('LIMIT')} ${c.limit}',
    ];
    return _card(context, colour, [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              c.name(),
              style: _type(
                context,
                size: 11.5,
                height: 1.35,
                weight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                c.verdict.label(),
                style: _type(
                  context,
                  size: 9.5,
                  height: 1.2,
                  spacing: 0.8,
                  weight: FontWeight.w700,
                  colour: colour,
                ),
              ),
              const SizedBox(height: 2),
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
        ],
      ),
      if (facts.isNotEmpty) ...[
        const SizedBox(height: 3),
        Text(facts.join('  ·  '), style: _type(context)),
      ],
      if (c.note().isNotEmpty) ...[
        const SizedBox(height: 3),
        Text(c.note(), style: _type(context, size: 9.8, colour: p.mutedDeep)),
      ],
      const SizedBox(height: 3),
      SourceLine(c.source, dense: true),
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
        t.name(),
        style: _type(
          context,
          size: 11.5,
          height: 1.35,
          weight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 3),
      Text(t.condition(), style: _type(context, size: 10.2, height: 1.45)),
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
