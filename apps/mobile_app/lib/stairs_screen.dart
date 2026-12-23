import 'package:material_ui/material_ui.dart';

import 'design/sheet_scaffold.dart';
import 'dxf/dxf_document.dart';
import 'dxf/dxf_export_button.dart';
import 'dxf/stair_dxf.dart';
import 'design/tokens.dart';
import 'number_input.dart';
import 'stair_engine.dart';
import 'stairs_project.dart';

// ---- stairs ---------------------------------------------------------------
// One flight, designed the way his own Stairs sheet designs it: the sheet's
// inputs, the sheet's calculation order, the sheet's clauses. The 2025 print
// has no design clause for stairs and the sheet says so itself, so the screen
// says it too rather than citing a clause that does not exist.
class StairsScreen extends StatefulWidget {
  const StairsScreen({super.key});

  @override
  State<StairsScreen> createState() => _StairsScreenState();
}

class _StairsScreenState extends State<StairsScreen> {
  final StairsProject _project = StairsProject.shared;
  late StairResult _r = _project.design;
  int _tab = 0;

  StairInput get input => _project.input;
  StairResult get r => _r;

  void _set(StairInput next) {
    _project.set(next);
    setState(() => _r = _project.design);
  }

  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      title: 'Stairs',
      subtitle: 'OWN DESIGN',
      stateWord: 'CHECKS PASS',
      stateColor: MColors.blue500,
      tabs: const ['DESIGN', 'SPAN', 'STEEL', 'INPUTS'],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      actions: [
        // The sheet for the flight on the screen, from the same engine the
        // screen's numbers come from.
        ExportDxfButton(
          member: 'Stair ST1',
          project: null,
          build: (name, isDemo) async => dxfBytes(
            StairDxf(
              input: input,
              design: r,
              projectName: name,
              revision: 'A',
              date: DateTime.now(),
              isDemo: isDemo,
            ).build(),
          ),
        ),
      ],
      children: switch (_tab) {
        0 => _design(context),
        1 => _span(context),
        2 => _steel(context),
        _ => _inputs(context),
      },
    );
  }

  Widget _line(BuildContext context, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontSize: 11, color: context.palette.mutedDeep),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: context.palette.ink,
          ),
        ),
      ],
    ),
  );

  List<Widget> _design(BuildContext context) => [
    const SectionLabel('THE FLIGHT', trailing: 'ONE-WAY SOLID SLAB'),
    _line(
      context,
      'Angle of the flight',
      '${r.thetaDeg.toStringAsFixed(2)} deg',
    ),
    _line(
      context,
      'Inclined length over horizontal',
      r.inclinedFactor.toStringAsFixed(4),
    ),
    _line(context, 'Clear span Lc', '${r.clearSpanM.toStringAsFixed(3)} m'),
    _line(context, 'Effective span L', '${r.spanM.toStringAsFixed(3)} m'),
    _line(
      context,
      'Minimum thickness',
      '${r.minThicknessMm.toStringAsFixed(0)} mm',
    ),
    _line(context, 'Waist t', '${input.thicknessMm.toStringAsFixed(0)} mm'),
    const SectionLabel('LOADING', trailing: 'OWN ENGINE'),
    _line(
      context,
      'Self weight',
      '${r.selfWeightKnm2.toStringAsFixed(3)} kN/m2',
    ),
    _line(context, 'Total dead', '${r.deadKnm2.toStringAsFixed(3)} kN/m2'),
    _line(context, 'Factored wu', '${r.factoredKnm2.toStringAsFixed(3)} kN/m2'),
    _line(
      context,
      'Sagging moment',
      '${r.momentKnmPerM.toStringAsFixed(3)} kN.m/m',
    ),
    _line(
      context,
      'Coefficient route',
      r.coefficientRouteAllowed ? 'allowed' : 'use a continuous beam',
    ),
    const SizedBox(height: 10),
    Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.palette.review.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: context.palette.review.withValues(alpha: 0.35),
        ),
      ),
      child: Text(
        'The 2025 print has no design clause for stairs. His sheet designs the '
        'flight as a one-way solid slab under 6-2-1-1-1, 6-2-1-2 and 6-2-1-3, '
        'and this screen does the same. No clause is cited here that the sheet '
        'does not cite.',
        style: TextStyle(
          fontSize: 11,
          height: 1.45,
          color: context.palette.mutedDeep,
        ),
      ),
    ),
  ];

  List<Widget> _span(BuildContext context) => [
    const SectionLabel(
      'WHICH BRANCH GAVE THE SPAN',
      trailing: 'SHOWN, NOT ASSUMED',
    ),
    _line(context, 'Branch Lc + t', '${r.branchLcPlusT.toStringAsFixed(3)} m'),
    _line(
      context,
      'Branch 1.05 Lc',
      '${r.branchOneOhFiveLc.toStringAsFixed(3)} m',
    ),
    _line(
      context,
      'Cap at the centreline spacing',
      '${r.capM.toStringAsFixed(3)} m',
    ),
    _line(context, 'Governing', switch (r.branch) {
      StairSpanBranch.lcPlusT => 'Lc + t',
      StairSpanBranch.oneOhFiveLc => '1.05 Lc',
      StairSpanBranch.cap => 'the cap',
    }),
    _line(context, 'Effective span used', '${r.spanM.toStringAsFixed(3)} m'),
    _line(
      context,
      'Minimum thickness from the span',
      '${r.minThicknessFromSpanMm.toStringAsFixed(0)} mm',
    ),
    _line(
      context,
      'Absolute minimum for this loading',
      '${r.minThicknessAbsoluteMm.toStringAsFixed(0)} mm',
    ),
  ];

  List<Widget> _steel(BuildContext context) => [
    const SectionLabel('REINFORCEMENT', trailing: 'PER METRE'),
    _line(context, 'd', '${r.effectiveDepthMm.toStringAsFixed(0)} mm'),
    _line(context, 'As required', '${r.asRequired.toStringAsFixed(0)} mm2/m'),
    _line(context, 'As minimum', '${r.asMin.toStringAsFixed(0)} mm2/m'),
    _line(context, 'As adopted', '${r.asProvided.toStringAsFixed(0)} mm2/m'),
    _line(context, 'Spacing', '${r.spacingMm.toStringAsFixed(0)} mm'),
    _line(context, 'Top mesh', '${r.topMesh.toStringAsFixed(0)} mm2/m'),
    _line(
      context,
      'Distribution',
      '${r.distribution.toStringAsFixed(0)} mm2/m',
    ),
    _line(
      context,
      'Bottom over the supports',
      '${r.bottomAtSupports.toStringAsFixed(0)} mm2/m',
    ),
  ];

  Widget _numField(
    BuildContext context,
    String label,
    double value,
    ValueChanged<double> onSet,
    String unit,
  ) {
    final text = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toString();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 11, color: context.palette.mutedDeep),
            ),
          ),
          SizedBox(
            width: 92,
            child: TextFormField(
              initialValue: text,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 12,
                color: context.palette.ink,
              ),
              decoration: InputDecoration(
                isDense: true,
                labelStyle: TextStyle(
                  fontSize: 9,
                  color: context.palette.muted,
                ),
              ),
              // His keyboard is Arabic: the field reads Arabic-Indic digits as
              // numbers through the app's one parser.
              onChanged: (v) => onSet(parseNumber(v) ?? value),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            unit,
            style: TextStyle(fontSize: 10, color: context.palette.muted),
          ),
        ],
      ),
    );
  }

  List<Widget> _inputs(BuildContext context) => [
    const SectionLabel('THE FLIGHT HE ENTERS', trailing: 'HIS NUMBERS'),
    _numField(
      context,
      'Going',
      input.goingMm,
      (v) => _set(input.copyWith(goingMm: v)),
      'mm',
    ),
    _numField(
      context,
      'Riser',
      input.riserMm,
      (v) => _set(input.copyWith(riserMm: v)),
      'mm',
    ),
    _numField(
      context,
      'Waist thickness',
      input.thicknessMm,
      (v) => _set(input.copyWith(thicknessMm: v)),
      'mm',
    ),
    _numField(
      context,
      'Bearing at each end',
      input.bearingMm,
      (v) => _set(input.copyWith(bearingMm: v)),
      'mm',
    ),
    _numField(
      context,
      'Centreline spacing',
      input.centrelineMm,
      (v) => _set(input.copyWith(centrelineMm: v)),
      'mm',
    ),
    _numField(
      context,
      'Finishes',
      input.finishesKnm2,
      (v) => _set(input.copyWith(finishesKnm2: v)),
      'kN/m2',
    ),
    _numField(
      context,
      'Live load',
      input.liveKnm2,
      (v) => _set(input.copyWith(liveKnm2: v)),
      'kN/m2',
    ),
    _numField(
      context,
      'fcu',
      input.fcu,
      (v) => _set(input.copyWith(fcu: v)),
      'N/mm2',
    ),
    _numField(
      context,
      'fy',
      input.fy,
      (v) => _set(input.copyWith(fy: v)),
      'N/mm2',
    ),
    _numField(
      context,
      'Bar diameter',
      input.barMm,
      (v) => _set(input.copyWith(barMm: v)),
      'mm',
    ),
    _numField(
      context,
      'Cover',
      input.coverMm,
      (v) => _set(input.copyWith(coverMm: v)),
      'mm',
    ),
  ];
}
