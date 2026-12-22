// The wall editor: the row the walls screen designs, in a form that writes it
// back to the project. Every field is the sheet's own input, named with the
// cell it comes from, and a field left blank stays blank rather than becoming
// a zero: a wall with no thickness is not a wall with a thickness of nothing.

import 'package:material_ui/material_ui.dart';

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
  late final _bracing = TextEditingController(
    text: _t0(widget.wall?.bracing?.toDouble()),
  );
  late final _rho = TextEditingController(text: _t0(widget.wall?.rhoPct));
  late final _pu = TextEditingController(text: _t0(widget.wall?.puKn));
  late final _m2 = TextEditingController(text: _t0(widget.wall?.m2Knm));
  late final _m1 = TextEditingController(text: _t0(widget.wall?.m1Knm));
  late final _k = TextEditingController(text: _t0(widget.wall?.k));

  static String _t0(num? v) =>
      v == null ? '' : (v == v.roundToDouble() ? v.toInt().toString() : '$v');

  List<TextEditingController> get _all => [
    _id,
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
          t: _num(_t),
          length: _num(_length),
          height: _num(_height),
          lf: _num(_lf),
          bracing: _num(_bracing)?.toInt(),
          rhoPct: _num(_rho),
          puKn: _num(_pu),
          m2Knm: _num(_m2),
          m1Knm: _num(_m1),
          k: _num(_k),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.wall != null;
    return Container(
      decoration: BoxDecoration(
        color: Sheet.p.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        border: Border.all(color: Sheet.p.fill.withValues(alpha: 0.14)),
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
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Sheet.p.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              tr(
                'A blank field stays blank. The engine prints REVIEW for it, and never reads it as a zero.',
              ),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 9.5,
                height: 1.4,
                color: Sheet.p.muted,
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
                        fontFamilyFallback: const ['NotoSansArabic'],
                        fontSize: 8.5,
                        color: Sheet.p.muted,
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
                        fontFamilyFallback: const ['NotoSansArabic'],
                        fontSize: 8.5,
                        color: Sheet.p.muted,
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
                        fontFamilyFallback: const ['NotoSansArabic'],
                        fontSize: 8.5,
                        color: Sheet.p.muted,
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
            _field(tr('Lf'), _lf, 'mm', 'F'),
            _field(tr('bracing'), _bracing, '1 / 2', 'G'),
            _field(tr('rho'), _rho, '%', 'H'),
            _field(tr('Pu'), _pu, 'kN', 'I'),
            _field(tr('M2'), _m2, 'kN·m', 'J'),
            _field(tr('M1'), _m1, 'kN·m', 'K'),
            _field(tr('k'), _k, '0.8 / 1 / 2', 'L'),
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
    String cell,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        SizedBox(
          width: 66,
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 10,
              color: Sheet.p.muted,
            ),
          ),
        ),
        Expanded(
          child: Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              color: Sheet.p.fill.withValues(alpha: 0.05),
              border: Border.all(color: Sheet.p.fill.withValues(alpha: 0.14)),
            ),
            child: TextField(
              controller: c,
              cursorColor: Sheet.p.ink,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 11,
                color: Sheet.p.ink,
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
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 8.5,
                color: Sheet.p.muted,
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
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 8,
              color: Sheet.p.muted.withValues(alpha: 0.8),
            ),
          ),
        ),
      ],
    ),
  );
}
