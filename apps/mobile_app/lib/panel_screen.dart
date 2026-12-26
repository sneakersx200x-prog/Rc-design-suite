// NOT VERIFIED - kept in the tree on purpose, and unreachable.
//
// This page was reachable from the slab screen's results card until 26 Dec
// 2026. It is not a design: it shows the panel table and its own header tells
// the reader not to use it for a final design. The button is gone, and
// test/no_panel_route_test.dart fails if anything in lib/ imports this file or
// names this class again.
//
// What it still needs before it can be a screen again, named here so whoever
// builds it does not start from nothing:
//   - the panel design: TwoWayDesign, per panel, with its moments and steel;
//   - the crack check of cl. 4-3-2-2: TwoWayDesign.crackLine(), which refuses
//     by name until the panel's exposure section and Ec are held;
//   - the deflection: slab_deflection, whose long-term part needs the sustained
//     share of the live load, which the code names and prints no value for.
// Until those three are on it, it stays where it is: in the tree, out of the
// navigation.
import 'package:material_ui/material_ui.dart';

import 'design/tokens.dart';

import 'slab_engine.dart';
import 'app_state.dart';
import 'port_notice.dart';
import 'number_input.dart';
import 'design/sheet_scaffold.dart';
import 'l10n.dart';

// ---------------------------------------------------------------------------
// Panel table: the per-panel moments and steel for a one-way solid slab.
// Same inputs as the summary screen; panels are entered as a span plus the end
// continuity, which is exactly what the sheet's R column carries.
// ---------------------------------------------------------------------------

class PanelScreen extends StatefulWidget {
  const PanelScreen({super.key, required this.inputs});
  final SlabInputs inputs;

  @override
  State<PanelScreen> createState() => _PanelScreenState();
}

class _PanelScreenState extends State<PanelScreen> {
  late final List<TextEditingController> _spans = [
    for (final v in AppState.instance.numbers('panels', 'spans', [
      5.0,
      4.0,
      6.0,
    ]))
      TextEditingController(text: v.toStringAsFixed(1)),
  ];
  late final List<int> _continuity = [
    for (final v in AppState.instance.numbers('panels', 'continuity', [
      1,
      0,
      2,
    ]))
      v.toInt(),
  ];

  void _saveSpans() => AppState.instance.touch('panels', 'spans', [
    for (final c in _spans) parseNumber(c.text) ?? 0.0,
  ]);

  void _saveContinuity() => AppState.instance.touch('panels', 'continuity', [
    for (final c in _continuity) c,
  ]);

  @override
  void dispose() {
    // Leaving the screen writes what was typed, not on a debounce that a kill
    // can outrun.
    AppState.instance.flush();
    for (final c in _spans) {
      c.dispose();
    }
    super.dispose();
  }

  double _v(TextEditingController c) => parseNumber(c.text) ?? 0;

  @override
  Widget build(BuildContext context) {
    final i = widget.inputs;
    // Every colour on this screen comes from the sheet palette, so it is the
    // same screen in both themes instead of a navy card on a light page.
    return SheetScaffold(
      title: tr('Panel table'),
      subtitle: tr('PANEL TABLE / BY PANEL'),
      // This table is read, not judged: it computes no verdict to put a word on.
      tabs: const [],
      tabIndex: 0,
      onTab: (_) {},
      children: [
        const PortNotice(),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: context.palette.review.withValues(alpha: 0.10),
            border: Border.all(color: context.palette.review),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            _wu(i) == null
                ? tr(
                    'NOT VERIFIED - DO NOT USE FOR FINAL DESIGN\n'
                    'wu is not known: the Loads screen has a box empty, so no '
                    'panel is designed here',
                  )
                : trf(
                    'NOT VERIFIED - DO NOT USE FOR FINAL DESIGN\nwu = {0} kN/m², the project\'s own design load',
                    [_wu(i)!.toStringAsFixed(3)],
                  ),
            style: TextStyle(
              color: context.palette.review,
              fontSize: 12,
              height: lineHeight(1.5),
            ),
          ),
        ),
        const SizedBox(height: 16),
        for (var k = 0; k < _spans.length; k++) cPanelCard(context, k, i),
        const SizedBox(height: 20),
        Text(
          tr(
            'The coefficients from the tables: positive 8/10/12, negative 10/12, K_lim = 0.223232 (Loads!C17).',
          ),
          style: TextStyle(
            color: context.palette.muted,
            fontSize: 11,
            height: lineHeight(1.6),
          ),
        ),
      ],
    );
  }

  Widget cPanelCard(BuildContext context, int k, SlabInputs i) {
    final span = _v(_spans[k]);
    final wu = _wu(i);
    if (wu == null) {
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.palette.card,
          borderRadius: BorderRadius.circular(6),
          border: Border(
            left: BorderSide(color: context.palette.review, width: 3),
          ),
        ),
        child: Text(
          trf('panel {0} is not designed: the Loads screen has no {1}', [
            '${k + 1}',
            AppState.instance.loadsInputs.missing.join(', '),
          ]),
          style: TextStyle(color: context.palette.review, fontSize: 12),
        ),
      );
    }
    final r = designOneWayPanel(
      spanM: span,
      otherSpanM: span * 2.5,
      wu: wu,
      fcu: i.fcu,
      fy: i.fy,
      thickness: i.thickness,
      cover: i.cover,
      barDiameter: i.barDiameter,
      continuity: _continuity[k],
    );
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        // The card surface is the palette's, not a fixed navy: on paper the
        // card is white and the text on it is ink.
        color: context.palette.card,
        borderRadius: BorderRadius.circular(6),
        border: Border(
          left: BorderSide(
            color: r.applicable
                ? context.palette.brand
                : context.palette.review,
            width: 3,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'بحر ${k + 1} | Panel ${k + 1}',
            style: TextStyle(color: context.palette.ink, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              SizedBox(
                width: 110,
                child: TextField(
                  controller: _spans[k],
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textDirection: TextDirection.ltr,
                  style: TextStyle(color: context.palette.ink, fontSize: 14),
                  decoration: InputDecoration(
                    labelText: 'البحر L [m]',
                    labelStyle: TextStyle(
                      color: context.palette.muted,
                      fontSize: 12,
                    ),
                    filled: true,
                    // The field fill comes from the palette: a tint of the
                    // ink, so it is a raised field on a dark page and a sunken
                    // one on a light page, instead of a dark box on both.
                    fillColor: context.palette.fill.withValues(alpha: 0.06),
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  onChanged: (_) {
                    _saveSpans();
                    setState(() {});
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Wrap(
                  spacing: 6,
                  children: [
                    for (var c = 0; c < 3; c++)
                      ChoiceChip(
                        label: Text(
                          ['بسيط', 'طرف مستمر', 'طرفان'][c],
                          style: const TextStyle(fontSize: 10),
                        ),
                        selected: _continuity[k] == c,
                        onSelected: (_) {
                          setState(() => _continuity[k] = c);
                          _saveContinuity();
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (!r.applicable)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.note,
                  style: TextStyle(
                    color: context.palette.review,
                    fontSize: 12,
                    height: lineHeight(1.4),
                  ),
                ),
                const SizedBox(height: 6),
                _kv(
                  't',
                  '${r.thickness.toStringAsFixed(0)} mm',
                  r.thicknessVerdict,
                  color: r.thicknessOk
                      ? context.palette.pass
                      : context.palette.fail,
                ),
                _kv(
                  'Deflection',
                  r.deflectionVerdict.tag,
                  r.deflectionLine,
                  color: r.deflectionVerdict.tag == 'FAIL'
                      ? context.palette.fail
                      : (r.deflectionOk
                            ? context.palette.pass
                            : context.palette.review),
                ),
              ],
            )
          else
            Column(
              children: [
                _kv(
                  'M+',
                  '${r.mPos.toStringAsFixed(2)} kN·m/m',
                  'wu·L²/${[8, 10, 12][_continuity[k]]}',
                ),
                _kv(
                  'M-',
                  '${r.mNeg.toStringAsFixed(2)} kN·m/m',
                  _continuity[k] == 0
                      ? '—'
                      : 'wu·L²/${[0, 10, 12][_continuity[k]]}',
                ),
                _kv(
                  'As+',
                  '${r.asPos.toStringAsFixed(0)} mm²/m',
                  'fcd·b·x/fyd ≥ As,min',
                ),
                _kv(
                  'As-',
                  '${r.asNeg.toStringAsFixed(0)} mm²/m',
                  r.mNeg <= 0 ? '—' : 'fcd·b·x/fyd ≥ As,min',
                ),
                _kv(
                  't',
                  '${r.thickness.toStringAsFixed(0)} mm',
                  r.thicknessVerdict,
                  color: r.thicknessOk
                      ? context.palette.pass
                      : context.palette.fail,
                ),
                _kv(
                  'Mu,lim',
                  '${r.muLim.toStringAsFixed(2)} kN·m/m',
                  r.flexureOk ? 'PASS | M+ ≤ Mu,lim' : 'FAIL | M+ > Mu,lim',
                  color: r.flexureOk
                      ? context.palette.pass
                      : context.palette.fail,
                ),
                _kv(
                  'q / q_cu',
                  '${r.q.toStringAsFixed(3)} / ${r.qcu.toStringAsFixed(3)} N/mm²',
                  r.shearOk ? 'PASS | cl 4-2-2-2' : 'FAIL | cl 4-2-2-2',
                  color: r.shearOk
                      ? context.palette.pass
                      : context.palette.fail,
                ),
                // The deflection was computed and never printed here: the same
                // defect in another form. PARTIAL is its own word.
                _kv(
                  'Deflection',
                  r.deflectionVerdict.tag,
                  r.deflectionLine,
                  color: r.deflectionVerdict.tag == 'FAIL'
                      ? context.palette.fail
                      : (r.deflectionOk
                            ? context.palette.pass
                            : context.palette.review),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _kv(String k, String v, String note, {Color? color}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 62,
          child: Text(
            k,
            style: TextStyle(color: context.palette.muted, fontSize: 12),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                v,
                style: TextStyle(
                  color: color ?? context.palette.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                note,
                textDirection: TextDirection.ltr,
                style: TextStyle(color: context.palette.muted, fontSize: 10),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  /// Ultimate load as the workbook holds it: Loads!C34 = MAX(wu_f, wu_r) =
  /// 12.853 kN/m2 in build311, unchanged from build280. Carried, not derived, and the banner says
  /// so; the load build-up is a separate module that is not migrated.
  /// The design load the project carries, or null while a load is missing.
  /// It used to be the literal 12.853 written into this screen, which is his
  /// sheet's number for his building and not this project's.
  double? _wu(SlabInputs i) => AppState.instance.loadsResult?.ultimate;
}
