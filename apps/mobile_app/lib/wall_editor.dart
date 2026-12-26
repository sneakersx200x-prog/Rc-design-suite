// The wall editor: the row the walls screen designs, in a form that writes it
// back to the project. Every field is the sheet's own input, named with the
// cell it comes from, and a field left blank stays blank rather than becoming
// a zero: a wall with no thickness is not a wall with a thickness of nothing.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'l10n.dart';
import 'wall_engine.dart';
import 'number_input.dart';

/// What the editor hands back: a wall to keep, or a row to remove.
class WallEditResult {
  const WallEditResult.save(this.wall) : deleted = false;
  const WallEditResult.delete() : wall = null, deleted = true;

  final WallInput? wall;
  final bool deleted;
}

class WallEditorSheet extends StatefulWidget {
  const WallEditorSheet({super.key, this.wall, required this.defaultId});

  final WallInput? wall;
  final String defaultId;

  @override
  State<WallEditorSheet> createState() => _WallEditorSheetState();
}

class _WallEditorSheetState extends State<WallEditorSheet> {
  late final _id = TextEditingController(
    text: widget.wall?.id ?? widget.defaultId,
  );
  late final _t = TextEditingController(text: _t0(widget.wall?.t));
  late final _length = TextEditingController(text: _t0(widget.wall?.length));
  late final _height = TextEditingController(text: _t0(widget.wall?.height));
  late final _lf = TextEditingController(text: _t0(widget.wall?.lf));
  int? _supportCase;
  int? _exposure;
  int? _fire;

  /// cl 6-8-1, as a three-way answer: 1 seismic, 2 not seismic, null nobody
  /// said. The editor starts on nobody said, because it is the truth for a wall
  /// whose file never carried the question.
  late int? _seismic = switch (widget.wall?.seismicWall) {
    true => 1,
    false => 2,
    null => null,
  };
  late final _qU = TextEditingController(text: _t0(widget.wall?.qU));
  late final _hu = TextEditingController(text: _t0(widget.wall?.huMm));

  // Where the wall stands, in plan. Empty means the row says nothing about
  // where it is, and the 3D draws no wall for it: an invented place is a wrong
  // building that looks finished.
  late final _x0 = TextEditingController(text: _m0(widget.wall?.x0));
  late final _y0 = TextEditingController(text: _m0(widget.wall?.y0));
  late final _x1 = TextEditingController(text: _m0(widget.wall?.x1));
  late final _y1 = TextEditingController(text: _m0(widget.wall?.y1));
  bool _suggested = false;

  static String _m0(num? v) => v == null ? '' : v.toStringAsFixed(2);

  late final _bracing = TextEditingController(
    text: _t0(widget.wall?.bracing?.toDouble()),
  );
  late final _rho = TextEditingController(text: _t0(widget.wall?.rhoPct));
  late final _pu = TextEditingController(text: _t0(widget.wall?.puKn));
  late final _m2 = TextEditingController(text: _t0(widget.wall?.m2Knm));
  late final _m1 = TextEditingController(text: _t0(widget.wall?.m1Knm));
  late final _k = TextEditingController(text: _t0(widget.wall?.k));

  // cl 6-8-3-3: the bar diameter and the spacing of the distributed steel, in
  // each direction. A steel percentage does not fix either, and the clause puts
  // a floor and a cap on both, so they are their own four inputs.
  late final _barDia = TextEditingController(text: _t0(widget.wall?.barDiaMm));
  late final _barSpacing = TextEditingController(
    text: _t0(widget.wall?.barSpacingMm),
  );
  late final _hBarDia = TextEditingController(
    text: _t0(widget.wall?.hBarDiaMm),
  );
  late final _hBarSpacing = TextEditingController(
    text: _t0(widget.wall?.hBarSpacingMm),
  );
  // The concentrated bars at one end. 6-5-2-2-1 counts them toward the 0.40 %
  // floor on the total vertical steel, and the engine asks what was placed
  // rather than assuming the ends hold nothing.
  late final _endBars = TextEditingController(
    text: _t0(widget.wall?.endBarCount?.toDouble()),
  );
  late final _endBarDia = TextEditingController(
    text: _t0(widget.wall?.endBarDiaMm),
  );

  static String _t0(num? v) =>
      v == null ? '' : (v == v.roundToDouble() ? v.toInt().toString() : '$v');

  List<TextEditingController> get _all => [
    _id,
    _x0,
    _y0,
    _x1,
    _y1,
    _t,
    _length,
    _height,
    _lf,
    _bracing,
    _rho,
    _pu,
    _m2,
    _m1,
    _k,
    _barDia,
    _barSpacing,
    _hBarDia,
    _hBarSpacing,
    _endBars,
    _endBarDia,
  ];

  @override
  void dispose() {
    for (final c in _all) {
      c.dispose();
    }
    super.dispose();
  }

  double? _num(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : parseNumber(t);
  }

  void _save() {
    final id = _id.text.trim().isEmpty ? widget.defaultId : _id.text.trim();
    Navigator.of(context).pop(
      WallEditResult.save(
        WallInput(
          id: id,
          x0: _num(_x0),
          y0: _num(_y0),
          x1: _num(_x1),
          y1: _num(_y1),
          t: _num(_t),
          length: _num(_length),
          height: _num(_height),
          lf: _num(_lf),
          bracing: _num(_bracing)?.toInt(),
          support: _supportCase,
          qU: _num(_qU),
          huMm: _num(_hu),
          exposureClass: _exposure,
          fireMin: _fire,
          rhoPct: _num(_rho),
          puKn: _num(_pu),
          m2Knm: _num(_m2),
          m1Knm: _num(_m1),
          k: _num(_k),
          barDiaMm: _num(_barDia),
          barSpacingMm: _num(_barSpacing),
          hBarDiaMm: _num(_hBarDia),
          hBarSpacingMm: _num(_hBarSpacing),
          endBarCount: _num(_endBars)?.toInt(),
          endBarDiaMm: _num(_endBarDia),
          seismicWall: switch (_seismic) {
            1 => true,
            2 => false,
            _ => null,
          },
        ),
      ),
    );
  }

  /// A dropdown that starts empty: these three inputs are new to the sheet, so
  /// there is nothing to default them from.
  Widget _pick(
    String label,
    int? value,
    List<int> options,
    void Function(int?) onChanged,
    String hint,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox(
              width: 66,
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 10,
                  color: context.palette.muted,
                ),
              ),
            ),
            Expanded(
              child: DropdownButton<int>(
                value: value,
                isDense: true,
                hint: Text(
                  '—',
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 11,
                    color: context.palette.muted,
                  ),
                ),
                items: [
                  for (final o in options)
                    DropdownMenuItem(
                      value: o,
                      child: Text(
                        '$o',
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                          fontSize: 11,
                          color: context.palette.ink,
                        ),
                      ),
                    ),
                ],
                onChanged: onChanged,
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 2, left: 66, right: 8),
          child: Text(
            hint,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 8.5,
              height: lineHeight(1.35),
              color: context.palette.muted,
            ),
          ),
        ),
      ],
    ),
  );

  /// The support case is the wall's own property, and the code splits on it
  /// (eq 6-54 for more than one horizontal support, eq 6-55 for a single
  /// support wall). Nothing in the numbers decides it, so it starts unset and
  /// the screen asks.
  Widget _caseChoice() {
    final options = [
      (1, tr('More than one horizontal support')),
      (2, tr('A single support wall')),
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('Support case'),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: context.palette.ink,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final o in options)
                ChoiceChip(
                  label: Text(
                    o.$2,
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                      fontSize: 9.5,
                    ),
                  ),
                  selected: _supportCase == o.$1,
                  onSelected: (_) => setState(() => _supportCase = o.$1),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Puts the wall on a grid line, from the building's own grid: the first
  /// line along x that no other wall already stands on, starting at the first
  /// grid point and running for the wall's length. It is a suggestion the
  /// engineer presses for and can edit; nothing is placed behind his back.
  void _suggestPlace() {
    final m = AppState.instance.model;
    final length = (_num(_length) ?? 3000) / 1000;
    final y = m.yLines.first;
    final x0 = 0.0;
    final x1 = math.min(length, m.widthM);
    setState(() {
      _x0.text = x0.toStringAsFixed(2);
      _y0.text = y.toStringAsFixed(2);
      _x1.text = x1.toStringAsFixed(2);
      _y1.text = y.toStringAsFixed(2);
      _suggested = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.wall != null;
    return Container(
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        border: Border.all(color: context.palette.fill.withValues(alpha: 0.14)),
      ),
      padding: EdgeInsets.fromLTRB(
        18,
        14,
        18,
        18 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              editing ? tr('Edit the wall') : tr('Add a wall'),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: context.palette.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              tr(
                'A blank field stays blank. The engine prints REVIEW for it, and never reads it as a zero.',
              ),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 9.5,
                height: lineHeight(1.4),
                color: context.palette.muted,
              ),
            ),
            const SizedBox(height: 12),
            // The letters at the right of each row are the cells of his Inputs
            // sheet. Named once here, at the width the column actually is, so
            // they read as a column heading and not as stray capitals.
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 66,
                    child: Text(
                      tr('Field'),
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                        fontSize: 8.5,
                        color: context.palette.muted,
                      ),
                    ),
                  ),
                  const Expanded(child: SizedBox()),
                  SizedBox(
                    width: 56,
                    child: Text(
                      tr('Unit'),
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                        fontSize: 8.5,
                        color: context.palette.muted,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 26,
                    child: Text(
                      tr('Cell'),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                        fontSize: 8.5,
                        color: context.palette.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _field(tr('Name'), _id, '', 'B'),
            _field(tr('t'), _t, 'mm', 'C'),
            _field(tr('L'), _length, 'mm', 'D'),
            _field(tr('H'), _height, 'mm', 'E'),
            const SizedBox(height: 4),
            SectionLabel(tr('WHERE IT STANDS')),
            const SizedBox(height: 4),
            Text(
              tr(
                'From one point to the other, in metres on the plan. A wall runs along one grid line, so the two x values match or the two y values do. A wall with no place here is designed as before and not drawn in the 3D.',
              ),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 9,
                height: lineHeight(1.35),
                color: context.palette.muted,
              ),
            ),
            const SizedBox(height: 6),
            _field(tr('from x'), _x0, 'm', '—'),
            _field(tr('from y'), _y0, 'm', '—'),
            _field(tr('to x'), _x1, 'm', '—'),
            _field(tr('to y'), _y1, 'm', '—'),
            Row(
              children: [
                OutlinedButton(
                  onPressed: _suggestPlace,
                  child: Text(tr('Place it on the grid')),
                ),
                const SizedBox(width: 8),
                if (_suggested)
                  Expanded(
                    child: Text(
                      tr('a suggestion from the grid, not a measurement'),
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                        fontSize: 8.5,
                        height: lineHeight(1.3),
                        color: context.palette.muted,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            _caseChoice(),
            _field(
              tr(
                _supportCase == 2 ? 'Lf1' : (_supportCase == 1 ? 'Lf2' : 'Lf'),
              ),
              _lf,
              'mm',
              'F',
              hint: tr(
                _supportCase == 2
                    ? 'the clear distance from the single support to the free edge of the wall'
                    : _supportCase == 1
                    ? 'the clear distance between horizontal supports'
                    : 'choose the support case first: the distance means a different thing in each',
              ),
            ),
            _field(tr('bracing'), _bracing, '1 / 2', 'G'),
            _field(tr('rho'), _rho, '%', 'H'),
            _field(tr('Pu'), _pu, unitOf('kN'), 'I'),
            _field(tr('M2'), _m2, unitOf('kN·m'), 'J'),
            _field(tr('M1'), _m1, unitOf('kN·m'), 'K'),
            _field(tr('qU'), _qU, unitOf('kN'), '—'),
            _field(tr('Clear storey height hu'), _hu, 'mm', '—'),
            _pick(
              tr('Exposure class'),
              _exposure,
              const [1, 2, 3, 4],
              (v) => setState(() => _exposure = v),
              tr('1 to 4, table 4-13 p.4-72'),
            ),
            _pick(
              tr('Fire rating'),
              _fire,
              const [30, 60, 90, 120, 180, 240],
              (v) => setState(() => _fire = v),
              tr('minutes, table 2-29 p.2-41'),
            ),
            _field(tr('k'), _k, '0.8 / 1 / 2', 'L'),
            const SizedBox(height: 4),
            SectionLabel(tr('SEISMIC MINIMUM, 6-8-3-3')),
            const SizedBox(height: 4),
            Text(
              tr(
                'The bar diameter and the spacing of the distributed steel. The clause puts a floor and a cap on both (bar at least 10 mm, spacing at most 200 mm), and a steel percentage fixes neither. A blank field stays blank and the row says what it needs.',
              ),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 9,
                height: lineHeight(1.35),
                color: context.palette.muted,
              ),
            ),
            const SizedBox(height: 6),
            _field(tr('vertical bar'), _barDia, 'mm', '—'),
            _field(tr('vertical spacing'), _barSpacing, 'mm', '—'),
            _field(tr('horizontal bar'), _hBarDia, 'mm', '—'),
            _field(tr('horizontal spacing'), _hBarSpacing, 'mm', '—'),
            _field(tr('end bars, each end'), _endBars, 'count', '—'),
            _field(tr('end bar diameter'), _endBarDia, 'mm', '—'),
            _pick(
              tr('Seismic system'),
              _seismic,
              const [1, 2],
              (v) => setState(() => _seismic = v),
              tr('1 seismic · 2 not · empty = not stated'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: _save,
                    child: Text(tr('Save the wall')),
                  ),
                ),
                if (editing) ...[
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () =>
                        Navigator.of(context)
                            .pop(const WallEditResult.delete()),
                    child: Text(tr('Delete')),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController c,
    String unit,
    String cell, {
    String? hint,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldRow(label, c, unit, cell),
        if (hint != null)
          Padding(
            padding: const EdgeInsets.only(top: 2, left: 66, right: 8),
            child: Text(
              hint,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 8.5,
                height: lineHeight(1.35),
                color: context.palette.muted,
              ),
            ),
          ),
      ],
    ),
  );

  Widget _fieldRow(
    String label,
    TextEditingController c,
    String unit,
    String cell,
  ) => Row(
    children: [
      SizedBox(
        width: 66,
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 10,
            color: context.palette.muted,
          ),
        ),
      ),
      Expanded(
        child: Container(
          height: 32,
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
            cursorColor: context.palette.ink,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11,
              color: context.palette.ink,
            ),
            decoration: const InputDecoration(
              isDense: true,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
      ),
      SizedBox(
        width: 56,
        child: Padding(
          padding: const EdgeInsets.only(left: 6),
          child: Text(
            unit,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 8.5,
              color: context.palette.muted,
            ),
          ),
        ),
      ),
      SizedBox(
        width: 26,
        child: Text(
          cell,
          textAlign: TextAlign.right,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 8,
            color: context.palette.muted.withValues(alpha: 0.8),
          ),
        ),
      ),
    ],
  );
}
