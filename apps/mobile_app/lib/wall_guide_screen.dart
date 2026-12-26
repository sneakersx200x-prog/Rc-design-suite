// Walls screen — the guide is the screen, not a document stapled to it.
//
// The structure is wall_guide.dart, generated from walls-guide.json (the same
// source the phone renders and the text guide come from), so the screen and the
// guide cannot drift apart. Every step names its clause and page, and its status
// says where the number came from: the app, his sheet, or nowhere yet.
//
// A step with no engine behind it renders as «مش محسوب» and never as a number.
// Where the sheet assumes something the code does not say, the step carries
// `assumption: true` and says so in its own note — the number is not changed,
// only made visible.
//
// Material-only on purpose: it compiles on its own and takes the house widgets
// later without touching the data.
import 'package:material_ui/material_ui.dart';

import 'design/eq_view.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'guide_steps.dart';
import 'wall_guide.dart';
import 'walls_engine.dart';

const _statusAr = {
  WallStepStatus.missing: 'مفيش خانة',
  WallStepStatus.sheetOnly: 'في الشيت بس',
  WallStepStatus.partial: 'جزئي',
  WallStepStatus.inApp: 'منفذ',
};

const _basisAr = {
  StepBasis.code: 'من الكود',
  StepBasis.assumption: 'افتراض الشيت',
  StepBasis.arithmetic: 'حساب من قيم الكود',
};

/// The guide's colours, read from the sheet's own palette.
///
/// The page used to be a cream one with its own ink, and the step's status and
/// basis had their own greens, ambers and purples - a second palette inside the
/// app, on the one screen a reader opens first. The page, the cards and the ink
/// now follow the sheet in both themes. What does not change is the *meaning* of
/// the families: a step the app does is green, one that is missing is red, one
/// that waits is amber, and the three bases stay green / violet / blue. Those
/// come from the palette where it has the colour (pass, fail, review) and are
/// carried as a brightness-aware pair where it does not - inventing a token for
/// violet would say the sheet has a colour it does not.
class _GuideInk {
  const _GuideInk(this.p, this.dark);

  final SheetPalette p;
  final bool dark;

  Color get page => p.ground;
  Color get card => p.card;
  Color get line => p.hairline;
  Color get ink => p.ink;
  Color get muted => p.muted;
  Color get faint => p.mutedDeep;

  /// The wash behind a chip, in the family's own colour: opaque enough to read
  /// as a chip on the dark page, light enough to leave the text on top crisp.
  Color tint(Color fg) => fg.withValues(alpha: dark ? 0.20 : 0.12);

  Color statusFg(WallStepStatus s) => switch (s) {
    WallStepStatus.missing => p.fail,
    WallStepStatus.sheetOnly => p.review,
    WallStepStatus.partial => p.review,
    WallStepStatus.inApp => p.pass,
    WallStepStatus.assumption => violet,
    WallStepStatus.notRead => faint,
  };

  Color basisFg(StepBasis b) => switch (b) {
    StepBasis.code => p.pass,
    StepBasis.assumption => violet,
    StepBasis.arithmetic => blue,
  };

  Color get violet => dark ? const Color(0xFFB79BD8) : const Color(0xFF5B3F7A);
  Color get blue => dark ? const Color(0xFF8FB3E8) : const Color(0xFF33507A);
}

class WallGuideScreen extends StatelessWidget {
  const WallGuideScreen({super.key, required this.input});

  /// The wall the engineer is designing. The engine runs on it here, so the
  /// numbers on this screen and the guide text come from one place.
  final WallInput input;

  @override
  Widget build(BuildContext context) {
    final steps = wallGuideSteps;
    final results = {for (final r in WallsEngine.run(input)) r.key: r};
    final computed = results.values.where((r) => r.computed).length;
    final missingSteps = steps
        .where((s) => s.status == WallStepStatus.missing)
        .toList();
    final sheetSteps = steps
        .where((s) => s.status == WallStepStatus.sheetOnly)
        .toList();
    final missingComputed = missingSteps
        .where((s) => results[s.key]?.computed ?? false)
        .length;
    // The groups every step falls in exactly one of. The sentence at the foot
    // adds up to the step count by construction; a test fails if they ever stop
    // covering the list.
    //
    // "Not implemented" and "done on an engineering assumption" are kept apart
    // on purpose: he asks what is really working, and one number that adds the
    // two answers him with a figure that is true of neither.
    final inAppSteps = steps
        .where((s) => s.status == WallStepStatus.inApp)
        .toList();
    final partialSteps = steps
        .where((s) => s.status == WallStepStatus.partial)
        .toList();
    final assumptionSteps = steps
        .where((s) => s.status == WallStepStatus.assumption)
        .toList();

    // The guide is Arabic by nature: the code's clauses are Arabic and the
    // engineer reads them in Arabic, so the direction is the screen's own and
    // not the app's.
    final g = _GuideInk(
      context.palette,
      Theme.of(context).brightness == Brightness.dark,
    );
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SheetScaffold(
        title: 'الحوائط',
        subtitle: 'الحوائط / دليل التصميم من الكود',
        // A guide counts steps; it computes no verdict to put a word on.
        tabs: const [],
        tabIndex: 0,
        onTab: (_) {},
        actions: [
          Center(
            child: Text(
              '${ar('${steps.length}')} خطوة',
              style: TextStyle(fontSize: 12, color: g.muted),
            ),
          ),
        ],
        children: [
          Text(
            'دليل التصميم من الكود — كل خطوة: الخانة، البند، الصفحة، والفحص',
            style: TextStyle(fontSize: 12.5, color: g.muted, height: 1.5),
          ),
          const SizedBox(height: 12),
          for (final s in steps) _stepCard(g, s, results[s.key]),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 13),
            decoration: BoxDecoration(
              color: g.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: g.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  // Two counts, one line each: a separator between them sat
                  // against the digit and read as a twenty.
                  '${ar('$computed')} بتحسب\n${ar('${steps.length - computed}')} لسه',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: g.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'من الـ${ar('${steps.length}')}: '
                  '${ar('${inAppSteps.length}')} منفّذة · '
                  '${ar('${partialSteps.length}')} جزئية · '
                  '${ar('${missingSteps.length + sheetSteps.length}')} مش منفّذة '
                  '(منهم ${ar('$missingComputed')} بقوا بيحسبوا) · '
                  '${ar('${assumptionSteps.length}')} على افتراض هندسي',
                  style: TextStyle(fontSize: 12, color: g.muted, height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _note(
            'افتراضات الشيت — مش من الكود: صيغة العزم الثاني (٨)، اختيار k من خانة واحدة (٤)، '
            'الغطاء ٢٥ مم الثابت (١٣)، ودخول الطريقة المبسطة بلا تحقق (٥).',
            g.tint(g.violet),
            g.violet,
            g.violet,
          ),
        ],
      ),
    );
  }

  Widget _stepCard(_GuideInk g, WallGuideStep s, StepValue? r) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 10),
      decoration: BoxDecoration(
        color: g.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: g.line),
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
                  color: g.ink,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  s.n,
                  style: TextStyle(
                    color: g.page,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.title,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: g.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          if (s.cell != null) _row(g, 'الخانة', s.cell!),
          for (final c in s.clauses)
            _row(g, 'الكود', '${c.ref} — ص. ${c.page}'),
          _row(g, 'الفحص', isolateRuns(s.check)),
          if (s.eq != null)
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 2),
              child: EqCard(
                s.eq!,
                size: 13,
                color: g.ink,
                background: g.page,
                border: g.line,
                cite: s.eq!.ref.isEmpty && s.eq!.page.isEmpty
                    ? null
                    : '${s.eq!.ref} — p. ${s.eq!.page}',
              ),
            ),
          if (r != null && r.computed) ...[
            _row(g, 'النتيجة', r.value),
            _row(g, 'المصدر', null, basis: r.basis),
          ] else
            _row(g, 'النتيجة', r?.reason ?? 'مش محسوب'),
          // A step the engine computes is carried out, whatever the sheet had:
          // the sheet-only label answers "does his tab have this?", the status
          // answers "does the app do it?".
          _row(
            g,
            'الحالة',
            null,
            chip: (r != null && r.computed) ? WallStepStatus.inApp : s.status,
          ),
          if (s.note != null)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: _note(
                isolateRuns(s.note!),
                g.tint(s.assumption ? g.violet : g.p.review),
                s.assumption ? g.violet : g.p.review,
                s.assumption ? g.violet : g.p.review,
              ),
            ),
        ],
      ),
    );
  }

  Widget _row(
    _GuideInk g,
    String label,
    String? value, {
    WallStepStatus? chip,
    StepBasis? basis,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 1.5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 46,
          child: Text(label, style: TextStyle(fontSize: 11.5, color: g.faint)),
        ),
        Expanded(
          child: chip == null && basis == null
              ? Text(
                  value ?? '',
                  style: TextStyle(
                    fontSize: 12.8,
                    height: lineHeight(1.55),
                    color: g.ink,
                  ),
                )
              : Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: g.tint(
                        basis != null
                            ? g.basisFg(basis)
                            : g.statusFg(chip ?? WallStepStatus.notRead),
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      basis != null
                          ? (_basisAr[basis] ?? '')
                          : (_statusAr[chip] ?? ''),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: basis != null
                            ? g.basisFg(basis)
                            : g.statusFg(chip ?? WallStepStatus.notRead),
                      ),
                    ),
                  ),
                ),
        ),
      ],
    ),
  );

  Widget _note(String text, Color bg, Color bar, Color fg) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(9, 7, 9, 7),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(8),
      border: Border(right: BorderSide(color: bar, width: 3)),
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: 12.3, height: lineHeight(1.5), color: fg),
    ),
  );
}
