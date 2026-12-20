import 'package:material_ui/material_ui.dart';

import 'column_engine.dart';
import 'design/sheet_scaffold.dart';
import 'design/sheet_stored_values.dart';
import 'design/slab_drawings.dart';
import 'design/tokens.dart';

// ---- columns --------------------------------------------------------------
// One row per active column and storey group, from the column engine, which is
// rebuilt in the app and checked against the Columns sheet's cached cells; it
// is not the evaluator. The screen opens on the governing row, the one with the
// highest utilisation of either kind, and every number says what it is.
class ColumnScreen extends StatefulWidget {
  const ColumnScreen({super.key});

  @override
  State<ColumnScreen> createState() => _ColumnScreenState();
}

class _ColumnScreenState extends State<ColumnScreen> {
  final ColumnsDesign design = workbookDesign();
  late int _selected = _governingRow();
  int _tab = 0;

  int _governingRow() {
    var best = 0;
    var worst = -1.0;
    for (var i = 0; i < design.groups.length; i++) {
      final g = design.groups[i];
      final u = g.axialUtil > g.bendingUtil ? g.axialUtil : g.bendingUtil;
      if (u > worst) {
        worst = u;
        best = i;
      }
    }
    return best;
  }

  ColumnGroupResult get _row => design.groups[_selected];

  double get _worstUtil {
    final g = _row;
    return g.axialUtil > g.bendingUtil ? g.axialUtil : g.bendingUtil;
  }

  /// Utilisation is a ratio the engine compares against 1. Above 1 is a
  /// failure of that check, and the screen says so in red.
  Color get _wordColor => _worstUtil > 1.0 ? MColors.fail : MColors.review;

  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      title: 'Columns',
      subtitle: 'COLUMNS / STOREY GROUPS',
      stateWord: _worstUtil > 1.0 ? 'FAIL' : 'REVIEW',
      stateColor: _wordColor,
      tabs: const ['GROUPS', 'DETAIL'],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      children: _tab == 0 ? _groups() : _detail(),
    );
  }

  List<Widget> _groups() {
    final groups = design.groups;
    return [
      SectionLabel('${groups.length} GROUPS', trailing: 'tap a row'),
      const SizedBox(height: 8),
      for (var i = 0; i < groups.length; i++) _groupRow(i, groups[i]),
      const SizedBox(height: 14),
      const Text('The list opens on the governing row: the group with the higher of its two utilisations.',
          style: TextStyle(fontFamily: 'Manrope', fontSize: 9.5, height: 1.4, color: Color(0xFF7E93AA))),
    ];
  }

  Widget _groupRow(int i, ColumnGroupResult g) {
    final selected = i == _selected;
    final u = g.axialUtil > g.bendingUtil ? g.axialUtil : g.bendingUtil;
    final tone = u > 1.0 ? MColors.fail : MColors.review;
    return GestureDetector(
      onTap: () => setState(() {
        _selected = i;
        _tab = 1;
      }),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.white.withValues(alpha: selected ? 0.07 : 0.03),
          border: Border.all(
              color: selected ? MColors.blue500.withValues(alpha: 0.55) : Colors.white.withValues(alpha: 0.08)),
        ),
        child: Row(children: [
          SizedBox(
            width: 54,
            child: Text(g.code,
                maxLines: 1,
                style: const TextStyle(
                    fontFamily: 'Manrope', fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
          ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${_n(g.bMm)} × ${_n(g.hMm)}   ·   ${g.barCount} bars   ·   ${g.steelPct.toStringAsFixed(2)} %',
                  style: const TextStyle(fontFamily: 'Manrope', fontSize: 10.5, color: Color(0xFFC7D4E4))),
              const SizedBox(height: 2),
              Text('group ${g.group}   ·   ${g.groupHeightM.toStringAsFixed(2)} m',
                  style: const TextStyle(
                      fontFamily: 'Manrope', fontSize: 8.5, letterSpacing: 0.8, color: Color(0xFF5F7590))),
            ]),
          ),
          Text(u.toStringAsFixed(3),
              style: TextStyle(
                  fontFamily: 'Manrope', fontSize: 13, fontWeight: FontWeight.w700, color: tone)),
        ]),
      ),
    );
  }

  List<Widget> _detail() {
    final g = _row;
    return [
      SectionLabel('SECTION', trailing: '${g.code} · group ${g.group}'),
      const SizedBox(height: 10),
      Container(
        height: 200,
        decoration: sheetCard(),
        padding: const EdgeInsets.all(6),
        child: ColumnSectionDrawing(
          bMm: g.bMm,
          hMm: g.hMm,
          bars: g.barCount,
          barDiaMm: g.barDiaMm,
          stirrupDiaMm: g.stirrupDiaMm,
        ),
      ),
      const SizedBox(height: 18),
      // This group's own row in his workbook, read as stored: found by the name
      // in the sheet, never by counting rows.
      SheetStoredValues(
        sheet: 'الأعمدة Columns',
        nameColumn: 'H',
        name: g.code,
        // Only the name column is labelled. The rest are shown by their cell,
        // because the sheet has no header row here and a guessed label would be
        // worse than a cell reference.
        refs: const ['H', 'I', 'J', 'K', 'L', 'M', 'N', 'Y'],
        labels: const {'H': 'Group'},
      ),
      const SizedBox(height: 18),
      const SectionLabel('FORCES', trailing: 'from the engine'),
      const SizedBox(height: 6),
      SheetValue(label: 'Axial  Pu', value: g.puKN.toStringAsFixed(1), unit: 'kN'),
      SheetValue(label: 'Moment  Mx', value: g.mxKNm.toStringAsFixed(2), unit: 'kN·m'),
      SheetValue(label: 'Moment  My', value: g.myKNm.toStringAsFixed(2), unit: 'kN·m'),
      SheetValue(label: 'Slenderness  lambda', value: g.lambda.toStringAsFixed(2)),
      const SizedBox(height: 16),
      const SectionLabel('DESIGN', trailing: 'OWN ENGINE'),
      const SizedBox(height: 6),
      SheetValue(
          label: 'Axial capacity  P cap',
          value: g.pCapKN.toStringAsFixed(1),
          unit: 'kN',
          state: 'CAPACITY'),
      SheetValue(
        label: 'Axial utilisation',
        value: g.axialUtil.toStringAsFixed(3),
        state: g.axialUtil > 1.0 ? 'OVER 1.0' : 'UNDER 1.0',
        stateColor: g.axialUtil > 1.0 ? MColors.fail : MColors.review,
        valueColor: g.axialUtil > 1.0 ? MColors.fail : null,
      ),
      SheetValue(
        label: 'Bending utilisation',
        value: g.bendingUtil.toStringAsFixed(3),
        state: g.bendingUtil > 1.0 ? 'OVER 1.0' : 'UNDER 1.0',
        stateColor: g.bendingUtil > 1.0 ? MColors.fail : MColors.review,
        valueColor: g.bendingUtil > 1.0 ? MColors.fail : null,
      ),
      SheetValue(label: 'Steel provided  As', value: g.asProvidedMm2.toStringAsFixed(0), unit: 'mm²'),
      SheetValue(label: 'Steel minimum  As,min', value: g.asMinMm2.toStringAsFixed(0), unit: 'mm²'),
      SheetValue(label: 'Steel ratio', value: g.steelPct.toStringAsFixed(2), unit: '%'),
      const SizedBox(height: 16),
      const SectionLabel('STIRRUPS', trailing: 'OWN ENGINE'),
      const SizedBox(height: 6),
      SheetValue(label: 'Spacing, middle', value: g.stirrupMidMm.toStringAsFixed(0), unit: 'mm'),
      SheetValue(label: 'Spacing, ends', value: g.stirrupEndMm.toStringAsFixed(0), unit: 'mm'),
      SheetValue(label: 'Confinement length', value: g.confineLengthMm.toStringAsFixed(0), unit: 'mm'),
      SheetValue(label: 'Stirrup count', value: '${g.stirrupCount}'),
      const SizedBox(height: 16),
      const SectionLabel('QUANTITIES', trailing: 'per group'),
      const SizedBox(height: 6),
      SheetValue(label: 'Main steel', value: g.mainSteelKg.toStringAsFixed(1), unit: 'kg'),
      SheetValue(label: 'Stirrup steel', value: g.stirrupSteelKg.toStringAsFixed(1), unit: 'kg'),
      SheetValue(label: 'Concrete', value: g.concreteM3.toStringAsFixed(3), unit: 'm³'),
    ];
  }

  String _n(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(0);
}
