// Punching shear on screen: the block his sheet carries at Inputs 270 to 295,
// with the inputs he asks for at the top so the verdict can be seen moving.
//
// The screen says the same three things the sheet says. The exact method only
// lights up for an interior column. A blank moment is a REVIEW and never a
// pass. And the note under the block is printed in his own words, because the
// quirk it describes (term 1 built as printed) is in the numbers, not in a
// comment somewhere else.

import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'family_verdict.dart';
import 'design/element_status.dart';
import 'l10n.dart';
import 'verification/element_checks.dart';
import 'verification/verification_tab.dart';
import 'load_chain.dart';
import 'punching_engine.dart';
import 'number_input.dart';

/// The project's punching case, read from its own store: punching/case, one
/// object with the sheet's own keys. Null when the project holds no case, so a
/// page is printed only when there is a case to print.
PunchDesign? projectPunching() {
  final raw = AppState.instance.text('punching', 'case', '');
  if (raw.trim().isEmpty) return null;
  try {
    final m = jsonDecode(raw);
    if (m is! Map) return null;
    final a = (m['a'] as num?)?.toDouble();
    final b = (m['b'] as num?)?.toDouble();
    final d = (m['d'] as num?)?.toDouble();
    final qup = (m['Qup'] as num?)?.toDouble();
    if (a == null || b == null || d == null || qup == null) return null;
    return PunchInput(
      columnType: (m['type'] as num?)?.toInt() ?? 1,
      aMm: a,
      bMm: b,
      dMm: d,
      qupKn: qup,
      qKn: (m['Q'] as num?)?.toDouble(),
      momentKnm: (m['M'] as num?)?.toDouble(),
      // The project's grade, or no design: this used to design on the app's
      // 30 MPa wherever the set was printed.
    ).design(PunchConfig(fcu: materialsFromAppState().fcu));
  } catch (_) {
    return null;
  }
}

class PunchingScreen extends StatefulWidget {
  const PunchingScreen({super.key});

  @override
  State<PunchingScreen> createState() => _PunchingScreenState();
}

class _PunchingScreenState extends State<PunchingScreen> {
  // His own sheet's inputs, so the screen opens on the state his workbook is
  // in: an edge column, M blank, and the interior-only sentence.
  int _type = 2;
  final _a = TextEditingController(text: '300');
  final _b = TextEditingController(text: '500');
  final _d = TextEditingController(text: '200');
  final _qup = TextEditingController(text: '400');
  final _q = TextEditingController(text: '300');
  final _m = TextEditingController(text: '');
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    // A project that already holds a case opens on it, not on the demo one.
    final held = projectPunching();
    if (held != null) {
      _type = held.input.columnType;
      _a.text = _txt(held.input.aMm);
      _b.text = _txt(held.input.bMm);
      _d.text = _txt(held.input.dMm);
      _qup.text = _txt(held.input.qupKn);
      _q.text = held.input.qKn == null ? '' : _txt(held.input.qKn!);
      _m.text = held.input.momentKnm == null ? '' : _txt(held.input.momentKnm!);
    }
  }

  static String _txt(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

  /// The case the screen is showing, written back to the project so the sheet
  /// in the set prints what the screen shows and not a second case.
  void _persist() {
    final d = _design;
    if (d == null) return;
    final i = d.input;
    AppState.instance.touch(
      'punching',
      'case',
      jsonEncode({
        'type': i.columnType,
        'a': i.aMm,
        'b': i.bMm,
        'd': i.dMm,
        'Qup': i.qupKn,
        'Q': i.qKn,
        'M': i.momentKnm,
      }),
    );
  }

  @override
  void dispose() {
    for (final c in [_a, _b, _d, _qup, _q, _m]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _num(TextEditingController c) {
    final t = c.text.trim();
    if (t.isEmpty) return null;
    return parseNumber(t);
  }

  /// The building's own punching force: the largest load any column puts into
  /// the slab a floor, from the load chain.
  ///
  /// Qup was a number typed here and nothing else, so the check could pass on a
  /// 400 kN the building does not carry, or fail on one it carries more than.
  /// The chain has the number: the column's reaction a floor, the beams' own
  /// weight included, and the governing column is the one punching is checked
  /// for. The typed field stays his, and the screen prints the chain's beside
  /// it.
  ({String code, double kn})? get _chainQup {
    final model = AppState.instance.model;
    if (model.columns.isEmpty) return null;
    final chain = LoadChain.build(model);
    String? code;
    var best = 0.0;
    for (final c in model.columns) {
      final total = chain.arrivingAt(c.id).fold(0.0, (a, l) => a + l.loadKN);
      if (total <= 0) continue;
      if (total > best) {
        best = total;
        code = c.id;
      }
    }
    if (code == null) return null;
    // What the links arriving at one column carry IS one floor's load: the beam
    // ends hand the column a storey's share, and arrivingAt returns those links,
    // not a running total down the building. Dividing by the storey count here
    // would check a fifth of the force the slab actually puts in.
    return (code: code, kn: best);
  }

  /// The constants the block divides by, with the project's grade on them.
  ///
  /// f_cu was the app's own 30 here, and the capacity goes with sqrt(fcu): a
  /// C40 column was checked against a C30 capacity, 13 % low, and the screen
  /// said nothing about which concrete it had used. The betas stay the code's.
  PunchConfig get _config => PunchConfig(fcu: materialsFromAppState().fcu);

  /// True when the grade is the thing that is missing, rather than one of the
  /// four dimensions.
  bool get _noGrade => _config.fcu == null;

  /// Null until the four dimensions and the punching force are held: a design
  /// from half an input is not a design.
  PunchDesign? get _design {
    final a = _num(_a), b = _num(_b), d = _num(_d);
    // His number when he typed one, the building's when he did not.
    final qup = _num(_qup) ?? _chainQup?.kn;
    if (a == null || b == null || d == null || qup == null) return null;
    if (a <= 0 || b <= 0 || d <= 0) return null;
    return PunchInput(
      columnType: _type,
      aMm: a,
      bMm: b,
      dMm: d,
      qupKn: qup,
      qKn: _num(_q),
      momentKnm: _num(_m),
    ).design(_config);
  }

  Color _tone(PunchState s) => switch (s) {
    PunchState.fail => context.palette.fail,
    PunchState.pass => context.palette.pass,
    PunchState.review || PunchState.notComputed => context.palette.review,
  };

  @override
  Widget build(BuildContext context) {
    final d = _design;
    // Null has two reasons and they are different sentences: a dimension the
    // sheet has not been given, or the grade the capacity is computed in. The
    // second one used to be invisible, because the block designed on 30 MPa and
    // printed a capacity for a concrete nobody had entered.
    final verdict = d?.verdict ?? (_noGrade ? punchNoFcu : punchMNotHeld);
    // A row that clears q is OPEN, not CLEAN: it passed the check it ran, and
    // the model behind it still disclaims itself (C_CD is defined in neither
    // print, and the Eq 6-25 pairing is a REVIEW on his own page).
    final state =
        d?.state ?? (_noGrade ? PunchState.fail : PunchState.notComputed);
    final family = state == PunchState.fail
        ? const FamilyVerdict(fail: 1, review: 0, open: 0, clean: 0, empty: 0)
        : (state == PunchState.pass
              ? const FamilyVerdict(
                  fail: 0,
                  review: 0,
                  open: 1,
                  clean: 0,
                  empty: 0,
                )
              : const FamilyVerdict(
                  fail: 0,
                  review: 1,
                  open: 0,
                  clean: 0,
                  empty: 0,
                ));
    return SheetScaffold(
      title: tr('Punching'),
      subtitle: 'PUNCHING / ECP 203-2025',
      // A value the project does not hold is INVALID INPUT, not REVIEW: the
      // sheet cannot answer, which is a different statement from an answer
      // that needs reading.
      unsetInputs: [if (_noGrade) 'f_cu'],
      stateWord: ElementStatus.fromFamily(family).label(),
      stateColor: ElementStatus.fromFamily(family).colour(context),
      tabs: [tr('SHEAR'), tr('EXACT'), tr('CHECKS AND TESTS')],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      children: _tab == 0
          ? _shear(d)
          : (_tab == 1
                ? _exact(d)
                : [VerificationTab(sheet: punchingVerification(d))]),
    );
  }

  Widget _verdictBox(String verdict, {PunchState? state, String? sub}) {
    final tone = _tone(state ?? PunchState.review);
    final line = state == null ? verdict : '${punchStateWord(state)}: $verdict';
    return Container(
      margin: const EdgeInsets.only(top: 10, bottom: 8),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: tone.withValues(alpha: 0.10),
        border: Border.all(color: tone.withValues(alpha: 0.38)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            line,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
              fontSize: 10.5,
              height: lineHeight(1.35),
              fontWeight: FontWeight.w700,
              color: tone,
            ),
          ),
          if (sub != null)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                sub,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const [
                    'IBMPlexSansArabic',
                    'NotoSansMath',
                    'NotoSansArabic',
                  ],
                  fontSize: 9,
                  height: lineHeight(1.35),
                  color: context.palette.muted,
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _shear(PunchDesign? d) {
    return [
      if (_noGrade) ...[
        _verdictBox(
          punchNoFcu,
          state: PunchState.fail,
          sub:
              'The capacity is q_cup ~ sqrt(fcu / gamma_c), so it is a '
              'property of the concrete as much as of the column. Enter f_cu '
              'on the slab screen, beside f_y, and the block is computed; '
              'nothing here is a capacity until then.',
        ),
        const SizedBox(height: 8),
      ],
      SectionLabel(tr('INPUTS'), trailing: tr('his sheet, C270 to C274')),
      const SizedBox(height: 8),
      Row(
        children: [
          for (final t in [1, 2, 3])
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: GestureDetector(
                onTap: () => setState(() {
                  _type = t;
                  _persist();
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: _type == t
                        ? MColors.blue500.withValues(alpha: 0.16)
                        : context.palette.fill.withValues(alpha: 0.04),
                    border: Border.all(
                      color: _type == t
                          ? MColors.blue500.withValues(alpha: 0.6)
                          : context.palette.fill.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Text(
                    tr(t == 1 ? 'interior' : (t == 2 ? 'edge' : 'corner')),
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const [
                        'IBMPlexSansArabic',
                        'NotoSansMath',
                        'NotoSansArabic',
                      ],
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: _type == t ? MColors.blue500 : context.palette.ink,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 8),
      _field('a', _a, 'mm', 'C271'),
      _field('b', _b, 'mm', 'C272'),
      _field('d', _d, 'mm', 'C273'),
      _field('Qup', _qup, unitOf('kN'), 'C274'),
      if (_chainQup case final c?) ...[
        // The source column is a display parameter and prints as written: it
        // was `C2, a floor` on the Arabic sheet beside two Arabic rows.
        _kv(
          tr('Qup from the chain'),
          _f(c.kn, 1),
          unitOf('kN'),
          trf('{0}, a floor', [c.code]),
        ),
        // The one direction that is unsafe: a number below what the building
        // carries checks a force the slab does not see. Above it is his call.
        if ((_num(_qup) ?? 0) > 0 && _num(_qup)! < c.kn - 0.05)
          _kv(
            tr('Qup is below the chain'),
            _f(_num(_qup)!, 1),
            unitOf('kN'),
            trf('{0} carries {1} a floor', [c.code, _f(c.kn, 1)]),
          ),
      ],
      const SizedBox(height: 10),
      SectionLabel(tr('CRITICAL PERIMETER AND CAPACITY, EQ 4-46')),
      if (d == null)
        _kv('b₀', '—', 'mm', 'C275')
      else ...[
        _kv('b₀', _f(d.boMm, 0), 'mm', 'C275'),
        _kv('α', _f(d.alpha, 0), '', 'C276'),
        _kv('lambda_s', _f(d.lambdaS, 3), '', 'C277'),
        _kv('qcup a', _f(d.qcupA, 3), 'N/mm²', 'C278'),
        _kv('qcup b', _f(d.qcupB, 3), 'N/mm²', 'C279'),
        _kv('qcup c', _f(d.qcupC, 3), 'N/mm²', 'C280'),
        _kv('qcup used', _f(d.qcupUsed, 3), 'N/mm²', 'C281'),
        _kv('qup = Qup/(bo·d)', _f(d.qupConcentric, 3), 'N/mm²', 'C282'),
        _kv('qup/qcup', _f(d.ratioConcentric, 3), '', 'C283'),
        _kv(tr('capacity'), _f(d.capacityKn, 1), unitOf('kN'), 'C284'),
      ],
      const SizedBox(height: 10),
      SectionLabel(tr('MOMENT TRANSFER, SIMPLIFIED, EQ 6-25')),
      _field('Q', _q, unitOf('kN'), 'C287'),
      _field('M', _m, unitOf('kN·m'), 'M287'),
      if (d != null) ...[
        _kv('beta', _f(d.beta, 2), '', 'C290'),
        _kv('q = Q·beta/(bo·d)', _f(d.qSimplified, 3), 'N/mm²', 'C291'),
        _kv('q/qcup', _f(d.ratioSimplified, 3), '', 'C293'),
        _kv('Q max', _f(d.maxQKn, 1), unitOf('kN'), 'C294'),
      ],
      _verdictBox(
        _design?.verdict ?? punchMNotHeld,
        state:
            _design?.state ??
            (_noGrade ? PunchState.fail : PunchState.notComputed),
        sub: tr(
          'The exact method of 6-2-5-6 has its own tab, and it is the one that decides on an interior column.',
        ),
      ),
      const SizedBox(height: 6),
      Text(
        tr(
          'The pairing of Eq 6-25 with the Eq 4-46 capacity is a REVIEW on his own page, not a pass here. Nothing on this screen transfers a moment for an edge or corner column.',
        ),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const [
            'IBMPlexSansArabic',
            'NotoSansMath',
            'NotoSansArabic',
          ],
          fontSize: 9.5,
          height: lineHeight(1.4),
          color: context.palette.muted,
        ),
      ),
    ];
  }

  List<Widget> _exact(PunchDesign? d) {
    return [
      SectionLabel(
        tr('EXACT METHOD, EQS 6-20 TO 6-23'),
        trailing: tr('interior only'),
      ),
      const SizedBox(height: 8),
      if (d == null || !d.exactActive) ...[
        _verdictBox(
          punchInteriorOnly,
          state: PunchState.review,
          sub: tr(
            'The block stays blank on an edge or corner column, which is where his sheet leaves it.',
          ),
        ),
      ] else ...[
        _kv('b1 = c1 + d', _f(d.b1Mm, 0), 'mm', 'M288'),
        _kv('b2 = c2 + d', _f(d.b2Mm, 0), 'mm', 'M289'),
        _kv('gamma_f, Eq 6-20', _f(d.gammaF, 4), '', 'M290'),
        _kv('gamma_v, Eq 6-21', _f(d.gammaV, 4), '', 'M291'),
        _kv('Jcy, Eq 6-23', _f(d.jcyMm4, 0), 'mm⁴', 'M292'),
        _kv('term 1 of Jcy', _f(d.termOneMm4, 0), 'mm⁴', 'M292'),
        _kv('term 1 / Jcy', _f(d.termOneShare, 4), '', ''),
        _kv('q exact, Eq 6-23', _f(d.qExact, 3), 'N/mm²', 'M293'),
        _kv('qcup used', _f(d.qcupUsed, 3), 'N/mm²', 'C281'),
        _verdictBox(
          d.verdict,
          state: d.state,
          sub: d.input.momentKnm == null
              ? tr(
                  'M is blank, so there is nothing to compare: the sheet refuses to pass this row.',
                )
              : null,
        ),
      ],
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: context.palette.review.withValues(alpha: 0.08),
          border: Border.all(
            color: context.palette.review.withValues(alpha: 0.30),
          ),
        ),
        child: Text(
          punchExactNote,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const [
              'IBMPlexSansArabic',
              'NotoSansMath',
              'NotoSansArabic',
            ],
            fontSize: 9,
            height: lineHeight(1.45),
            color: context.palette.review,
          ),
        ),
      ),
    ];
  }

  Widget _field(
    String label,
    TextEditingController c,
    String unit,
    String cell,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Row(
      children: [
        SizedBox(
          width: 34,
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
              fontSize: 10,
              color: context.palette.muted,
            ),
          ),
        ),
        Expanded(
          child: Container(
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              color: context.palette.fill.withValues(alpha: 0.05),
              border: Border.all(
                color: context.palette.fill.withValues(alpha: 0.14),
              ),
            ),
            child: TextField(
              controller: c,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              cursorColor: context.palette.ink,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
                fontSize: 11,
                color: context.palette.ink,
              ),
              // The field paints on the sheet's own ground, not on a white
              // Material surface: a white box on the navy sheet, with white
              // ink in it, is an input nobody can read.
              decoration: const InputDecoration(
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: (_) {
                setState(() {});
                _persist();
              },
            ),
          ),
        ),
        SizedBox(
          width: 40,
          child: Padding(
            padding: const EdgeInsets.only(left: 6),
            child: Text(
              unit,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
                fontSize: 8.5,
                color: context.palette.muted,
              ),
            ),
          ),
        ),
        SizedBox(
          width: 34,
          child: Text(
            cell,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
              fontSize: 8,
              color: context.palette.muted.withValues(alpha: 0.8),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _kv(String label, String value, String unit, String cell) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      children: [
        Expanded(
          flex: 4,
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
              fontSize: 9.5,
              color: context.palette.muted,
            ),
          ),
        ),
        Expanded(
          flex: 5,
          child: Text(
            value,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: context.palette.ink,
            ),
          ),
        ),
        SizedBox(
          width: 44,
          child: Text(
            unit,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
              fontSize: 8.5,
              color: context.palette.muted,
            ),
          ),
        ),
        SizedBox(
          width: 30,
          child: Text(
            cell,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
              fontSize: 8,
              color: context.palette.muted.withValues(alpha: 0.8),
            ),
          ),
        ),
      ],
    ),
  );

  static String _f(double? v, int digits) =>
      v == null ? '—' : v.toStringAsFixed(digits);
}
