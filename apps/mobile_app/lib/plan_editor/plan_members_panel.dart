// The members beside the drawing: one list of what the sheet has, and the
// dimension of the one that is picked.
//
// He asked that the drawing and the model be one thing. So a member tapped on
// the sheet is the member lit in this list, a row tapped here is the member lit
// on the sheet, and the dimension under the list is a field: type the length
// and the wall moves, the way a dimension on a drawing is the thing that says
// how long the line is.

import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';
import '../drawing_units.dart';
import '../l10n.dart';
import 'plan_doc.dart';

class PlanMembersPanel extends StatefulWidget {
  const PlanMembersPanel({
    super.key,
    required this.doc,
    required this.selectedId,
    required this.onSelect,
    required this.onLength,
    required this.onSize,
    this.outlineAreaM2,
  });

  final PlanDoc doc;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  /// A run given a new length, its start held.
  final void Function(String id, double metres) onLength;

  /// A column given a new section.
  final void Function(String id, double metres) onSize;

  /// The area the walls close, when they close one: the floor the 3D stands on.
  /// A slab has no element of its own yet, so its row is the drawing's own
  /// answer and not a thing to pick.
  final double? outlineAreaM2;

  @override
  State<PlanMembersPanel> createState() => _PlanMembersPanelState();
}

class _PlanMembersPanelState extends State<PlanMembersPanel> {
  final ScrollController _scroll = ScrollController();
  final TextEditingController _field = TextEditingController();
  String? _fieldId;

  @override
  void initState() {
    super.initState();
    _seedField();
  }

  @override
  void didUpdateWidget(PlanMembersPanel old) {
    super.didUpdateWidget(old);
    final before = old.selectedId;
    if (before != widget.selectedId || _fieldId != widget.selectedId) {
      _seedField();
      _reveal();
    } else if (_field.text != _valueText()) {
      // The same member, changed somewhere else: the field follows the drawing
      // and not the other way round, so a number typed here is never kept after
      // the wall it named has grown another way.
      _seedField();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _field.dispose();
    super.dispose();
  }

  /// Every row the list shows, in the order it shows them: the walls, the
  /// beams, the columns.
  List<String> get _order => [
    for (final r in widget.doc.walls) r.id,
    for (final r in widget.doc.beams) r.id,
    for (final c in widget.doc.columns) c.id,
    for (final o in widget.doc.openings) o.id,
  ];

  double? get _selectedMetres {
    final id = widget.selectedId;
    if (id == null) return null;
    final run = widget.doc.runById(id);
    if (run != null) return run.lengthM;
    return widget.doc.columnById(id)?.sizeM;
  }

  bool get _selectedIsColumn =>
      widget.selectedId != null &&
      widget.doc.columnById(widget.selectedId!) != null;

  bool get _selectedIsOpening =>
      widget.selectedId != null &&
      widget.doc.openingById(widget.selectedId!) != null;

  String _valueText() {
    final m = _selectedMetres;
    return m == null ? '' : dimTextOfMetres(m);
  }

  void _seedField() {
    _fieldId = widget.selectedId;
    _field.text = _valueText();
  }

  /// The row of the picked member, kept in sight when the sheet picks it.
  void _reveal() {
    final i = _order.indexOf(widget.selectedId ?? '');
    if (i < 0 || !_scroll.hasClients) return;
    final target = (i * 24.0 - 24.0).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    _scroll.animateTo(
      target,
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
    );
  }

  void _submit(String raw) {
    final id = widget.selectedId;
    if (id == null) return;
    final mm = double.tryParse(raw.replaceAll(RegExp(r'[^0-9.]'), ''));
    if (mm == null || mm <= 0) {
      _seedField();
      return;
    }
    if (_selectedIsColumn) {
      widget.onSize(id, mm / 1000);
    } else {
      widget.onLength(id, mm / 1000);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = SheetPalette.cad;
    final walls = widget.doc.walls;
    final beams = widget.doc.beams;
    final columns = widget.doc.columns;
    final openings = widget.doc.openings;
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 4, 10, 0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: p.fill.withValues(alpha: 0.035),
        border: Border.all(color: p.fill.withValues(alpha: 0.12)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _header(p, walls.length, beams.length, columns.length),
          Expanded(
            child: _order.isEmpty
                ? Center(
                    child: Text(
                      tr('Nothing on the sheet yet'),
                      style: _meta(p, p.mutedDeep),
                    ),
                  )
                : ListView(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 2),
                    children: [
                      if (walls.isNotEmpty) _group(p, 'WALLS', walls.length),
                      for (final r in walls)
                        _row(p, r.id, tr('WALL'), dimTextOfMetres(r.lengthM)),
                      if (beams.isNotEmpty) _group(p, 'BEAMS', beams.length),
                      for (final r in beams)
                        _row(p, r.id, tr('BEAM'), dimTextOfMetres(r.lengthM)),
                      if (columns.isNotEmpty)
                        _group(p, 'COLUMNS', columns.length),
                      for (final c in columns)
                        _row(
                          p,
                          c.id,
                          trf('{0} mm square', [dimTextOfMetres(c.sizeM)]),
                          dimTextOfMetres(c.sizeM),
                        ),
                      if (openings.isNotEmpty)
                        _group(p, 'OPENINGS', openings.length),
                      for (final o in openings)
                        _row(
                          p,
                          o.id,
                          tr('OPENING'),
                          '${o.areaM2.toStringAsFixed(2)} m²',
                        ),
                      if (widget.outlineAreaM2 != null) ...[
                        _group(p, 'SLABS', 1),
                        _row(
                          p,
                          tr('FLOOR'),
                          tr('closed outline'),
                          '${widget.outlineAreaM2!.toStringAsFixed(1)} m²',
                          selectable: false,
                        ),
                      ],
                    ],
                  ),
          ),
          _inspector(p),
        ],
      ),
    );
  }

  Widget _header(SheetPalette p, int w, int b, int c) => Padding(
    padding: const EdgeInsets.fromLTRB(9, 6, 9, 4),
    child: Row(
      children: [
        Text(
          tr('MEMBERS'),
          style: _meta(p, p.mutedDeep).copyWith(letterSpacing: 1.4),
        ),
        const Spacer(),
        Text('$w / $b / $c', style: _meta(p, p.mutedDeep)),
      ],
    ),
  );

  Widget _group(SheetPalette p, String label, int n) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 4, 6, 2),
    child: Row(
      children: [
        Text(label, style: _meta(p, p.muted).copyWith(letterSpacing: 1.1)),
        const SizedBox(width: 5),
        Text(
          '$n',
          style: _meta(p, p.mutedDeep).copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );

  Widget _row(
    SheetPalette p,
    String id,
    String kindLabel,
    String right, {
    bool selectable = true,
  }) {
    final on = selectable && id == widget.selectedId;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: selectable ? () => widget.onSelect(id) : null,
      child: Container(
        height: 22,
        margin: const EdgeInsets.only(bottom: 1),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
          color: on ? MColors.review.withValues(alpha: 0.16) : null,
          border: Border(
            left: BorderSide(
              width: 2,
              color: on ? MColors.review : Colors.transparent,
            ),
          ),
        ),
        child: Row(
          children: [
            Text(
              id,
              style: _meta(
                p,
                on ? MColors.review : p.inkSoft,
              ).copyWith(fontWeight: on ? FontWeight.w700 : FontWeight.w500),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                kindLabel,
                style: _meta(p, p.mutedDeep),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              right,
              style: _meta(
                p,
                on ? MColors.review : p.inkSoft,
              ).copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _inspector(SheetPalette p) {
    final id = widget.selectedId;
    final m = _selectedMetres;
    final on = id != null && m != null;
    return Container(
      padding: const EdgeInsets.fromLTRB(9, 5, 9, 6),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: p.fill.withValues(alpha: 0.10))),
      ),
      child: Row(
        children: [
          Text(
            on
                ? (_selectedIsOpening
                      ? tr('OPENING')
                      : _selectedIsColumn
                      ? tr('SECTION')
                      : tr('LENGTH'))
                : tr('Pick a member'),
            style: _meta(
              p,
              on ? p.muted : p.mutedDeep,
            ).copyWith(letterSpacing: 1.2),
          ),
          const SizedBox(width: 8),
          if (on && _selectedIsOpening) ...[
            Text(
              '${widget.doc.openingById(widget.selectedId!)?.areaM2.toStringAsFixed(2) ?? '—'} m²',
              style: _meta(p, p.ink).copyWith(fontWeight: FontWeight.w700),
            ),
            const Spacer(),
          ] else if (on) ...[
            SizedBox(
              width: 74,
              height: 26,
              child: TextField(
                controller: _field,
                enabled: true,
                textAlign: TextAlign.right,
                keyboardType: TextInputType.number,
                style: _meta(p, p.ink).copyWith(fontWeight: FontWeight.w700),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 6,
                  ),
                  filled: true,
                  fillColor: p.ground,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(5),
                    borderSide: BorderSide(
                      color: p.fill.withValues(alpha: 0.18),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(5),
                    borderSide: BorderSide(
                      color: p.fill.withValues(alpha: 0.18),
                    ),
                  ),
                ),
                onSubmitted: _submit,
              ),
            ),
            const SizedBox(width: 5),
            Text('mm', style: _meta(p, p.mutedDeep)),
            const Spacer(),
            _step(p, '-', () => _nudge(-0.1)),
            const SizedBox(width: 5),
            _step(p, '+', () => _nudge(0.1)),
          ] else
            const Spacer(),
        ],
      ),
    );
  }

  void _nudge(double delta) {
    final id = widget.selectedId;
    final m = _selectedMetres;
    if (id == null || m == null) return;
    final next = (m + delta).clamp(0.1, 200.0);
    if (_selectedIsColumn) {
      widget.onSize(id, next);
    } else {
      widget.onLength(id, next);
    }
  }

  Widget _step(SheetPalette p, String label, VoidCallback tap) =>
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        child: Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            color: p.fill.withValues(alpha: 0.07),
            border: Border.all(color: p.fill.withValues(alpha: 0.16)),
          ),
          child: Text(
            label,
            style: _meta(
              p,
              p.inkSoft,
            ).copyWith(fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ),
      );

  TextStyle _meta(SheetPalette p, Color c) => TextStyle(
    fontFamily: 'Manrope',
    fontFamilyFallback: const ['NotoSansArabic'],
    fontSize: 9,
    letterSpacing: 0.3,
    color: c,
  );
}
