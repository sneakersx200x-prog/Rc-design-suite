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
import 'guide_steps.dart';
import 'wall_guide.dart';
import 'walls_engine.dart';

const _statusAr = {
  WallStepStatus.missing: 'مفيش خانة',
  WallStepStatus.sheetOnly: 'في الشيت بس',
  WallStepStatus.partial: 'جزئي',
  WallStepStatus.inApp: 'منفّذ',
};

const _statusColor = {
  WallStepStatus.missing: Color(0xFF9B3B2E),
  WallStepStatus.sheetOnly: Color(0xFF8A6412),
  WallStepStatus.partial: Color(0xFF7A5A16),
  WallStepStatus.inApp: Color(0xFF2F6B3C),
};

const _basisAr = {
  StepBasis.code: 'من الكود',
  StepBasis.assumption: 'افتراض الشيت',
  StepBasis.arithmetic: 'حساب من قيم الكود',
};

const _basisTint = {
  StepBasis.code: Color(0xFFDFEBDD),
  StepBasis.assumption: Color(0xFFF3EDF8),
  StepBasis.arithmetic: Color(0xFFE4E9F2),
};

const _basisFg = {
  StepBasis.code: Color(0xFF2F6B3C),
  StepBasis.assumption: Color(0xFF5B3F7A),
  StepBasis.arithmetic: Color(0xFF33507A),
};

const _statusTint = {
  WallStepStatus.missing: Color(0xFFF0E2E0),
  WallStepStatus.sheetOnly: Color(0xFFF5EBD4),
  WallStepStatus.inApp: Color(0xFFDFEBDD),
};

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

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F1EC),
        appBar: AppBar(
          backgroundColor: const Color(0xFFF4F1EC),
          foregroundColor: const Color(0xFF1D1B19),
          elevation: 0,
          title: const Text(
            'الحوائط',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 22),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(left: 14),
              child: Center(
                child: Text(
                  '${ar('${steps.length}')} خطوة',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B655D),
                  ),
                ),
              ),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(14, 2, 14, 20),
          children: [
            const Text(
              'دليل التصميم من الكود — كل خطوة: الخانة، البند، الصفحة، والفحص',
              style: TextStyle(
                fontSize: 12.5,
                color: Color(0xFF6B655D),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            for (final s in steps) _stepCard(s, results[s.key]),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 13),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2DCD2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    // Two counts, one line each: a separator between them sat
                    // against the digit and read as a twenty.
                    '${ar('$computed')} بتحسب\n${ar('${steps.length - computed}')} لسه',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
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
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF6B655D),
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _note(
              'افتراضات الشيت — مش من الكود: صيغة العزم الثاني (٨)، اختيار k من خانة واحدة (٤)، '
              'الغطاء ٢٥ مم الثابت (١٣)، ودخول الطريقة المبسطة بلا تحقق (٥).',
              const Color(0xFFF3EDF8),
              const Color(0xFF8E6BB0),
              const Color(0xFF4A3560),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepCard(WallGuideStep s, StepValue? r) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2DCD2)),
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
                  color: const Color(0xFF1D1B19),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  s.n,
                  style: const TextStyle(
                    color: Color(0xFFF4F1EC),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.title,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          if (s.cell != null) _row('الخانة', s.cell!),
          for (final c in s.clauses) _row('الكود', '${c.ref} — ص. ${c.page}'),
          _row('الفحص', isolateRuns(s.check)),
          if (s.eq != null)
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 2),
              child: EqCard(
                s.eq!,
                size: 13,
                color: const Color(0xFF1D1B19),
                background: const Color(0xFFF7F5F1),
                border: const Color(0xFFE2DCD2),
                cite: s.eq!.ref.isEmpty && s.eq!.page.isEmpty
                    ? null
                    : '${s.eq!.ref} — ص. ${s.eq!.page}',
              ),
            ),
          if (r != null && r.computed) ...[
            _row('النتيجة', r.value),
            _row('المصدر', null, basis: r.basis),
          ] else
            _row('النتيجة', r?.reason ?? 'مش محسوب'),
          // A step the engine computes is carried out, whatever the sheet had:
          // the sheet-only label answers "does his tab have this?", the status
          // answers "does the app do it?".
          _row(
            'الحالة',
            null,
            chip: (r != null && r.computed) ? WallStepStatus.inApp : s.status,
          ),
          if (s.note != null)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: _note(
                isolateRuns(s.note!),
                s.assumption
                    ? const Color(0xFFF3EDF8)
                    : const Color(0xFFFBEFD9),
                s.assumption
                    ? const Color(0xFF8E6BB0)
                    : const Color(0xFFD9A441),
                s.assumption
                    ? const Color(0xFF4A3560)
                    : const Color(0xFF5C4A22),
              ),
            ),
        ],
      ),
    );
  }

  Widget _row(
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
          child: Text(
            label,
            style: const TextStyle(fontSize: 11.5, color: Color(0xFF8A8377)),
          ),
        ),
        Expanded(
          child: chip == null && basis == null
              ? Text(
                  value ?? '',
                  style: const TextStyle(fontSize: 12.8, height: 1.55),
                )
              : Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: basis != null
                          ? _basisTint[basis]
                          : _statusTint[chip],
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
                            ? _basisFg[basis]
                            : _statusColor[chip],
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
    child: Text(text, style: TextStyle(fontSize: 12.3, height: 1.5, color: fg)),
  );
}
