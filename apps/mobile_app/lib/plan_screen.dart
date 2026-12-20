import 'package:material_ui/material_ui.dart';

import 'building_model.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'loads_engine.dart';

// ---- the model, in plan ---------------------------------------------------
// He draws the grid and the app places a column at every intersection, works
// out the area each column carries from the geometry, and puts the load on it.
// His workbook states that area for six of its columns; the number is shown
// beside ours so the geometry is proved rather than asserted.
class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key});

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  // His own grid: three spans of 5 m across, two of 6 m deep. A new project
  // starts from it, and every span is his to change.
  final List<TextEditingController> _x = [
    TextEditingController(text: '5'),
    TextEditingController(text: '5'),
    TextEditingController(text: '5'),
  ];
  final List<TextEditingController> _y = [
    TextEditingController(text: '6'),
    TextEditingController(text: '6'),
  ];
  String? _error;
  final TextEditingController _floors = TextEditingController(text: '5');
  final TextEditingController _storey = TextEditingController(text: '3.1');

  double get _designLoad => computeLoads(referenceLoadsInputs()).ultimate;

  BuildingModel get _model {
    final xs = _x.map((c) => double.tryParse(c.text.trim()) ?? 0).where((v) => v > 0).toList();
    final ys = _y.map((c) => double.tryParse(c.text.trim()) ?? 0).where((v) => v > 0).toList();
    return BuildingModel(
      xSpans: xs.isEmpty ? const [5] : xs,
      ySpans: ys.isEmpty ? const [6] : ys,
      designLoadKnm2: _designLoad,
      floors: int.tryParse(_floors.text.trim()) ?? 1,
      storeyHeightM: double.tryParse(_storey.text.trim()) ?? 3.1,
    );
  }

  void _add(List<TextEditingController> list, double v) {
    setState(() => list.add(TextEditingController(text: v == v.roundToDouble() ? v.toStringAsFixed(0) : '$v')));
  }

  @override
  void dispose() {
    _floors.dispose();
    _storey.dispose();
    for (final c in [..._x, ..._y]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = _model;
    final cols = m.columns;
    final totalArea = cols.fold(0.0, (a, c) => a + c.tributaryM2);
    return SheetScaffold(
      title: 'Model',
      subtitle: 'GRID / COLUMNS / TRIBUTARY',
      stateWord: '${cols.length} COLUMNS',
      stateColor: MColors.blue500,
      tabs: const ['PLAN'],
      tabIndex: 0,
      onTab: (_) {},
      children: [
        SectionLabel('THE GRID', trailing: 'spans in metres'),
        const SizedBox(height: 8),
        _SpanRow(label: 'X spans', controllers: _x, onAdd: () => _add(_x, 5), onChanged: () => setState(() {})),
        const SizedBox(height: 8),
        _SpanRow(label: 'Y spans', controllers: _y, onAdd: () => _add(_y, 6), onChanged: () => setState(() {})),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: const TextStyle(fontFamily: 'Manrope', fontSize: 11, color: MColors.fail)),
        ],
        const SizedBox(height: 8),
        Row(children: [
          SizedBox(width: 66, child: Text('Floors', style: MTypeSheet.item.copyWith(fontFamily: 'Manrope', fontSize: 11))),
          SizedBox(
            width: 62,
            child: TextField(
              controller: _floors,
              onChanged: (_) => setState(() {}),
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              style: MTypeSheet.value.copyWith(fontFamily: 'Manrope', fontSize: 14),
              decoration: _fieldDecoration(),
            ),
          ),
          const SizedBox(width: 14),
          SizedBox(width: 96, child: Text('Storey height', style: MTypeSheet.item.copyWith(fontFamily: 'Manrope', fontSize: 11))),
          SizedBox(
            width: 62,
            child: TextField(
              controller: _storey,
              onChanged: (_) => setState(() {}),
              textAlign: TextAlign.center,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: MTypeSheet.value.copyWith(fontFamily: 'Manrope', fontSize: 14),
              decoration: _fieldDecoration(),
            ),
          ),
          const SizedBox(width: 6),
          Text('m', style: MTypeSheet.unit.copyWith(fontFamily: 'Manrope')),
        ]),
        const SizedBox(height: 18),
        Container(
          height: 260,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: Colors.white.withValues(alpha: 0.03),
            border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
          ),
          padding: const EdgeInsets.all(14),
          child: CustomPaint(painter: _PlanPainter(m), child: const SizedBox.expand()),
        ),
        const SizedBox(height: 10),
        Text('${m.widthM.toStringAsFixed(1)} × ${m.depthM.toStringAsFixed(1)} m  ·  ${m.planAreaM2.toStringAsFixed(1)} m² plan  ·  '
            '${m.floors} floors at ${m.storeyHeightM.toStringAsFixed(1)} m = ${m.heightM.toStringAsFixed(1)} m  ·  '
            'design load ${m.designLoadKnm2.toStringAsFixed(3)} kN/m²',
            style: MTypeSheet.meta.copyWith(fontFamily: 'Manrope')),
        const SizedBox(height: 20),
        SectionLabel('WHAT EACH COLUMN CARRIES', trailing: 'OWN ENGINE'),
        const SizedBox(height: 4),
        for (final c in cols) _ColumnRow(c: c, perFloor: m.loadPerFloorOn(c), base: m.loadAtBaseOn(c), floors: m.floors),
        const SizedBox(height: 8),
        Text('Tributary areas sum to ${totalArea.toStringAsFixed(2)} m² against a plan of ${m.planAreaM2.toStringAsFixed(2)} m².',
            style: MTypeSheet.meta.copyWith(fontFamily: 'Manrope')),
      ],
    );
  }
}

InputDecoration _fieldDecoration() => InputDecoration(
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(vertical: 8),
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.05),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
      ),
    );

class _SpanRow extends StatelessWidget {
  const _SpanRow({required this.label, required this.controllers, required this.onAdd, required this.onChanged});
  final String label;
  final List<TextEditingController> controllers;
  final VoidCallback onAdd;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      SizedBox(
        width: 66,
        child: Text(label, style: MTypeSheet.item.copyWith(fontFamily: 'Manrope', fontSize: 11)),
      ),
      for (var i = 0; i < controllers.length; i++) ...[
        SizedBox(
          width: 62,
          child: TextField(
            controller: controllers[i],
            onChanged: (_) => onChanged(),
            textAlign: TextAlign.center,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: MTypeSheet.value.copyWith(fontFamily: 'Manrope', fontSize: 14),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.05),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
      ],
      IconButton(
        onPressed: onAdd,
        icon: const Icon(Icons.add, size: 16, color: Color(0xFF9FB3C8)),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
      ),
    ]);
  }
}

class _ColumnRow extends StatelessWidget {
  const _ColumnRow({required this.c, required this.perFloor, required this.base, required this.floors});
  final ColumnNode c;
  final double perFloor;
  final double base;
  final int floors;

  @override
  Widget build(BuildContext context) {
    final his = BuildingModel.scheduleAreaM2[c.id];
    final differs = his != null && (his - c.tributaryM2).abs() > 1e-9;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          SizedBox(
            width: 44,
            child: Text(c.id,
                style: MTypeSheet.value.copyWith(fontFamily: 'Manrope', fontSize: 14, color: Colors.white)),
          ),
          Expanded(
            child: Text('${c.kind}  ·  ${c.tributaryM2.toStringAsFixed(2)} m²',
                style: MTypeSheet.item.copyWith(fontFamily: 'Manrope', fontSize: 11)),
          ),
          Text(base.toStringAsFixed(1),
              style: MTypeSheet.value.copyWith(fontFamily: 'Manrope', fontSize: 16)),
          SizedBox(
            width: 40,
            child: Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Text('kN', style: MTypeSheet.unit.copyWith(fontFamily: 'Manrope')),
            ),
          ),
        ]),
        const SizedBox(height: 3),
        Text(
          '$floors floors × ${perFloor.toStringAsFixed(1)} kN, so ${base.toStringAsFixed(1)} kN at the base',
          style: MTypeSheet.meta.copyWith(fontFamily: 'Manrope', color: const Color(0xFF8CA0B8)),
        ),
        const SizedBox(height: 2),
        Text(
          his == null
              ? 'his schedule names no ${c.id}'
              : differs
                  ? 'his schedule says ${his.toStringAsFixed(2)} m² for ${c.id}'
                  : 'his schedule says the same: ${his.toStringAsFixed(2)} m²',
          style: MTypeSheet.meta.copyWith(
              fontFamily: 'Manrope', color: differs ? MColors.review : const Color(0xFF5F7590)),
        ),
      ]),
    );
  }
}

class _PlanPainter extends CustomPainter {
  _PlanPainter(this.m);
  final BuildingModel m;

  @override
  void paint(Canvas canvas, Size size) {
    final xs = m.xLines, ys = m.yLines;
    final w = m.widthM, d = m.depthM;
    final scale = (size.width - 24) / (w > d ? w : d);
    final ox = (size.width - w * scale) / 2;
    final oy = (size.height - d * scale) / 2;

    Offset at(double x, double y) => Offset(ox + x * scale, oy + (d - y) * scale);

    final line = Paint()
      ..color = const Color(0xFF2F82FF).withValues(alpha: 0.55)
      ..strokeWidth = 1;
    final slab = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..style = PaintingStyle.fill;

    // The panels between grid lines.
    for (var i = 0; i < xs.length - 1; i++) {
      for (var j = 0; j < ys.length - 1; j++) {
        final r = Rect.fromPoints(at(xs[i], ys[j]), at(xs[i + 1], ys[j + 1]));
        canvas.drawRect(r, slab);
      }
    }
    for (final x in xs) {
      canvas.drawLine(at(x, 0), at(x, d), line);
    }
    for (final y in ys) {
      canvas.drawLine(at(0, y), at(w, y), line);
    }

    final node = Paint()..color = Colors.white;
    final ring = Paint()
      ..color = const Color(0xFF06121F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final c in m.columns) {
      final p = at(c.xM, c.yM);
      canvas.drawCircle(p, 5, node);
      canvas.drawCircle(p, 5, ring);
    }
  }

  @override
  bool shouldRepaint(covariant _PlanPainter old) => true;
}
