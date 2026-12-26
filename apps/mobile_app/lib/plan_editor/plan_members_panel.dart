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
    this.level = 0,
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

  /// The storey the sheet is showing: the floor row is that storey's floor.
  final int level;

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
  List<int> get levels =>
      widget.doc.levels.isEmpty ? const [0] : widget.doc.levels;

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
      margin: const EdgeInsets.fromLTRB(MSpace.sm, MSpace.xs, MSpace.sm, 0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(MRadius.sm),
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
                    padding: const EdgeInsets.fromLTRB(
                      MSpace.xs,
                      0,
                      MSpace.xs,
                      2,
                    ),
                    children: [
                      // The list is the building, storey by storey: the sheet
                      // shows one floor and the list says which floor each
                      // member is on, so the same wall on L1 and on L4 are two
                      // rows and not one.
                      for (final l in levels) ...[
                        _levelHeader(p, l),
                        for (final r in walls.where((w) => w.level == l))
                          _row(p, r.id, tr('WALL'), dimTextOfMetres(r.lengthM)),
                        for (final r in beams.where((b) => b.level == l))
                          _row(p, r.id, tr('BEAM'), dimTextOfMetres(r.lengthM)),
                        for (final c in columns.where((c) => c.level == l))
                          _row(
                            p,
                            c.id,
                            trf('{0} mm square', [dimTextOfMetres(c.sizeM)]),
                            dimTextOfMetres(c.sizeM),
                          ),
                        for (final o in openings.where((o) => o.level == l))
                          _row(
                            p,
                            o.id,
                            tr('OPENING'),
                            '${o.areaM2.toStringAsFixed(2)} m²',
                          ),
                        if (widget.outlineAreaM2 != null && l == widget.level)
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
    padding: const EdgeInsets.fromLTRB(
      MSpace.sm,
      MSpace.xs + 2,
      MSpace.sm,
      MSpace.xs,
    ),
    child: Row(
      children: [
        Text(
          tr('MEMBERS'),
          style: MTypeSheet.forPalette(p).eyebrow.copyWith(color: p.mutedDeep),
        ),
        const Spacer(),
        // The counts say what they count: a bare "2 / 0 / 0" beside a storey
        // strip reads as two storeys, and it is two walls.
        Text('${w}W · ${b}B · ${c}C', style: _meta(p, p.mutedDeep)),
      ],
    ),
  );

  /// One storey's band in the list.
  Widget _levelHeader(SheetPalette p, int l) {
    final on = l == widget.level;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, MSpace.xs + 2, 2, 3),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(MRadius.sm),
              color: on ? MColors.review : Colors.transparent,
              border: Border.all(
                color: on ? MColors.review : p.fill.withValues(alpha: 0.18),
              ),
            ),
            child: Text(
              'L${l + 1}',
              style: _meta(
                p,
                on ? MColors.surfaceDeep : p.mutedDeep,
              ).copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Container(height: 1, color: p.fill.withValues(alpha: 0.08)),
          ),
        ],
      ),
    );
  }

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
          borderRadius: BorderRadius.circular(MRadius.sm),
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
              style: _meta(p, on ? MColors.review : p.inkSoft).copyWith(
                fontWeight: FontWeight.w600,
                // The app's numbers are set in tabular figures so the digits
                // line up down a column: a list of lengths read as a column of
                // numbers, not as a ragged right edge.
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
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
      padding: const EdgeInsets.fromLTRB(
        MSpace.sm,
        MSpace.xs + 1,
        MSpace.sm,
        MSpace.xs + 2,
      ),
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
                    borderRadius: BorderRadius.circular(MRadius.sm),
                    borderSide: BorderSide(
                      color: p.fill.withValues(alpha: 0.18),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(MRadius.sm),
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
            borderRadius: BorderRadius.circular(MRadius.sm),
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

  /// The panel's small text, from the sheet's own scale.
  ///
  /// It used to set 9 and 0.3 here, so a storey chip on this panel was a
  /// different size from the same chip on the chain screen. The scale owns the
  /// size, the weight and the letter spacing; the caller owns only the ink,
  /// because the same level is drawn in four different colours on this panel
  /// (a member, a unit, a muted count, the review amber).
  TextStyle _meta(SheetPalette p, Color c) =>
      MTypeSheet.forPalette(p).meta.copyWith(color: c);
}
