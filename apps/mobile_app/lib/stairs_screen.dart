import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'design/sheet_scaffold.dart';
import 'dxf/dxf_document.dart';
import 'dxf/dxf_export_button.dart';
import 'dxf/stair_dxf.dart';
import 'design/stair_view.dart';
import 'design/tokens.dart';
import 'design/usage_guide.dart';
import 'guide_steps.dart';
import 'l10n.dart';
import 'number_input.dart';
import 'report/export_button.dart';
import 'report/stair_pdf.dart';
import 'stair_detailing.dart';
import 'stair_engine.dart';
import 'stair_space.dart';
import 'stairs_project.dart';
import 'stairs_guide.dart';

// ---- stairs ---------------------------------------------------------------
// The stair, built the way a stair is actually built: from the space it has to
// live in, to the riser and the going, to the flight as a one-way slab, to the
// bars that are cut and bent and the four views a site reads.
//
// Two things this screen refuses to do. It will not print a stair that the
// space cannot hold: the limits are refusals, and a refusal names the limit and
// the number it failed on. And it will not print a number without saying where
// the number came from: every rule on the screen carries either a code clause
// or the word practice.
class StairsScreen extends StatefulWidget {
  const StairsScreen({super.key});

  @override
  State<StairsScreen> createState() => _StairsScreenState();
}

class _StairsScreenState extends State<StairsScreen> {
  final StairsProject _project = StairsProject.shared;
  int _tab = 0;

  StairSpaceResult get layout => _project.layout;
  StairDetail get detail => _project.detail;
  StairInput get base => _project.base;
  StairSpaceInput get space => _project.space;

  void _setSpace(StairSpaceInput next) {
    setState(() => _project.setSpace(next));
    AppState.instance.saveStairs();
  }

  void _setBase(StairInput next) {
    setState(() => _project.setBase(next));
    AppState.instance.saveStairs();
  }

  @override
  Widget build(BuildContext context) {
    // The stair is designed to the cover the cover module decides, so the
    // covers are read before the design is: the screen and the sheet then print
    // the same number for the same reason.
    _project.covers = coverInputsFromAppState();
    // The landing's support width comes from the project's beams, so the check
    // judges a width the model actually has.
    _project.modelBeamWidthMm = AppState.instance.model.beamWidthM * 1000;
    // The project's own grades, before the design is read: a stair is not
    // designed on the engine's 25 MPa, and a project without a grade gets the
    // refusal below instead of a flight.
    final materials = materialsFromAppState();
    _project.applyProjectMaterials(fcu: materials.fcu, fy: materials.fy);
    final l = layout;
    return SheetScaffold(
      title: 'Stairs',
      subtitle: 'ONE-WAY SLAB',
      // A stair with no design is not a stair that passed: the space may fit
      // and the flight still not exist, because the project has not entered the
      // grade. The word at the top says which of the three it is.
      stateWord: !l.fits
          ? 'DOES NOT FIT'
          : (detail.refused
                ? 'NOT DESIGNED'
                : (detail.passes ? tr('CHECKS PASS') : tr('REVIEW'))),
      stateColor: !l.fits
          ? MColors.fail
          : (detail.refused
                ? MColors.fail
                : (detail.passes ? MColors.pass : MColors.review)),
      tabs: const ['SPACE', 'DESIGN', 'STEEL', 'DRAWINGS', 'INPUTS', 'GUIDE'],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      actions: [
        // The guide, as a button in the header: as a row above the answer it
        // pushed the answer 47 px down, and this screen's own test holds the
        // answer close behind the claim.
        UsageGuideButton(guide: stairsGuide),
        // The sheet for the flight on the screen, from the same engine the
        // screen's numbers come from. A stair the space refused has no flight
        // to export, so the button is not offered rather than crashing when it
        // is pressed.
        if (l.fits && !detail.refused)
          ExportDxfButton(
            member: 'Stair ST1',
            project: null,
            build: (name, isDemo) async => dxfBytes(
              StairDxf(
                input: base,
                design: _project.design,
                projectName: name,
                revision: 'A',
                date: DateTime.now(),
                isDemo: isDemo,
              ).build(),
            ),
          ),
      ],
      footer: null,
      children: switch (_tab) {
        0 => _spaceTab(context),
        // The guide is the rules behind the numbers, not this stair's numbers,
        // so it is offered whatever state the stair is in: a reader who cannot
        // design yet can still read why.
        5 => _guideTab(context),
        // DESIGN, STEEL and DRAWINGS are all built from a detailed flight. A
        // stair the space refused has none, so those three print the refusal
        // with its number instead of a schedule for a stair that is not there.
        _ when !l.fits => _refusedTab(context),
        // The space fits and the materials do not: the tabs that read the
        // design say which value is missing and where it is entered, rather
        // than a flight designed on a grade nobody entered.
        _ when detail.refused => _noMaterialsTab(context),
        1 => _designTab(context),
        2 => _steelTab(context),
        3 => _drawingsTab(context),
        _ => _inputsTab(context),
      },
    );
  }

  /// Whether the standing caveat is open. Closed by default: the claim is on
  /// the line, the reasoning is behind it.
  bool _caveatOpen = false;

  /// The caveat that has to be read before the numbers, on one line.
  ///
  /// The sentence under it is the one this sheet has always printed first, and
  /// it stays first: what changed is that the claim is the row and the
  /// explanation is behind the row. At 1.5 text on a 360 dp phone the paragraph
  /// was six lines, which put 'THE ANSWER' at 290 px and the first number under
  /// it - a warning that pushes the answer off the screen is a warning the
  /// reader scrolls past.
  Widget _caveatRow(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => setState(() => _caveatOpen = !_caveatOpen),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: p.fill.withValues(alpha: 0.12)),
              color: p.fill.withValues(alpha: 0.03),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 15, color: p.review),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tr(
                      'Not a code check: the 2025 print has no design clause for stairs',
                    ),
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['NotoSansArabic'],
                      fontSize: 11.5,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                    ),
                  ),
                ),
                Icon(
                  _caveatOpen ? Icons.expand_less : Icons.expand_more,
                  size: 18,
                  color: p.muted,
                ),
              ],
            ),
          ),
        ),
        if (_caveatOpen) ...[
          const SizedBox(height: 6),
          _note(
            context,
            tr(
              'THE 2025 PRINT HAS NO DESIGN CLAUSE FOR STAIRS. The flight is designed '
              'as a one-way solid slab under 6-2-1-1-1, 6-2-1-2 and 6-2-1-3. Nothing '
              'here is a code check for a stair, and no clause is cited that those '
              'slab clauses do not say.',
            ),
          ),
        ],
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // A REFUSED STAIR — the number the opening has to reach, on every tab that
  // would otherwise draw one.
  // ---------------------------------------------------------------------------
  List<Widget> _refusedTab(BuildContext context) {
    final l = layout;
    return [
      const SectionLabel('NO STAIR TO DRAW', trailing: 'REFUSED, NOT HIDDEN'),
      const SizedBox(height: 6),
      _verdictCard(context, l),
      const SizedBox(height: 10),
      _note(
        context,
        tr(
          'The other tabs are empty because there is no stair: the space '
          'refused this one, and a schedule drawn for it would be a schedule '
          'for a stair the opening cannot hold. Change the opening or the '
          'floor height and the tabs fill in.',
        ),
      ),
    ];
  }

  /// A stair the project's materials refused: named, and where to enter them.
  List<Widget> _noMaterialsTab(BuildContext context) {
    return [
      const SectionLabel(
        'NO STAIR IS DESIGNED',
        trailing: 'A VALUE IS MISSING',
      ),
      const SizedBox(height: 6),
      _note(context, detail.refusal ?? ''),
      const SizedBox(height: 10),
      _note(
        context,
        tr(
          'The concrete grade is the project\'s, entered once and read by every '
          'element: it is on the slab screen with f_y. The cover is the cover '
          'module\'s, on the inputs screen. Enter the grade and the flight is '
          'designed; nothing here is designed on a default.',
        ),
      ),
    ];
  }

  // ---------------------------------------------------------------------------
  // SPACE — the verdict first, then the limits it was judged against.
  // ---------------------------------------------------------------------------
  List<Widget> _spaceTab(BuildContext context) {
    final l = layout;
    return [
      // The first thing on the screen, before any number: this edition has no
      // design clause for a stair. A reader who starts at the numbers is a
      // reader who may quote them as code-compliant. The claim is the one line;
      // the sentence that explains it is one tap away, because at 1.5 text the
      // paragraph ran to six lines and pushed the answer down the screen.
      _caveatRow(context),
      const SizedBox(height: 6),
      const SectionLabel('THE ANSWER', trailing: 'ONE COMPUTED STAIR'),
      _verdictCard(context, l),
      // Why there is no flight, where the word is. The sentence was on the
      // DESIGN tab, so a reader standing on SPACE saw NOT DESIGNED and had to
      // guess which tab explained it - and the refusal that names the missing
      // input is the whole point of refusing.
      if (detail.refused) ...[
        const SizedBox(height: 8),
        _note(context, detail.refusal ?? ''),
        const SizedBox(height: 4),
        _note(
          context,
          tr(
            'The concrete grade is the project\'s, entered once and read by '
            'every element: it is on the slab screen with f_y. Enter it and the '
            'flight is designed; nothing here is designed on a default.',
          ),
        ),
      ],
      const SizedBox(height: 14),
      const SectionLabel('WHAT IT IS', trailing: 'FROM THE SPACE'),
      SheetValue(
        label: 'Riser',
        value: l.riserMm.toStringAsFixed(0),
        unit: 'mm',
        source: 'from the storey height, under the code maximum',
        state: l.riserMm <= StairRules.riserMax.value ? 'OK' : 'OVER',
        stateColor: l.riserMm <= StairRules.riserMax.value
            ? MColors.pass
            : MColors.fail,
      ),
      SheetValue(
        label: 'Going',
        value: l.treadMm.toStringAsFixed(0),
        unit: 'mm',
        source: 'from the riser through 2R + T',
        state: l.treadMm >= StairRules.treadMin.value ? 'OK' : 'UNDER',
        stateColor: l.treadMm >= StairRules.treadMin.value
            ? MColors.pass
            : MColors.fail,
      ),
      SheetValue(
        label: '2R + T',
        value: l.comfortMm.toStringAsFixed(0),
        unit: 'mm',
        source: 'practice, band 600 to 640',
        state: l.comfortMm >= 600 && l.comfortMm <= 640 ? 'IN BAND' : 'OUT',
        stateColor: l.comfortMm >= 600 && l.comfortMm <= 640
            ? MColors.pass
            : MColors.fail,
      ),
      SheetValue(
        label: 'Risers',
        value: '${l.totalRisers}',
        source: l.risersPerFlight.isEmpty
            ? 'not arranged'
            : trf('flight by flight: {0}', [l.risersPerFlight.join(' + ')]),
      ),
      SheetValue(
        label: 'Slope',
        value: l.slopeDeg.toStringAsFixed(1),
        unit: 'deg',
        source: 'from the riser and the going',
      ),
      SheetValue(
        label: 'Half landing',
        value: l.midLandingMm == 0
            ? '—'
            : (l.midLandingMm / 1000).toStringAsFixed(2),
        unit: l.midLandingMm == 0 ? '' : 'm',
        source: 'four goings, art. 100',
      ),
      SheetValue(
        label: 'Clear height over the flight',
        value: l.headroomMm.toStringAsFixed(0),
        unit: 'mm',
        source: 'the storey less what hangs over it',
        state: l.headroomMm >= StairRules.headroomMin.value ? 'OK' : 'LOW',
        stateColor: l.headroomMm >= StairRules.headroomMin.value
            ? MColors.pass
            : MColors.fail,
      ),
      SheetValue(
        label: 'Stair width',
        value: l.widthMm.toStringAsFixed(0),
        unit: 'mm',
        source: trf('art. 100 at {0} units on the floor', [
          '${space.unitsPerFloor}',
        ]),
      ),
      const SizedBox(height: 14),
      const SectionLabel(
        'THE LIMITS IT WAS JUDGED BY',
        trailing: 'WITH SOURCES',
      ),
      _ruleRow(context, 'Riser, maximum', StairRules.riserMax),
      _ruleRow(context, 'Going, minimum', StairRules.treadMin),
      _ruleRow(context, 'Risers in a row', StairRules.risersPerFlightMax),
      _ruleRow(context, 'Landing, in goings', StairRules.landingTreadsMin),
      _ruleRow(context, 'Clear height', StairRules.headroomMin),
      _ruleRow(
        context,
        'Width, up to four units',
        StairRules.widthMinUpToFourUnits,
      ),
      _ruleRow(
        context,
        'Width, over four units',
        StairRules.widthMinOverFourUnits,
      ),
      _ruleRow(context, 'Comfort 2R + T, low', StairRules.comfortMin),
      _ruleRow(context, 'Comfort 2R + T, high', StairRules.comfortMax),
      _ruleRow(context, 'Going, maximum', StairRules.treadMax),
      const SizedBox(height: 10),
      _note(
        context,
        tr(
          'Where the numbers come from: the executive regulations of the '
          'Egyptian unified building law 119/2008, article 100, read from a '
          'free published copy of the regulation, not from an official print. '
          'The numbers agree with what engineers work to; formal verification '
          'needs the paper edition. They are building regulations, not a design '
          'code: the design clauses are ECP 203 below, and the two are kept '
          'apart on this screen and on the sheet.',
        ),
      ),
      _note(
        context,
        tr(
          'The building code is the executive regulations of the Egyptian '
          'unified building law 119/2008, article 100: the going not less than '
          '270 mm, the riser not more than 170 mm, not more than 14 risers '
          'before a landing of at least four goings, 2.10 m of clear height '
          'over any step, and the stair width by the number of units on the '
          'floor. The comfort relation 2R + T is practice: no clause of the '
          'code states it, and it is labelled practice wherever it is printed.',
        ),
      ),
    ];
  }

  Widget _verdictCard(BuildContext context, StairSpaceResult l) {
    final good = l.fits;
    final tone = good ? MColors.pass : MColors.fail;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tone.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr(l.verdict),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 13,
              height: 1.5,
              fontWeight: FontWeight.w700,
              color: context.palette.ink,
            ),
          ),
          if (l.refusals.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final r in l.refusals)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  '${tr(r.message)}\n${tr(r.rule.citation)}',
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['NotoSansArabic'],
                    fontSize: 11,
                    height: 1.45,
                    color: tone,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _ruleRow(BuildContext context, String label, StairRule rule) {
    final isCode = rule.source == StairRuleSource.code;
    // The building code and ECP 203 are two different references, and a reader
    // has to tell them apart at a glance: the building code sets the geometry
    // and 203 does not. So the building-code citation is amber, on its own line,
    // and named in full.
    final isBuildingCode = rule.citation.contains('119/2008');
    final sourceColor = isBuildingCode
        ? MColors.review
        : (isCode ? context.palette.inkSoft : context.palette.muted);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(label),
                  style: TextStyle(fontSize: 11, color: context.palette.ink),
                ),
                Text(
                  isBuildingCode
                      ? '${tr(rule.citation)} · ${tr('building code')}'
                      : '${tr(rule.citation)} · '
                            '${isCode ? tr('code') : tr('practice')}',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: isBuildingCode
                        ? FontWeight.w700
                        : FontWeight.w400,
                    color: sourceColor,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${rule.value.toStringAsFixed(0)} ${tr(rule.unit)}',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: context.palette.ink,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // DESIGN — the flight as a one-way slab, the way the sheet designs it.
  // ---------------------------------------------------------------------------
  List<Widget> _designTab(BuildContext context) {
    final d = detail;
    final worst = d.flights.reduce((a, b) => a.spanMm >= b.spanMm ? a : b);
    final r = worst.design;
    return [
      const SectionLabel(
        'EVERY FLIGHT ON ITS OWN',
        trailing: 'NOT ONE FOR ALL',
      ),
      for (final f in d.flights) _flightRow(context, f),
      SheetValue(
        label: 'Load the heaviest flight puts on the beam',
        value: d.beamLoadKnm.toStringAsFixed(1),
        unit: 'kN/m',
        source:
            'half the factored load over the flight span, per metre of beam',
      ),
      if (d.landingBeamDesign != null) ...[
        SheetValue(
          label: 'Landing beam, designed',
          value: d.landingBeamDesign!.asMm2.toStringAsFixed(0),
          unit: 'mm2',
          source: trf('{0}, load {1} kN/m, moment {2} kN.m, stirrups '
              'phi8@{3} — the beam engine, not a guess', [
            d.landingBeamDesign!.section,
            d.landingBeamDesign!.loadKnm.toStringAsFixed(1),
            d.landingBeamDesign!.momentKnm.toStringAsFixed(1),
            '${d.landingBeamDesign!.stirrupSpacingMm.round()}',
          ]),
          state: d.landingBeamDesign!.passes ? 'OK' : 'CHECK',
          stateColor: d.landingBeamDesign!.passes ? MColors.pass : MColors.fail,
        ),
      ],
      _coverRow(context),
      const SizedBox(height: 12),
      const SectionLabel('THE FLIGHT', trailing: 'ONE-WAY SOLID SLAB'),
      SheetValue(
        label: 'Clear span',
        value: worst.spanMm.toStringAsFixed(0),
        unit: 'mm',
        source: trf('goings × going, flight {0}', ['${worst.index}']),
      ),
      SheetValue(
        label: 'Effective span',
        value: (r.spanM * 1000).toStringAsFixed(0),
        unit: 'mm',
        source: switch (r.branch) {
          StairSpanBranch.lcPlusT => 'Lc + t, 6-2-1-1-1 p.6-3',
          StairSpanBranch.oneOhFiveLc => '1.05 Lc, 6-2-1-1-1 p.6-3',
          StairSpanBranch.cap => 'capped at the centreline, 6-2-1-1-1 p.6-3',
        },
      ),
      SheetValue(
        label: 'Minimum thickness',
        value: r.minThicknessMm.toStringAsFixed(0),
        unit: 'mm',
        // The engine names the clause, so the screen and the sheet cannot
        // print two different ones for the same waist.
        source: r.minThicknessBasis,
      ),
      SheetValue(
        label: 'Waist adopted',
        value: worst.thicknessMm.toStringAsFixed(0),
        unit: 'mm',
        source: worst.thicknessRaisedFromMm == null
            ? 'his input'
            : 'auto: raised from '
                  '${worst.thicknessRaisedFromMm!.toStringAsFixed(0)} mm by the '
                  'minimum',
      ),
      // The check, from the engine's own verdict. The screen used to compare the
      // entered number against the minimum itself, so the engine's check had no
      // reader and the two could disagree about the same waist.
      // A member's verdict is one word, and it lives in the state column: the
      // value carries the comparison, the state carries سليم or راسب. «ناجح» is
      // a test result, not a member state, and two words for one verdict on one
      // line is how a column of states stops being scannable.
      SheetValue(
        label: 'Thickness check',
        // Isolated: '150 ≥ 84 mm' inside an Arabic line comes back as
        // 'mm 84 ≥ 150' without it, and the comparison reads backwards.
        value: sym(
          '${r.thicknessMm.round()} ${r.thicknessPasses ? '≥' : '<'} '
          '${r.minThicknessMm.round()} mm',
        ),
        unit: '',
        source: r.thicknessVerdict,
        state: r.thicknessPasses ? 'OK' : 'FAIL',
        stateColor: r.thicknessPasses ? MColors.pass : MColors.fail,
      ),
      SheetValue(
        label: 'Self weight',
        value: r.selfWeightKnm2.toStringAsFixed(2),
        unit: 'kN/m2',
        source: '24 kN/m3 on the inclined waist plus half a rise',
      ),
      SheetValue(
        label: 'Total dead',
        value: r.deadKnm2.toStringAsFixed(2),
        unit: 'kN/m2',
        source: 'self weight plus the finishes',
      ),
      SheetValue(
        label: 'Factored load',
        value: r.factoredKnm2.toStringAsFixed(2),
        unit: 'kN/m2',
        source: '1.4 D + 1.6 L',
      ),
      SheetValue(
        label: 'Sagging moment',
        value: r.momentKnmPerM.toStringAsFixed(2),
        unit: 'kN.m/m',
        source: base.restraint == StairRestraint.cantilever
            ? 'wu Lc2 / 2 at the support, reference p.27: practice, not a code '
                  'clause'
            : 'wu L2 / 8, 6-2-1-2-1',
      ),
      // The section of a flight is cut normal to the slope, so the moment it
      // carries is M cos(theta). Both are shown: the strip moment is what the
      // load produces, the design moment is what the section is designed for.
      // The step-strip case: one going wide, one metre along the slope. It is
      // the same design as the per-metre one, but a bender counts bars per
      // step, so the sheet has to say it in that unit too.
      SheetValue(
        label: 'Steel per step',
        value: r.asPerStepMm2.toStringAsFixed(0),
        unit: tr('mm2/step'),
        source: trf(
          'S = going ({0} mm), 1.0 m = width; reference p.18-19',
          ['${(r.goingM * 1000).round()}'],
        ),
      ),
      SheetValue(
        label: 'Bars per step',
        value: '${r.barsPerStep}',
        unit: tr('bars / step'),
        source: 'per step, not the S1 count across the width',
      ),
      SheetValue(
        label: 'Design moment M cos theta',
        value: r.momentDesignKnmPerM.toStringAsFixed(2),
        unit: 'kN.m/m',
        source: 'accepted stair practice (ref. p.17); not a code clause',
      ),
      SheetValue(
        label: 'Effective depth d',
        value: r.effectiveDepthMm.toStringAsFixed(0),
        unit: 'mm',
        source: 't less the cover less half the bar',
      ),
      SheetValue(
        label: 'As required',
        value: r.asRequired.toStringAsFixed(0),
        unit: 'mm2/m',
        source: 'rectangular stress block, fcd = fcu/1.5',
      ),
      SheetValue(
        label: 'As minimum',
        value: r.asMinPerMetreMm2.toStringAsFixed(0),
        unit: 'mm2/m',
        source: '6-2-1-3 item 1',
      ),
      SheetValue(
        label: 'Self weight, the reference way',
        value: ((base.thicknessMm + 70) / 1000 * 24).toStringAsFixed(2),
        unit: 'kN/m2',
        source:
            't_av = t + 70: an approximation for a 140 mm going, not used here '
            '(it under-reads at 175)',
      ),
      const SizedBox(height: 12),
      _note(
        context,
        tr(
          'The live load is taken on the plan projection, as the code states '
          'it. The reference applies cos to the inclined surface, which is '
          '13.6 percent lower at 30 degrees; that is a different reading and it '
          'is not applied here.',
        ),
      ),
      _note(
        context,
        tr(
          'The 2025 print has no design clause for stairs. The flight is '
          'designed as a one-way solid slab under 6-2-1-1-1, 6-2-1-2 and '
          '6-2-1-3, which is what his own sheet does and what this screen '
          'does. No clause is cited here that the sheet does not cite.',
        ),
      ),
    ];
  }

  // ---------------------------------------------------------------------------
  // STEEL — the bars, and the checks that they can be built.
  // ---------------------------------------------------------------------------
  // GUIDE — the rules the numbers come from, one card per step, generated from
  // guide/stairs-guide.json. Read only: nothing on this tab feeds a design, and
  // a step with no engine behind it says so rather than showing a number.
  List<Widget> _guideTab(BuildContext context) => [
    const SectionLabel('THE RULES', trailing: 'FROM THE CLAUSES'),
    for (final s in stairGuideStepData()) ...[
      GuideStepCard(step: s),
      const SizedBox(height: 8),
    ],
  ];

  List<Widget> _steelTab(BuildContext context) {
    final d = detail;
    return [
      const SectionLabel('BAR MARKS', trailing: 'CUT AND BENT'),
      for (final m in d.marks) _markCard(context, m),
      const SizedBox(height: 12),
      const SectionLabel('CHECKS', trailing: 'EVERY ONE NAMED'),
      for (final c in d.checks)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                c.passes
                    ? (c.unverified ? Icons.help : Icons.check_circle)
                    : Icons.error,
                size: 15,
                color: c.passes
                    ? (c.unverified ? MColors.review : MColors.pass)
                    : MColors.fail,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            tr(c.name),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: context.palette.ink,
                            ),
                          ),
                        ),
                        // Every number carries one of the two tags, with no
                        // exception: a row a reader cannot classify is a row he
                        // has to take on trust.
                        Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: Text(
                            // The tag is a const on the enum, so it reaches the
                            // screen without ever passing the dictionary: the
                            // print site is where it becomes a key.
                            tr(c.tag.label),
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                              color: c.tag == StairTag.codeVerified
                                  ? MColors.pass
                                  : context.palette.muted,
                            ),
                          ),
                        ),
                        if (c.unverified)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: MColors.review.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              // The chip is a word on screen, so it follows the
                              // reader's language; it printed the English word
                              // alone in the Arabic sheet.
                              tr('REVIEW'),
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.w800,
                                color: MColors.review,
                              ),
                            ),
                          ),
                      ],
                    ),
                    Text(
                      '${tr(c.detail)}\n${tr(c.source)}',
                      style: TextStyle(
                        fontSize: 10,
                        height: 1.4,
                        color: context.palette.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      const SizedBox(height: 10),
      SheetValue(
        label: 'Steel in the stair',
        value: d.totalMassKg.toStringAsFixed(0),
        unit: 'kg',
        source: 'd squared over 162.2, the sheet own weight rule',
      ),
      SheetValue(
        label: 'Anchorage Ld',
        value: d.ldMm.toStringAsFixed(0),
        unit: 'mm',
        source: 'Eq 4-66, page 4-50, minimum on 4-51',
      ),
      SheetValue(
        label: 'Crank angle',
        value: d.crank.angleDeg.toStringAsFixed(1),
        unit: 'deg',
        source: 'the slope of the flight',
      ),
      SheetValue(
        label: 'Bend diameter',
        value: (d.crank.bendRadiusMm * 2).toStringAsFixed(0),
        unit: 'mm',
        source: 'printed 4-52: D = 6 phi for a high-grade bar up to 25 mm',
      ),
      const SizedBox(height: 10),
      for (final n in d.notes) _note(context, tr(n)),
    ];
  }

  Widget _flightRow(BuildContext context, StairFlight f) {
    final r = f.design;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: (f.isWorst ? MColors.blue500 : context.palette.muted)
                  .withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '${f.index}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: f.isWorst ? MColors.blue500 : context.palette.muted,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trf('{0} risers, span {1} mm, t {2} mm (needs {3})', [
                    '${f.risers}',
                    f.spanMm.toStringAsFixed(0),
                    f.thicknessMm.toStringAsFixed(0),
                    f.minimumThicknessMm.toStringAsFixed(0),
                  ]),
                  style: TextStyle(fontSize: 11, color: context.palette.ink),
                ),
                Text(
                  trf('As {0} mm2/m, spacing {1} mm, reaction {2} kN/m', [
                    r.asRequired.toStringAsFixed(0),
                    r.spacingMm.toStringAsFixed(0),
                    f.reactionKnm.toStringAsFixed(1),
                  ]),
                  style: TextStyle(fontSize: 10, color: context.palette.muted),
                ),
              ],
            ),
          ),
          if (f.isWorst)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: MColors.blue500.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                tr('GOVERNS'),
                style: TextStyle(
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                  color: MColors.blue500,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _markCard(BuildContext context, StairBarMark m) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.palette.ground.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.palette.grid),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                m.mark,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: context.palette.ink,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr(m.role),
                  style: TextStyle(
                    fontSize: 11,
                    color: context.palette.inkSoft,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  // The badge is the face the bar sits on, and a practice mark
                  // says so in its own colour: a nosing bar is not a clause's
                  // steel, and it must not read like one.
                  color: switch (m.position) {
                    'top' => MColors.review.withValues(alpha: 0.14),
                    'nosing' => MColors.muted.withValues(alpha: 0.18),
                    _ => MColors.blue500.withValues(alpha: 0.14),
                  },
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  tr(switch (m.position) {
                    'top' => 'TOP',
                    'nosing' => 'NOSING · PRACTICE',
                    _ => 'BOTTOM',
                  }),
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: switch (m.position) {
                      'top' => MColors.review,
                      'nosing' => context.palette.muted,
                      _ => MColors.blue500,
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              _kv(context, 'Bar', 'phi ${m.diameterMm.round()}'),
              _kv(context, 'Spacing', '${m.spacingMm.round()} mm'),
              _kv(context, 'Count', '${m.count}'),
              _kv(
                context,
                'Cut',
                m.lengthBreakdown == null
                    ? '${m.cutLengthMm.round()} mm'
                    // The breakdown is arithmetic - '2 x 9.4 + 2722 + 630' -
                    // and inside an Arabic line it comes back out of order, so
                    // the whole sum is one isolated Latin run.
                    : '${m.cutLengthMm.round()} mm = '
                          '${sym(m.lengthBreakdown!)}',
              ),
              _kv(
                context,
                'Area',
                m.areaPerMetre <= 0 ? '—' : '${m.areaPerMetre.round()} mm2/m',
              ),
              _kv(context, 'Mass', '${m.massKg.toStringAsFixed(1)} kg'),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            tr(m.source),
            style: TextStyle(
              fontSize: 9.5,
              height: 1.4,
              color: context.palette.muted,
            ),
          ),
        ],
      ),
    );
  }

  /// A label and its value, side by side while they fit.
  ///
  /// It was a Row, and a Row does not fit Arabic: «عرض الارتكاز عند البسطة» is
  /// half again the width of 'Support width at the landing', and at 360 dp the
  /// pair overflowed by a pixel and a bit. A Wrap puts the value under its
  /// label when the label needs the whole line, which is what the reader wants
  /// anyway.
  Widget _kv(BuildContext context, String k, String v) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(
        '${tr(k)} ',
        style: TextStyle(fontSize: 10, color: context.palette.muted),
      ),
      Text(
        v,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['NotoSansArabic'],
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: context.palette.ink,
        ),
      ),
    ],
  );

  /// The floor to floor against the storey the building is drawn with.
  ///
  /// Every other number on this stair comes from this one: the risers, their
  /// height, the levels, the run. A project that keeps an old floor to floor
  /// keeps every one of those wrong with it, and the drawing looks perfectly
  /// consistent while it is 300 mm short of the floor. So the two numbers are
  /// put side by side where the height is typed, and the difference is named.
  Widget _storeyAgainstRise(BuildContext context) {
    final storeyMm = AppState.instance.model.storeyHeightM * 1000;
    final s = detail.space;
    final rise = s.riseFromRisers;
    final diff = (rise - storeyMm).abs();
    final ok = diff <= 5;
    return SheetValue(
      label: 'The stair against the storey',
      value: (rise / 1000).toStringAsFixed(2),
      unit: tr('m rise'),
      state: ok ? 'OK' : 'REVIEW',
      stateColor: ok ? MColors.pass : MColors.review,
      source: ok
          ? trf('{0} risers of {1} mm make {2} m, which is the storey in the '
                'building', [
              '${s.risersTotal}',
              '${s.riserMm.round()}',
              (rise / 1000).toStringAsFixed(2),
            ])
          : trf('the height is what is wrong here, not the design: {0} risers '
                'of {1} mm make {2} m and the storey is {3} m, so the stair is '
                '{4} m {5}. Set floor to floor to {6} mm and the risers are '
                'counted again from the height', [
              '${s.risersTotal}',
              '${s.riserMm.round()}',
              (rise / 1000).toStringAsFixed(2),
              (storeyMm / 1000).toStringAsFixed(2),
              (diff / 1000).toStringAsFixed(2),
              rise < storeyMm
                  ? tr('short of the floor')
                  : tr('over the storey'),
              '${storeyMm.round()}',
            ]),
    );
  }

  /// The cover the stair is detailed with, from the cover module and not from
  /// a number typed here: fire and durability, the greater of the two, and the
  /// screen says which one governs.
  Widget _coverRow(BuildContext context) {
    final f = coverInputsFromAppState().slab;
    final governing = f.governingCoverMm;
    final fireText = f.fireApplies
        ? trf('fire {0} ({1}, {2} h, {3})', [
            f.fireMinimumMm.toStringAsFixed(0),
            tr(f.aggregate.label),
            '${f.fireHours.round()}',
            f.tableName,
          ])
        : tr('fire not transcribed');
    // The durability value is the one read off the exposure table for this
    // member. Until it is entered it says so; it is never filled in from the
    // class's printed range, which is a range and not a value.
    final durText = f.durabilitySet
        ? trf('durability {0} ({1})', [
            f.durabilityMinimumMm.toStringAsFixed(0),
            f.exposure?.label ?? tr('exposure not chosen'),
          ])
        : tr('durability not entered');
    final which = tr(f.durabilityGoverns ? 'durability' : 'fire');
    return SheetValue(
      label: 'Cover, from the cover module',
      value: governing.toStringAsFixed(0),
      unit: 'mm',
      state: governing > 0 ? 'OK' : 'CHECK',
      stateColor: governing > 0 ? MColors.pass : MColors.fail,
      source: governing > 0
          ? trf('{0} vs {1}. {2} governs', [fireText, durText, which])
          : trf('{0} vs {1}. No value is claimed', [fireText, durText]),
    );
  }

  /// How the flight is held: the one choice that changes where the steel goes.
  Widget _restraintRow(BuildContext context) {
    const labels = {
      StairRestraint.simplySupported: 'Simply supported',
      StairRestraint.continuousOneEnd: 'Held one end',
      StairRestraint.continuousBothEnds: 'Held both ends',
      StairRestraint.cantilever: 'Cantilever',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('How the flight is held'),
            style: TextStyle(fontSize: 11, color: context.palette.inkSoft),
          ),
          const SizedBox(height: 6),
          SegmentedButton<StairRestraint>(
            segments: [
              for (final e in labels.entries)
                ButtonSegment(value: e.key, label: Text(tr(e.value))),
            ],
            selected: {base.restraint},
            showSelectedIcon: false,
            onSelectionChanged: (v) =>
                _setBase(base.copyWith(restraint: v.first)),
          ),
          const SizedBox(height: 4),
          Text(
            tr(
              'A cantilever puts every main bar at the top face, over the beam '
              'it hangs from. The other three put them at the bottom with a '
              'crank at the kink.',
            ),
            style: TextStyle(
              fontSize: 9.5,
              height: 1.4,
              color: context.palette.muted,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // DRAWINGS — the four views, from one geometry.
  // ---------------------------------------------------------------------------
  List<Widget> _drawingsTab(BuildContext context) {
    final s = _project.sheets;
    return [
      const SectionLabel('FOUR VIEWS, ONE STAIR', trailing: 'A3 READABLE'),
      // The sheet prints 'typical floor' as the level line. The level on the
      // drawing the engineer holds is his own, so a sheet that repeated a
      // number it was never given would be inventing one.
      _note(
        context,
        tr(
          'The level line on this sheet reads "typical floor": the app has not '
          'been given the level this stair serves, so it does not print one. '
          'A level on your own S-09 is yours, and if it disagrees with the rise '
          'the sheet says so in a note instead of moving the number.',
        ),
      ),
      ExportPdfButton(
        member: 'Stair',
        project: AppState.instance.projectName,
        build: (name, isDemo) => StairPdfReport(
          lang: AppState.instance.documentLanguage,
          projectName: name,
          revision: 'A',
          date: DateTime.now(),
          detail: detail,
        ).build(),
      ),
      const SizedBox(height: 8),
      if (!s.directionsAgree)
        _note(
          context,
          tr(
            'The views disagree about the direction of travel, so this drawing is wrong.',
          ),
        ),
      for (final v in s.all) ...[
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 4),
          child: Text(
            tr(v.title),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: context.palette.ink,
            ),
          ),
        ),
        StairViewBox(view: v, height: 250),
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 10),
          child: Text(
            tr(v.note),
            style: TextStyle(
              fontSize: 9.5,
              height: 1.4,
              color: context.palette.muted,
            ),
          ),
        ),
      ],
      _note(
        context,
        tr(
          'The plan arrow, the side view slope and the elevation flights are '
          'drawn from one geometry, so the three cannot disagree: a test reads '
          'the direction out of all three and fails when they differ.',
        ),
      ),
    ];
  }

  // ---------------------------------------------------------------------------
  // INPUTS — the space first, because the space is what a stair starts from.
  // ---------------------------------------------------------------------------
  List<Widget> _inputsTab(BuildContext context) {
    return [
      const SectionLabel('THE SPACE IT IS BUILT IN', trailing: 'STARTS HERE'),
      if (AppState.instance.model.stairBayM != null) ...[
        _bayRow(context),
        const SizedBox(height: 6),
      ],
      _numField(
        context,
        'Opening length',
        space.openingLengthMm,
        (v) => _setSpace(space.copyWith(openingLengthMm: v)),
        'mm',
      ),
      _numField(
        context,
        'Opening width',
        space.openingWidthMm,
        (v) => _setSpace(space.copyWith(openingWidthMm: v)),
        'mm',
      ),
      _numField(
        context,
        'Floor to floor',
        space.floorHeightMm,
        (v) => _setSpace(space.copyWith(floorHeightMm: v)),
        'mm',
      ),
      _storeyAgainstRise(context),
      _numField(
        context,
        'Units on the floor',
        space.unitsPerFloor.toDouble(),
        (v) => _setSpace(space.copyWith(unitsPerFloor: v.round())),
        tr('no.'),
      ),
      _numField(
        context,
        'Stair width, 0 = code',
        space.stairWidthMm,
        (v) => _setSpace(space.copyWith(stairWidthMm: v)),
        'mm',
      ),
      const SectionLabel('THE FLIGHT', trailing: 'MATERIALS AND LOADS'),
      _restraintRow(context),
      if (base.restraint == StairRestraint.cantilever) ...[
        _numField(
          context,
          'Beam depth it hangs from',
          base.cantileverSupportMm ?? 0,
          (v) => _setBase(base.copyWith(cantileverSupportMm: v)),
          'mm',
        ),
        _note(
          context,
          tr(
            'A cantilever\'s whole moment arrives at the beam it hangs from, so '
            'that depth is what its top bars are anchored into. Take it from '
            'the beam in the model; 0 means the app does not know it, and the '
            'anchorage check then asks instead of guessing.',
          ),
        ),
      ],
      _numField(
        context,
        'Waist thickness',
        base.thicknessMm,
        (v) => _setBase(base.copyWith(thicknessMm: v)),
        'mm',
      ),
      _numField(
        context,
        'Bearing at each end',
        base.bearingMm,
        (v) => _setBase(base.copyWith(bearingMm: v)),
        'mm',
      ),
      _numField(
        context,
        'Support width at the landing',
        base.supportWidthMm ?? 0,
        (v) => _setBase(
          v <= 0
              ? base.copyWith(clearSupportWidth: true)
              : base.copyWith(supportWidthMm: v),
        ),
        'mm',
      ),
      _note(
        context,
        tr(
          'L_d is developed from the support face, so the bearing plus this '
          'width is the length the landing bars develop into. 0 means the '
          'project has not stated one and the anchorage check fails and names '
          'it. It comes from the beams in the model, not from a number in the '
          'code.',
        ),
      ),
      _numField(
        context,
        'Drop at the bottom landing',
        base.dropMm ?? 0,
        (v) => _setBase(
          v <= 0 ? base.copyWith(clearDrop: true) : base.copyWith(dropMm: v),
        ),
        'mm',
      ),
      _note(
        context,
        tr(
          'How far the first flight starts below the floor. 0 means no drop: '
          'the flight starts at floor level, and the screen says so in words '
          'rather than passing a zero as if it were measured. With a drop, the '
          'bottom bars turn down into it and their anchorage is vertical, '
          'measured from the face of the beam at the drop.',
        ),
      ),
      _numField(
        context,
        'Finishes',
        base.finishesKnm2,
        (v) => _setBase(base.copyWith(finishesKnm2: v)),
        'kN/m2',
      ),
      _numField(
        context,
        'Live load',
        base.liveKnm2,
        (v) => _setBase(base.copyWith(liveKnm2: v)),
        'kN/m2',
      ),
      _numField(
        context,
        'fcu',
        base.fcu ?? 0,
        (v) => _setBase(base.copyWith(fcu: v)),
        'N/mm2',
      ),
      _numField(
        context,
        'fy',
        base.fy!,
        (v) => _setBase(base.copyWith(fy: v)),
        'N/mm2',
      ),
      _numField(
        context,
        'Bar diameter',
        base.barMm,
        (v) => _setBase(base.copyWith(barMm: v)),
        'mm',
      ),
      _numField(
        context,
        'Cover',
        base.coverMm,
        (v) => _setBase(base.copyWith(coverMm: v)),
        'mm',
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                tr('Stair type'),
                style: TextStyle(
                  fontSize: 11,
                  color: context.palette.mutedDeep,
                ),
              ),
            ),
            SegmentedButton<StairType>(
              segments: [
                ButtonSegment(
                  value: StairType.waistSlab,
                  label: Text(
                    tr('Waist'),
                    style: const TextStyle(fontSize: 10),
                  ),
                ),
                ButtonSegment(
                  value: StairType.sawTooth,
                  label: Text(
                    tr('Saw-tooth'),
                    style: const TextStyle(fontSize: 10),
                  ),
                ),
              ],
              selected: {base.type},
              onSelectionChanged: (v) => _setBase(base.copyWith(type: v.first)),
            ),
          ],
        ),
      ),
      // The landing's support is a question the app has to ask: it cannot see
      // the building. Three answers, and the check reads the one chosen.
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('What does the landing sit on?'),
              style: TextStyle(fontSize: 11, color: context.palette.mutedDeep),
            ),
            const SizedBox(height: 6),
            SegmentedButton<LandingSupport>(
              segments: [
                ButtonSegment(
                  value: LandingSupport.beam,
                  label: Text(tr('Beam'), style: const TextStyle(fontSize: 10)),
                ),
                ButtonSegment(
                  value: LandingSupport.wall,
                  label: Text(tr('Wall'), style: const TextStyle(fontSize: 10)),
                ),
                ButtonSegment(
                  value: LandingSupport.slabOnly,
                  label: Text(
                    tr('Slab alone'),
                    style: const TextStyle(fontSize: 10),
                  ),
                ),
              ],
              selected: {
                base.landingSupport == LandingSupport.notStated
                    ? LandingSupport.beam
                    : base.landingSupport,
              },
              emptySelectionAllowed: false,
              onSelectionChanged: (v) => _setBase(
                base.copyWith(
                  landingSupport: v.first,
                  landingBeam: v.first == LandingSupport.beam,
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      _note(
        context,
        tr(
          'The stair is laid out from the space, not from a waist typed first: '
          'change the opening or the storey height and the riser, the going, '
          'the flights and the landing all follow.',
        ),
      ),
    ];
  }

  // ---------------------------------------------------------------------------

  /// The bay he marked for the stair in the plan, and a button that puts its
  /// size into the opening. He marked the bay in the building, so the stair has
  /// to start from that bay and not from a number typed twice.
  Widget _bayRow(BuildContext context) {
    final bay = AppState.instance.model.stairBayM!;
    final lengthMm = (bay.$3 - bay.$1) * 1000;
    final widthMm = (bay.$4 - bay.$2) * 1000;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: MColors.blue500.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: MColors.blue500.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('The bay you marked in the plan'),
                  style: TextStyle(fontSize: 11, color: context.palette.ink),
                ),
                Text(
                  '${(lengthMm / 1000).toStringAsFixed(2)} × '
                  '${(widthMm / 1000).toStringAsFixed(2)} m',
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['NotoSansArabic'],
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: context.palette.ink,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => _setSpace(
              space.copyWith(
                openingLengthMm: lengthMm,
                openingWidthMm: widthMm,
              ),
            ),
            child: Text(tr('USE IT'), style: const TextStyle(fontSize: 11)),
          ),
        ],
      ),
    );
  }

  Widget _note(BuildContext context, String text) {
    // A note that starts with WARNING is not a note: it is something that can
    // cost the engineer on site, so it is set in the review colour on its own
    // band rather than in the grey the other sentences use.
    final warn = text.startsWith('WARNING');
    return Container(
      margin: const EdgeInsets.only(top: 6, bottom: 6),
      padding: warn
          ? const EdgeInsets.symmetric(horizontal: 10, vertical: 8)
          : EdgeInsets.zero,
      decoration: warn
          ? BoxDecoration(
              color: MColors.review.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: MColors.review.withValues(alpha: 0.35)),
            )
          : null,
      child: Text(
        text,
        style: TextStyle(
          fontSize: warn ? 10.5 : 10,
          height: 1.5,
          fontWeight: warn ? FontWeight.w700 : FontWeight.w400,
          color: warn ? MColors.review : context.palette.mutedDeep,
        ),
      ),
    );
  }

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
              tr(label),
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
              decoration: const InputDecoration(isDense: true),
              // His keyboard is Arabic: the field reads Arabic-Indic digits as
              // numbers through the app's one parser.
              onChanged: (v) => onSet(parseNumber(v) ?? value),
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 44,
            child: Text(
              unit,
              style: TextStyle(fontSize: 10, color: context.palette.muted),
            ),
          ),
        ],
      ),
    );
  }
}
