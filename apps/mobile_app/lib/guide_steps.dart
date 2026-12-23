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
import 'column_guide.dart';
import 'footing_guide.dart';
import 'design/sheet_scaffold.dart';
import 'design/system/tokens.dart';
import 'design/tokens.dart';
import 'l10n.dart';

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
  });

  final String n, title, check;
  final String? cell, note;

  /// Each clause as 'reference · page'.
  final List<String> clauses;
  final GuideStatus status;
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
      clauses: [for (final c in s.clauses) '${c.ref} · p ${c.page}'],
      status: _beamStatus(s.status),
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
      clauses: [for (final c in s.clauses) '${c.ref} · p ${c.page}'],
      status: _columnStatus(s.status),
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
      clauses: [for (final c in s.clauses) '${c.ref} · p ${c.page}'],
      status: _footingStatus(s.status),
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
      clauses: [for (final c in s.clauses) '${c.ref} · p ${c.page}'],
      status: _footingStatus(s.status),
    ),
];

/// The steps, as cards. Same card for every element.
class GuideStepsScreen extends StatelessWidget {
  const GuideStepsScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.steps,
  });

  final String title, subtitle;
  final List<GuideStepData> steps;

  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      title: title,
      subtitle: subtitle,
      stateWord: trf('{0} STEPS', ['${steps.length}']),
      stateColor: MColors.blue500,
      tabs: const [],
      tabIndex: 0,
      onTab: (_) {},
      children: [
        for (final s in steps) ...[
          GuideStepCard(step: s),
          const SizedBox(height: Space.sm),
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
                child: Text(
                  tr(step.title),
                  style: TextStyle(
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
          for (final line in tr(step.check).split('\n'))
            Text(
              line,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: arabic,
                fontSize: 11.5,
                height: 1.45,
                color: p.inkSoft,
              ),
            ),
          if (step.cell != null) ...[
            const SizedBox(height: 5),
            Text(
              step.cell!,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: arabic,
                fontSize: 10.5,
                color: p.muted,
              ),
            ),
          ],
          if (step.note != null) ...[
            const SizedBox(height: 5),
            Text(
              tr(step.note!),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: manrope.isEmpty ? null : arabic,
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
                    child: Text(
                      c,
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
          ],
        ],
      ),
    );
  }
}
