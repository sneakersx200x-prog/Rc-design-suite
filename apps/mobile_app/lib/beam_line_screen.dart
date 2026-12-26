import 'package:material_ui/material_ui.dart';

import 'bar_schedule.dart';
import 'influence/development_length.dart';
import 'bar_schedules.dart';
import 'design/bar_schedule_table.dart';
import 'beam_loads.dart';
import 'flange_width.dart';
import 'beam_notes.dart';
import 'beam_design.dart';
import 'crack_width.dart';
import 'beam_engine.dart';
import 'beam_verdict.dart';
import 'pending_clauses_mark.dart';
import 'building_model.dart';
import 'seismic_frame_geometry.dart';
import 'continuous_beam.dart';
import 'design/bar_shapes.dart';
import 'design/beam_drawings.dart';
import 'design/continuous_beam_diagrams.dart';
import 'design/element_status.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'torsion_engine.dart';
import 'torsion_input.dart';
import 'torsion_screen.dart';
import 'design/sheet_body_scaffold.dart';
import 'app_state.dart';
import 'l10n.dart';
import 'dxf/beam_dxf.dart';
import 'dxf/dxf_document.dart';
import 'dxf/dxf_export_button.dart';
import 'report/beam_pdf.dart';
import 'report/report_action.dart';

/// The line's verdict, in one vocabulary: the word the list screen shows and
/// the reason the check gave, side by side.
class BeamVerdictStrip extends StatelessWidget {
  const BeamVerdictStrip({super.key, required this.verdict});

  final BeamVerdictResult verdict;

  @override
  Widget build(BuildContext context) {
    final status = beamElementStatus(
      verdict.verdict,
      // Nothing computes a beam's deflection yet: see beamElementStatus.
      deflectionComputed: false,
    );
    final c = status.colour(context);
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.withValues(alpha: 0.45)),
      ),
      // The badge prints the status, not the verdict. The two disagreed: a beam
      // whose deflection was never computed got a PARTIAL colour around a chip
      // that said PASS, so a reader who reads the word and not the colour was
      // told the element was closed.
      child: Text(
        status.label(),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 10,
          letterSpacing: track(1.2),
          fontWeight: FontWeight.w700,
          color: c,
        ),
      ),
    );
    final reason = Text(
      verdict.reason,
      style: TextStyle(
        fontFamily: 'Manrope',
        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
        fontSize: 11,
        height: lineHeight(1.35),
        color: context.palette.muted,
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        // The word and its reason share a line while the reason has a line's
        // worth of room beside the word. On a narrow phone it does not: the
        // chip keeps its whole word, the reason keeps the rest, and the rest is
        // nothing - so the reason goes under the word instead of into a column
        // two letters wide.
        if (constraints.maxWidth >= 220) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              chip,
              const SizedBox(width: 10),
              Expanded(child: reason),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [chip, const SizedBox(height: 6), reason],
        );
      },
    );
  }
}

/// One tap and this beam line's sheet exists as a PDF, named after his project.
class _ReportButton extends StatefulWidget {
  const _ReportButton({
    required this.line,
    required this.lineDesign,
    required this.model,
  });

  final BeamLine line;
  final BeamLineDesign lineDesign;
  final BuildingModel model;

  @override
  State<_ReportButton> createState() => _ReportButtonState();
}

class _ReportButtonState extends State<_ReportButton> {
  bool _making = false;

  Future<void> _make() async {
    setState(() => _making = true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final project = AppState.instance.projectName;
    try {
      final name = project ?? 'Default model (demo)';
      final saved = await ReportAction.save(
        fileName: ReportAction.fileName('Beam ${widget.line.name}', name),
        build: () => BeamPdfReport(
          lang: AppState.instance.documentLanguage,
          projectName: name,
          revision: 'A',
          date: DateTime.now(),
          member: 'Beam ${widget.line.name}',
          inputs: widget.lineDesign.inputs,
          design: widget.lineDesign.design,
          review: widget.lineDesign.design.review,
          redistributionNote: widget.lineDesign.redistributionNote,
          redistributionFraction: widget.lineDesign.redistributionFraction,
          elasticMomentKNm: widget.lineDesign.elasticMomentKNm,
          elasticHoggingKNm: widget.lineDesign.elasticHoggingKNm,
          elasticSaggingKNm: widget.lineDesign.elasticSaggingKNm,
          calls: drawnBeamCalls(
            beamElementSchedules(
              widget.model,
              widget.line,
              widget.lineDesign,
              nominalMaxAggMm: projectAggregateMm(),
              torsion: torsionForLine(
                lineDesign: widget.lineDesign,
                line: widget.line,
                input: readBeamTorsion(
                  AppState.instance.project,
                  widget.line.name,
                ),
              ),
            ).first,
          ),
          isDemo: project == null,
        ).build(),
      );
      messenger?.showSnackBar(
        SnackBar(content: Text(trf('Saved: {0}', [saved.path]))),
      );
    } catch (e) {
      messenger?.showSnackBar(
        SnackBar(content: Text(trf('Could not make the file: {0}', ['$e']))),
      );
    } finally {
      if (mounted) setState(() => _making = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
        label: Text(tr('PDF report for this beam')),
        onPressed: _making ? null : _make,
      ),
    ),
  );
}

// One beam line, tapped from the model: its loading, its shear and its moment,
// solved by the app from the line's own spans and the load the model puts on
// it. The design moment is the continuity's, not wL^2/8.
class BeamLineScreen extends StatelessWidget {
  const BeamLineScreen({
    super.key,
    required this.line,
    required this.model,
    this.torsionKNm = 0,
    this.torsionType,
  });

  final BeamLine line;
  final BuildingModel model;

  /// The torsion this line carries, kN.m, and which kind it is. The type has no
  /// default: an unnamed type is refused by the design, never assumed. Both are
  /// zero/null until the line carries an eccentric load.
  final double torsionKNm;
  final TorsionType? torsionType;

  /// The torsion design for this line, from the same engine the beam row uses,
  /// with the materials the beam design pass used.
  /// The line's torsion as the project holds it, or null when nobody entered
  /// one. This is the value the design uses; the constructor's fields are the
  /// fallback for a screen built with a torque in hand (a report, a test).
  BeamTorsionInput? get torsionInput =>
      readBeamTorsion(AppState.instance.project, line.name);

  double get torsionKNmIn => torsionInput?.tKNm ?? torsionKNm;

  TorsionType? get torsionTypeIn => torsionInput?.type ?? torsionType;

  TorsionDesign? get torsionDesign {
    final d = design;
    if (torsionKNmIn <= 0 && torsionTypeIn == null) return null;
    return designTorsion(
      TorsionInputs(
        widthMm: d.widthMm,
        depthMm: d.depthMm,
        effectiveDepthMm: d.dBottomMm,
        coverMm: lineDesign.inputs.coverMm,
        stirrupMm: d.stirrupBarMm,
        fcu: lineDesign.inputs.fcu,
        fy: lineDesign.inputs.fy,
        fys: 240,
        torsionKNm: torsionKNmIn,
        regionLengthM: line.beams.first.spanM,
        shearStressMpa: d.qMPa,
        shearConcreteMpa: d.qcuMPa,
        type: torsionTypeIn,
        stirrupBarMm: d.stirrupBarMm,
        longBarMm: 16,
      ),
    );
  }

  /// The rows the torsion card prints, from lib/torsion_screen.dart, so the
  /// screen and the comparison report cannot drift apart.
  List<TorsionRow> get torsionRows {
    final t = torsionDesign;
    if (t == null) return const [];
    return torsionCardRows(t, widthMm: design.widthMm, depthMm: design.depthMm);
  }

  /// The flange width the positive steel is computed with: the bay the beam
  /// sits on. His workbook's AQ8 rule calls this an office rule rather than a
  /// code clause, and the screen repeats that.
  double get flangeWidthMm => flangeWidthMmFor(model, line);

  /// Both widths, so the screen can print the one the design uses beside the one
  /// the clause defines, instead of resolving the difference silently.
  ({
    double designMm,
    double beMm,
    String? review,
    String clause,
    FlangeSection section,
  })
  get flangeWidths => flangeWidthsFor(model, line);

  /// The line designed the way his sheet designs it: the panel reduction plus
  /// the wall and the beam's own weight, both factored, with the section chosen
  /// against that load.
  /// The line's design, or null while the project has no design load: this
  /// screen refuses to draw a beam on a number nobody entered, and the guard in
  /// [build] is what keeps the rest of the page from asking for it.
  BeamLineDesign? get _lineDesign => designBeamLineWithLoads(
    model,
    line,
    columnWidthM: model.columnSideM,
    // His fire period, not the app's two hours: a project set to one hour is
    // judged against one hour, and the verdict says the row is not transcribed
    // rather than passing it on a number he never entered.
    firePeriodHours: AppState.instance.beamFirePeriodHours,
    // cl 6-8-2-2-2: the frame the project says this beam is in. Not stated is
    // null, and then no critical-region spacing is claimed for the line.
    seismicBeam: AppState.instance.beamSeismic,
    // The torque this line carries, from the project. Before this, the screen
    // designed every line for a torsion of zero: the engine's torsion design
    // was never called on the beam path, and a beam with no torsion steel and
    // no torsion looks exactly like a beam that needs none.
    torsionKnm: torsionKNmIn,
    torsionType: torsionTypeIn,
    ductility: AppState.instance.frameDuctility,
  );

  BeamLineDesign get lineDesign => _lineDesign!;

  BeamDesign get design => lineDesign.design;

  /// The bottom layer as the engine lays it out, not as a bare count: the count,
  /// the diameter, and how many bars stand in a row across this web.
  ///
  /// Seven 12 mm bars do not stand in one row across a 250 mm web - the clear
  /// width inside the links is 176 mm and one row holds four - so the call is
  /// two rows, and the drawing and the table both read it from here. The link
  /// diameter is the design's own, because the links are what eat the width.
  BeamBarLayout get bottomLayout => beamBarLayout(
    requiredMm2: design.asPosMm2,
    widthMm: design.widthMm,
    coverMm: lineDesign.inputs.coverMm,
    stirrupMm: design.stirrupBarMm,
    sheetMm: hisBeamBottomMm,
  );

  BeamBarLayout get topLayout => beamBarLayout(
    requiredMm2: design.asNegMm2 > design.asMinMm2
        ? design.asNegMm2
        : design.asMinMm2,
    widthMm: design.widthMm,
    coverMm: lineDesign.inputs.coverMm,
    stirrupMm: design.stirrupBarMm,
    sheetMm: hisBeamTopMm,
  );

  /// A bar with the anchorage of cl. 4-2-5-3-a (p.4-54) added at each end that
  /// terminates: Ld from eqs [4-66] and [4-67] (p.4-50, p.4-51) plus 0.30 d,
  /// with the As(required)/As(provided) reduction of p.4-51 item z. No lap is
  /// added here: this beam is carried in one length, and a lap in a member in
  /// axial tension is not offered at all (p.4-58 item e).
  BarChoice _anchored(BarChoice b) {
    final r = developmentLengthMm(
      fcuMPa: lineDesign.inputs.fcu,
      fyMPa: lineDesign.inputs.fy,
      barDiaMm: b.diameterMm,
      beta: 0.75, // deformed bar, Table 4-8 p.4-53
    );
    if (r.ldMm == null) return b; // refused by the module, no guessed length
    var ldM = r.ldMm! / 1000;
    // The As(required)/As(provided) reduction of p.4-51 item z applies to an
    // anchorage and never to a lap: p.4-57 defines a lap as equal to Ld, so
    // discounting both would take the same credit twice for one bar.
    if (b.requiredMm2 > 0 && b.areaMm2 > b.requiredMm2) {
      ldM = ldM * (b.requiredMm2 / b.areaMm2);
    }
    return withAnchorage(b, ldM: ldM, dMm: design.dBottomMm);
  }

  /// The bars the design's areas become: bottom and top, one mark each, with
  /// the anchorage of cl. 4-2-5-3-a added at each end that terminates.
  List<BarChoice> get bars {
    final d = design;
    final span = line.beams.first.spanM;
    return [
      // His diameters only, the same two the schedule uses (Inputs C40, C41),
      // so the screen and the sheet cannot show different bars.
      _anchored(
        chooseBars(
          requiredMm2: d.asPosMm2,
          lengthM: span,
          position: 'bottom',
          mark: '${line.name}-B1',
          allowedMm: hisBeamBottomMm,
          maxBars: 12,
        ),
      ),
      _anchored(
        chooseBars(
          requiredMm2: d.asNegMm2 > d.asMinMm2 ? d.asNegMm2 : d.asMinMm2,
          lengthM: span,
          position: 'top over the support',
          mark: '${line.name}-T1',
          allowedMm: hisBeamTopMm,
          maxBars: 12,
        ),
      ),
      // The longitudinal torsion steel is its own mark: it is added to the
      // bending steel, not merged into it, and his workbook computes no such
      // item at all.
      if (torsionDesign?.steel != null)
        _anchored(
          chooseBars(
            requiredMm2: torsionDesign!.steel!.aslMm2,
            lengthM: span,
            position: 'torsion, around the perimeter',
            mark: '${line.name}-T2',
          ),
        ),
    ];
  }

  ContinuousBeamResult get result => lineDesign.result;

  /// Why this line is not designed, or null when it is. The engine's own
  /// sentence, not a second copy of it: the design carries the flange review,
  /// and the torsion refusal is the same sentence the engine builds.
  String? get reviewLine {
    final torsion = torsionReviewLine(
      torsionKnm: torsionKNmIn,
      torsion: torsionDesign,
    );
    final section = design.review;
    if (torsion == null) return section;
    // Both are said. The torsion refusal is about the links and the section's
    // own review is about the flange, and one does not answer the other.
    return section == null ? torsion : '$torsion\n$section';
  }

  @override
  Widget build(BuildContext context) {
    if (_lineDesign == null) {
      return SheetBodyScaffold(
        title: 'Beam ${line.name}',
        subtitle: tr('BEAM LINE / NOT DESIGNED'),
        // The chip in the body is this screen's own refusal; the bar carries
        // the same word.
        stateWord: ElementStatus.invalid.label(),
        stateColor: ElementStatus.invalid.colour(context),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The same word the other sheets use for a design that cannot
              // start: the page is not empty, it is refused, and the chip says
              // so before the sentence explains it.
              StateChip(
                word: ElementStatus.invalid.label(),
                color: ElementStatus.invalid.colour(context),
              ),
              const SizedBox(height: 10),
              Text(
                'This line is not designed: '
                '${beamLineRefusal(model, line) ?? "the loads are not entered"}.',
                style: TextStyle(color: context.palette.review, height: 1.5),
              ),
            ],
          ),
        ),
      );
    }
    final r = result;
    final d = design;
    final review = reviewLine;
    final spans = line.beams.map((b) => b.spanM.toStringAsFixed(1)).join(' + ');
    return SheetBodyScaffold(
      title: 'Beam ${line.name}',
      subtitle: 'BEAM LINE / $spans m',
      // The body's own list keeps its padding: this screen's rows are drawn to
      // its own measure, and the bar is the only thing that changes here.
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 28),
        children: [
          const _SeismicControl(),
          LayoutBuilder(
            builder: (context, constraints) {
              final report = _ReportButton(
                line: line,
                lineDesign: lineDesign,
                model: model,
              );
              final dxf = ExportDxfButton(
                member: 'Beam ${line.name}',
                project: AppState.instance.projectName,
                build: (name, isDemo) async => dxfBytes(
                  BeamDxf(
                    line: line,
                    design: lineDesign.design,
                    inputs: lineDesign.inputs,
                    calls: drawnBeamCalls(
                      beamElementSchedules(
                        model,
                        line,
                        lineDesign,
                        nominalMaxAggMm: projectAggregateMm(),
                      ).first,
                    ),
                    projectName: name,
                    revision: 'A',
                    date: DateTime.now(),
                    isDemo: isDemo,
                  ).build(),
                ),
              );
              // The two exports share a line while there is room for the
              // words beside the icon. On a phone narrow enough that there is
              // not, the report takes the whole width and the icon goes under
              // it: a label a couple of characters wide stands one word per
              // line in a circle, and that is not a button anybody can read.
              if (constraints.maxWidth >= 260) {
                return Row(
                  children: [
                    Expanded(child: report),
                    dxf,
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  report,
                  Align(alignment: AlignmentDirectional.centerEnd, child: dxf),
                ],
              );
            },
          ),
          Text(
            line.axis,
            style: const TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11,
              color: Color(0xFF8CA0B8),
            ),
          ),
          const SizedBox(height: 10),
          // The line's own verdict, from the same function the beams list uses.
          // A line that could not be designed must not open on a screen that
          // looks like it was, and a question the engineer has to answer is
          // said in the words of the check that asked it.
          BeamVerdictStrip(verdict: beamVerdictOf(lineDesign)),
          const SizedBox(height: 10),
          BeamDiagramCard(
            name: 'Beam ${line.name}',
            result: r,
            widthMm: d.widthMm > 0 ? d.widthMm : model.beamWidthM * 1000,
            depthMm: d.depthMm > 0 ? d.depthMm : model.beamDepthM * 1000,
            fireLine: d.fireLine,
            designShearKN: d.shearKN,
          ),
          const SizedBox(height: 10),
          // The section and the cage, from the rows this line's own schedule
          // chose: the same BarChoice list the bar table prints, so the picture
          // and the table cannot carry different bars.
          Container(
            height: 300,
            decoration: BoxDecoration(
              color: context.palette.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.palette.hairline),
            ),
            padding: const EdgeInsets.all(6),
            child: BeamSectionDrawing(
              widthMm: d.widthMm,
              depthMm: d.depthMm,
              coverMm: lineDesign.inputs.coverMm,
              stirrupDiaMm: d.stirrupBarMm,
              stirrupSpacingMm: d.stirrupSpacingMm,
              bottom: bottomLayout.counted ? bottomLayout : null,
              top: topLayout.counted ? topLayout : null,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: context.palette.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.palette.hairline),
            ),
            padding: const EdgeInsets.all(6),
            child: BeamCage3D(
              // One span, not the whole line: a cage is drawn for a span, and
              // the line's own length would print 15.00 m of stirrups for a
              // beam that is three spans of five.
              spanMm: line.beams.first.spanM * 1000,
              widthMm: d.widthMm,
              depthMm: d.depthMm,
              coverMm: lineDesign.inputs.coverMm,
              stirrupDiaMm: d.stirrupBarMm,
              stirrupSpacingMm: d.stirrupSpacingMm,
              bottom: bottomLayout.counted ? bottomLayout : null,
              top: topLayout.counted ? topLayout : null,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Load on this line: ${lineDesign.slabLoadKNm.toStringAsFixed(1)} kN/m from the panels, '
            'plus ${lineDesign.wallKNm.toStringAsFixed(1)} kN/m of wall and '
            '${lineDesign.selfWeightKNm.toStringAsFixed(1)} kN/m of the beam\'s own weight, both at 1.4, '
            'so ${lineDesign.designLoadKNm.toStringAsFixed(1)} kN/m. The panel share is his own reduction '
            '(Beams column P), not a textbook spread',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11,
              height: lineHeight(1.4),
              color: context.palette.muted,
            ),
          ),
          const SizedBox(height: 12),
          // His note on how the shear steel and the side steel are judged, in
          // his words and with its cell named: the sheet corrected it, and an
          // app that prints the old sentence quotes a sheet that no longer says
          // it.
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: EdgeInsets.zero,
            title: Text(
              tr('The shear and side-steel checks, as his sheet states them'),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: context.palette.muted,
              ),
            ),
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  kBeamShearNote,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 11,
                    height: lineHeight(1.45),
                    color: context.palette.muted,
                  ),
                ),
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  kBeamShearNoteSource,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 10,
                    letterSpacing: track(0.4),
                    color: context.palette.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '$spans m, continuous over ${line.beams.length + 1} supports',
            style: const TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11.5,
              color: Color(0xFF9FB2C7),
            ),
          ),
          const SizedBox(height: 16),
          // Above the results, not beside them: a row the engine could not
          // design must be read before the numbers under it, and the same
          // block the footing screen uses for its own refusal.
          if (review != null) ...[
            BeamReviewBlock(review: review),
            const SizedBox(height: 14),
          ],
          Text(
            tr('DESIGN'),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10,
              letterSpacing: track(2.0),
              fontWeight: FontWeight.w700,
              color: Color(0xFF8CA0B8),
            ),
          ),
          const SizedBox(height: 8),
          _line(
            context.palette,
            'Section',
            d.depthMm > 0
                ? '${d.widthMm.toStringAsFixed(0)} x ${d.depthMm.toStringAsFixed(0)} mm'
                : 'not sized',
          ),
          _line(
            context.palette,
            'Design moment',
            '${d.muKNm.toStringAsFixed(1)} kN.m against Mu,lim ${d.muLimKNm.toStringAsFixed(1)}',
          ),
          // The unfactored moment beside the factored one, and the crack check
          // that runs on it. Both numbers come from the same beam: the second
          // solve in beam_loads.dart carries the same spans with the loads
          // before the factors, so the two rows are the same structure twice,
          // not one scaled into the other.
          _line(
            context.palette,
            'Service moment',
            'M+ ${d.serviceMomentKNm.toStringAsFixed(1)} kN.m  ·  '
                'M- ${d.serviceHoggingKNm.toStringAsFixed(1)} kN.m, from the same '
                'spans with the loads before the factors. The section above is '
                'designed on the factored moments; the crack check runs on these',
          ),
          _line(
            context.palette,
            'Crack width',
            beamCrackRow(d, lineDesign.inputs),
          ),
          if (lineDesign.redistributionApplied) ...[
            _line(
              context.palette,
              'Redistribution',
              '${(lineDesign.redistributionFraction * 100).toStringAsFixed(1)} % on the '
                  'interior supports  ·  the design moment is the redistributed one: '
                  '${lineDesign.redistributedMomentKNm.toStringAsFixed(1)} kN.m, against '
                  '${lineDesign.elasticMomentKNm.toStringAsFixed(1)} kN.m before it '
                  '(${lineDesign.redistributedMomentKNm == lineDesign.elasticMomentKNm ? 'unchanged' : '${((lineDesign.redistributedMomentKNm - lineDesign.elasticMomentKNm) / lineDesign.elasticMomentKNm * 100).toStringAsFixed(1)} %'})',
            ),
            _line(
              context.palette,
              'Redistribution, hogging',
              '${lineDesign.redistributedHoggingKNm.toStringAsFixed(1)} kN.m after, '
                  '${lineDesign.elasticHoggingKNm.toStringAsFixed(1)} kN.m before',
            ),
            if (lineDesign.redistributionCappedBySection)
              _line(
                context.palette,
                'Why less than the ten percent',
                'the section\'s reinforcement ratio allows no more, so the '
                    'requested fraction was reduced to what it permits',
              ),
          ],
          // The moment this steel was sized for, and the one it was sized for
          // before the redistribution, on the same rule as the two support
          // rows above: a row that says "the elastic span moment" while
          // carrying the redistributed one is checked against the wrong number
          // by everyone who reads it.
          _line(
            context.palette,
            'Steel, sagging',
            '${d.asPosMm2.toStringAsFixed(0)} mm2 for M+ '
                '${d.saggingKNm.toStringAsFixed(1)} kN.m'
                '${lineDesign.redistributionApplied ? ', against ${lineDesign.elasticSaggingKNm.toStringAsFixed(1)} kN.m before it' : ', the elastic span moment'}'
                ', at d ${d.dBottomMm.toStringAsFixed(0)} mm',
          ),
          _line(
            context.palette,
            'Steel, hogging',
            d.asNegMm2 < d.asMinMm2
                ? '${d.asMinMm2.toStringAsFixed(0)} mm2, As,min governs, and the moment '
                      'requires ${d.asNegMm2.toStringAsFixed(0)} mm2 at d ${d.dTopMm.toStringAsFixed(0)} mm'
                : '${d.asNegMm2.toStringAsFixed(0)} mm2 for M- ${d.hoggingKNm.toStringAsFixed(1)} kN.m '
                      'at d ${d.dTopMm.toStringAsFixed(0)} mm',
          ),
          _line(
            context.palette,
            'As,min',
            '${d.asMinMm2.toStringAsFixed(0)} mm2',
          ),
          _line(
            context.palette,
            'Shear, depth',
            'd ${d.dBottomMm.toStringAsFixed(0)} mm at the bottom steel, which is '
                'the depth the shear is checked at; the top steel is at d ${d.dTopMm.toStringAsFixed(0)} mm',
          ),
          _line(
            context.palette,
            'Shear',
            '${d.shearKN.toStringAsFixed(0)} kN at the face of a '
                '${(d.columnWidthM * 1000).toStringAsFixed(0)} mm column  ·  ${d.shearLine}',
          ),
          // The critical section is a choice, not a detail: cl 6-3-1-6, p.6-37
          // puts it at the support face (item ٢) and only moves it to half the
          // effective depth where the reaction presses at the section (item ٣,
          // fig 6-22). This line takes the face and says so, because a design
          // that silently moves its own critical section is a different design.
          _line(
            context.palette,
            'Critical section, shear',
            'the support face, cl 6-3-1-6 (٢), p.6-37. The half-depth case in '
                'item (٣) - the reaction bearing at the section, fig 6-22 - is '
                'not applied here, and what it would change has not been '
                'computed.',
          ),
          _line(
            context.palette,
            'Torsion input',
            torsionInputLine(torsionInput),
          ),
          BeamTorsionField(lineName: line.name),
          _line(
            context.palette,
            'Lateral slenderness',
            markClauses(d.lateralLine),
          ),
          _line(
            context.palette,
            'Bearing at the support',
            markClauses(d.bearingLine),
          ),
          _line(
            context.palette,
            'Stirrups, design',
            review != null && review.contains('torsion')
                ? tr(
                    'not a design: the review above says why, and the spacing '
                    'this row would print is the minimum fallback',
                  )
                : d.stirrupLegs > 0
                ? '${d.stirrupLegs.toStringAsFixed(0)} legs T${d.stirrupBarMm.toStringAsFixed(0)} at '
                      '${d.stirrupSpacingMm.toStringAsFixed(0)} mm centres, sized for the shear above'
                : 'not sized',
          ),
          _line(
            context.palette,
            'Stirrups, minimum',
            d.stirrupMaxSpacingMm > 0
                ? (d.stirrupSpacingMm.round() == d.stirrupMaxSpacingMm.round()
                      ? 'the minimum is ${d.stirrupLegs.toStringAsFixed(0)} legs '
                            'T${d.stirrupBarMm.toStringAsFixed(0)} at '
                            '${d.stirrupMaxSpacingMm.toStringAsFixed(0)} mm and the design is the same, '
                            'so the minimum governs nothing here'
                      : '${d.stirrupLegs.toStringAsFixed(0)} legs T${d.stirrupBarMm.toStringAsFixed(0)} at '
                            '${d.stirrupMaxSpacingMm.toStringAsFixed(0)} mm centres is what the minimum shear '
                            'reinforcement would allow, and the design above is closer')
                : 'not sized',
          ),
          _line(
            context.palette,
            'Seismic frame geometry, cl 6-8-2-1 (ب), p.6-81',
            markClauses(
                  seismicFrameWidth(
                    beamWidthMm: d.widthMm,
                    beamDepthMm: d.depthMm,
                    // The model's own column side: the line does not carry its two
                    // end columns, and a per-column check needs them. The row says
                    // which dimension it used so the reader can see the bound.
                    columnWidthMm: model.columnSideM * 1000,
                    alongX: line.name.startsWith('X'),
                  ).note,
                ) +
                '\n' +
                markClauses(seismicFrameOffsetNotRepresented),
          ),
          _line(
            context.palette,
            'Seismic stirrups',
            markClauses(d.seismicLine),
          ),
          // One line per requirement the clause sets, each with the clause and
          // page it is printed on. The row that says a rule is a column rule
          // and does not apply to beams is printed too: a reader who knows the
          // number should see why it is not used here.
          for (final row
              in d.seismicStirrups?.table ?? const <SeismicStirrupRow>[])
            _line(
              context.palette,
              row.requirement,
              '${row.value}  ·  ${row.source}',
            ),
          _line(
            context.palette,
            'Headroom',
            '${d.headroomM.toStringAsFixed(2)} m clear under the soffit',
          ),
          _line(context.palette, 'Depth set by', d.governing),
          if (clauseFootnote(
                d.lateralLine + d.bearingLine + flangeWidths.clause,
              ) !=
              null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '* ${clauseFootnote(d.lateralLine + d.bearingLine + flangeWidths.clause)}',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 9.5,
                  color: context.palette.muted,
                ),
              ),
            ),
          _line(
            context.palette,
            'Against his sheet',
            'his X1 prints Q = 95.61 kN at the support; this beam takes '
                '${d.shearKN.toStringAsFixed(1)} kN at the face. The two differ, and no cause is claimed '
                'here: his frame is continuous into the columns and this one has pinned ends, but the size '
                'of that effect has not been computed',
          ),
          _line(
            context.palette,
            'T-beam flange, design',
            '${flangeWidths.designMm.toStringAsFixed(0)} mm, from his own '
                'AQ8 formula: the web plus half the least of the adjacent span, 16 hf and 0.2 alpha L, '
                'capped at 6 hf, alpha 1.0 single span, 0.8 end spans, 0.7 middle. The width is '
                'MIN(spacing, b + 2 k1 t_s, b + k2 L), the effective flange width of clause '
                '6-3-1-8, ${flangeWidths.section == FlangeSection.t ? '[6-27a] p 6-38: the least of the spacing, b plus 16 t_s and b plus L/5' : '[6-27b] p 6-39: an L section or a sloped flange, the least of the spacing, b plus 6 t_s and b plus L2/10'}. '
                'His row for this line prints 650, and his cell Beams!CK8 prints the same '
                'rule with the clause number mirrored. The positive steel is the only thing it '
                'is used for',
          ),
          _line(
            context.palette,
            'Flange, b_e check',
            '${flangeWidths.beMm.toStringAsFixed(0)} mm from '
                '${markClauses(flangeWidths.clause)}, '
                'printed beside the design width because they are two different quantities. An edge '
                'line has slab on one side only, so it is an L section and its limits are 6 ts and '
                'L2/10, not the T section\'s 16 ts and L2/5. The design uses the AQ8 width above; b_e '
                'is a check and nothing in his workbook reads it. '
                '${flangeWidths.designMm <= flangeWidths.beMm ? "The design width is the smaller of the two." : "The design width is LARGER than b_e here."}',
          ),
          if (torsionRows.isEmpty)
            _line(
              context.palette,
              'Torsion',
              'zero by this model\'s own loading: no load on the line is eccentric. '
                  'An eccentric load gives a moment here, and the moment is designed only once its '
                  'type is named',
            )
          else
            for (final r in torsionRows) _torsionRow(context.palette, r),
          _line(
            context.palette,
            'Deflection after finishes',
            'limit L/480 where the element is affected by deflection and '
                'L/240 where it is not; the limits are Eqs 4-78 and 4-79 and the quantity is Eq 4-80. '
                'The print gives two clauses the same number on this page, so the row cites the equations. '
                'His sheet marks this row as not yet checked, so this sheet claims no deflection '
                'number either: the row is stated with its equations and left open',
          ),
          SizedBox(height: 14),
          Text(
            tr('BARS'),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10,
              letterSpacing: track(2.0),
              fontWeight: FontWeight.w700,
              color: Color(0xFF8CA0B8),
            ),
          ),
          const SizedBox(height: 8),
          for (final b in bars)
            _line(
              context.palette,
              '${b.mark} ${b.position}',
              b.count == 0
                  ? 'not laid out: no bar count up to 8 carries ${b.requiredMm2.toStringAsFixed(0)} mm2'
                  : '${b.label}  ·  ${b.areaMm2.toStringAsFixed(0)} mm2 against '
                        '${b.requiredMm2.toStringAsFixed(0)}  ·  ${b.lengthM.toStringAsFixed(2)} m  ·  '
                        '${b.lengthBasis.isEmpty ? '' : '${b.lengthBasis}  ·  '}'
                        '${b.weightKg.toStringAsFixed(1)} kg',
            ),
          const SizedBox(height: 10),
          const Text(
            'BAR SCHEDULE',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              color: Color(0xFF8CA0B8),
            ),
          ),
          // The same table the slab, the column, the footing and the pile cap
          // print: one row per bar, six columns, one set of units.
          for (final schedule in beamElementSchedules(
            model,
            line,
            lineDesign,
            nominalMaxAggMm: projectAggregateMm(),
          ))
            ScheduleBlock(schedule: schedule),
          const SizedBox(height: 6),
          const BeamBarShapes(),
          SizedBox(height: 6),
          Text(
            tr(
              'Bar lengths carry the anchorage of cl. 4-2-5-3-a (p.4-54): Ld + 0.30 d at each end that '
              'terminates, with Ld from eqs [4-66] and [4-67] (p.4-50, p.4-51) and the As(required)/'
              'As(provided) reduction of p.4-51 item z. No lap is added: this beam is carried in one '
              'length, and a lap in a member in axial tension is not offered at all, because p.4-58 '
              'item e forbids it.',
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11,
              height: lineHeight(1.4),
              color: context.palette.muted,
            ),
          ),
          SizedBox(height: 12),
          Text(
            tr(
              'The moments are the elastic solution for this line: three-moment equation over its own spans, end supports pinned. The section is chosen here by the app from those moments, using his workbook\'s own flexure and shear formulas.',
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11.5,
              height: lineHeight(1.45),
              color: Color(0xFF9FB2C7),
            ),
          ),
          SizedBox(height: 8),
          for (final a in d.assumptions)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(
                '· $a',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 11,
                  height: lineHeight(1.4),
                  color: context.palette.muted,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// One torsion row: the number, then where it came from, marked by the four
  /// kinds rather than in one undifferentiated grey. A verified clause, a
  /// clause taken from the workbook and not yet checked, a workbook value and
  /// an engineering origin are four different states of knowing, and the
  /// colour and the symbol say which one this number is in.
  Widget _torsionRow(SheetPalette p, TorsionRow r) {
    final colour = _sourceColour(r.kind);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            r.label,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11.5,
              color: p.muted,
            ),
          ),
          SizedBox(height: 1),
          Text(
            r.value,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11.5,
              height: lineHeight(1.35),
              color: p.ink,
            ),
          ),
          if (r.source.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '${r.badge.isEmpty ? '' : '${r.badge}  ·  '}${r.source}',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 10.5,
                  height: lineHeight(1.3),
                  color: colour,
                ),
              ),
            ),
          if (r.note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Text(
                r.note,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 10.5,
                  height: lineHeight(1.3),
                  color: p.muted,
                ),
              ),
            ),
        ],
      ),
    );
  }

  static Color _sourceColour(TorsionSourceKind? kind) => switch (kind) {
    TorsionSourceKind.codeVerified => const Color(0xFF4FD1A5),
    TorsionSourceKind.codeUnverified => const Color(0xFFE0B44A),
    TorsionSourceKind.workbook => const Color(0xFF8CA0B8),
    TorsionSourceKind.engineering => const Color(0xFFB58CE0),
    null => const Color(0xFF8CA0B8),
  };

  Widget _line(SheetPalette p, String k, String v) =>
      _SheetLine(palette: p, label: k, value: v);
}

/// One line of the design block: the name of the quantity, then its value.
///
/// The name keeps a column of its own while the value keeps most of the row,
/// which is how the block reads on the phone it was drawn for. A reader who
/// turns the text up, or a phone narrower than that one, leaves the value a
/// couple of words wide and breaks the name mid-word - "Lateral sl / endernes /
/// s" - so there the value goes under the name it belongs to. Same words, same
/// numbers, one column instead of two.
class _SheetLine extends StatelessWidget {
  const _SheetLine({
    required this.palette,
    required this.label,
    required this.value,
  });

  final SheetPalette palette;
  final String label;
  final String value;

  /// The width the name keeps while the row is two columns.
  static const double _labelColumn = 108;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
      fontSize: 11.5,
    );
    final name = Text(label, style: style.copyWith(color: palette.muted));
    final reading = Text(value, style: style.copyWith(color: palette.ink));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked =
              MediaQuery.textScalerOf(context).scale(11.5) > 16 ||
              constraints.maxWidth < 240;
          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [name, const SizedBox(height: 2), reading],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: _labelColumn, child: name),
              Expanded(child: reading),
            ],
          );
        },
      ),
    );
  }
}

/// The engine's refusal, in the shape the footing screen uses for its own: a
/// full-width block on the review colour, above the results rather than beside
/// them. It is public so the test can pump it on its own, and so no screen
/// writes a second copy of the sentence.
class BeamReviewBlock extends StatelessWidget {
  const BeamReviewBlock({super.key, required this.review});

  final String review;

  @override
  Widget build(BuildContext context) => Container(
    key: Key('beam-review'),
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
    decoration: BoxDecoration(
      color: context.palette.review.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: context.palette.review.withValues(alpha: 0.55)),
    ),
    child: Text(
      tr(review),
      style: TextStyle(
        fontFamily: 'Manrope',
        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
        fontSize: 10.5,
        height: lineHeight(1.45),
        fontWeight: FontWeight.w700,
        color: context.palette.review,
      ),
    ),
  );
}

/// cl 6-8-2-2-2 needs to know whether the beam is in a seismic frame, and the
/// app had no way to say. Three answers, and the third is the default: not
/// stated is not "not seismic" - one is nobody having answered, the other is an
/// answer - and the row prints which one it got.
class _SeismicControl extends StatefulWidget {
  const _SeismicControl();

  @override
  State<_SeismicControl> createState() => _SeismicControlState();
}

class _SeismicControlState extends State<_SeismicControl> {
  @override
  Widget build(BuildContext context) {
    final state = AppState.instance.beamSeismicState;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The sheet's own ink, not the app theme's: this block sits on the
          // sheet's ground, and the theme's body colour was near-black on it -
          // a sentence nobody can read is a sentence that is not there.
          Text(
            tr('Seismic frame? cl 6-8-2-2-2'),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: context.palette.ink,
            ),
          ),
          const SizedBox(height: 4),
          // Three answers, and each one keeps its whole word. The control is
          // drawn at its own width and only scaled down when the phone, or the
          // reader's text size, is narrower than the words in it: a segment
          // that clips "seismic" to "seismi" is a question nobody can answer.
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: SegmentedButton<String>(
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  // Unselected only: the selected segment keeps the theme's own
                  // on-secondary ink, which is the one pair that reads on the
                  // filled pill.
                  foregroundColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? null
                        : context.palette.inkSoft,
                  ),
                  iconColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? null
                        : context.palette.inkSoft,
                  ),
                  side: WidgetStatePropertyAll(
                    BorderSide(color: context.palette.hairline),
                  ),
                ),
                segments: [
                  ButtonSegment(value: 'seismic', label: Text(tr('seismic'))),
                  ButtonSegment(
                    value: 'gravity',
                    label: Text(tr('not seismic')),
                  ),
                  ButtonSegment(
                    value: 'not stated',
                    label: Text(tr('not stated')),
                  ),
                ],
                selected: {state},
                showSelectedIcon: false,
                onSelectionChanged: (v) {
                  AppState.instance.setBeamSeismic(v.first);
                  setState(() {});
                },
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            state == 'not stated'
                ? tr(
                    'Nobody said, so the critical-region spacing is not '
                    'claimed. This is not the same as "not seismic".',
                  )
                : state == 'gravity'
                ? tr(
                    'Stated as not seismic: the critical-region spacing does '
                    'not apply, and the ordinary shear spacing is the one on '
                    'the row.',
                  )
                : tr(
                    'Stated as seismic: the critical-region spacing comes from '
                    'the frame ductility grade, and the two clauses print '
                    'different numbers - cl 6-8-2-2-2 (limited) caps it at '
                    '200 mm, cl 6-8-2-3-1 (adequate) at 150 mm. The rows below '
                    'carry the one that applies, with its page.',
                  ),
            style: TextStyle(
              fontSize: 11.5,
              height: lineHeight(1.45),
              color: context.palette.inkSoft,
            ),
          ),
        ],
      ),
    );
  }
}

/// The torsion the line carries, entered here and kept with the project.
///
/// A torque typed here is the engineer's number, so it is stored as `manual`
/// and shown as typed. The type is a list with no pre-selected answer: the
/// design refuses an unnamed type, and the screen prints the REVIEW that goes
/// with it, rather than picking compatibility because it comes first.
class BeamTorsionField extends StatefulWidget {
  const BeamTorsionField({super.key, required this.lineName});

  final String lineName;

  @override
  State<BeamTorsionField> createState() => _BeamTorsionFieldState();
}

class _BeamTorsionFieldState extends State<BeamTorsionField> {
  late final TextEditingController _c;

  @override
  void initState() {
    super.initState();
    final v = readBeamTorsion(AppState.instance.project, widget.lineName);
    _c = TextEditingController(
      text: v == null ? '' : v.tKNm.toStringAsFixed(1),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _write({double? t, TorsionType? type, bool clearType = false}) {
    final p = AppState.instance.project;
    if (p == null) return;
    final old = readBeamTorsion(p, widget.lineName);
    final value = t ?? old?.tKNm;
    if (value == null) return;
    writeBeamTorsion(
      p,
      widget.lineName,
      BeamTorsionInput(
        tKNm: value,
        type: clearType ? null : (type ?? old?.type),
        source: TorsionInputSource.manual,
      ),
    );
    AppState.instance.valueRevision.value++;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = AppState.instance.project;
    final v = readBeamTorsion(p, widget.lineName);
    // The field keeps its own label at the reader's text size: at 96 px a
    // scaled-up "T, kN.m" prints as "T, ...", which is a field nobody can name.
    // The field and its type share a line while they fit and take one each when
    // they do not.
    final fieldWidth = (96 * MediaQuery.textScalerOf(context).scale(1.0)).clamp(
      96.0,
      168.0,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Wrap(
        spacing: 12,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: fieldWidth,
            child: TextField(
              controller: _c,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                isDense: true,
                labelText: 'T, kN.m',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (raw) {
                final t = double.tryParse(raw.trim());
                if (t == null) return;
                _write(t: t);
              },
            ),
          ),
          DropdownButton<TorsionType>(
            value: v?.type,
            hint: const Text('type'),
            items: const [
              DropdownMenuItem(
                value: TorsionType.compatibility,
                child: Text('compatibility'),
              ),
              DropdownMenuItem(
                value: TorsionType.equilibrium,
                child: Text('equilibrium'),
              ),
            ],
            onChanged: (t) {
              if (t == null) {
                _write(clearType: true);
              } else {
                _write(type: t);
              }
            },
          ),
        ],
      ),
    );
  }
}

/// The crack-width row of a beam card: the check when its pieces are set, and
/// otherwise the refusal designBeamLine already wrote, which names the element
/// and the field. It never fills a gap with a plausible number: an unset
/// exposure class stays unset and Ec is not defaulted.
String beamCrackRow(BeamDesign d, BeamDesignInputs inp) {
  if (d.crackLine.isNotEmpty) return d.crackLine;
  if (d.depthMm <= 0 || d.serviceMomentKNm <= 0) {
    return 'REVIEW | beam line ${inp.elementLabel}: crack width not checked. '
        'There is no service moment on this line yet';
  }
  // The steel the section was sized with, as bars of the project's diameter:
  // As is the number the design produced, so the count is read back from it
  // rather than taken from a schedule this card does not hold.
  final area = 3.141592653589793 * inp.bottomBarMm * inp.bottomBarMm / 4;
  final count = (d.asPosMm2 / area).round();
  if (count <= 0) {
    return 'REVIEW | beam line ${inp.elementLabel}: crack width not checked. '
        'The sagging steel is zero, so there is no section to check';
  }
  final r = crackCheckForRectangularSection(
    section: inp.section!,
    bMm: d.widthMm,
    hMm: d.depthMm,
    coverMm: inp.coverMm,
    barDiaMm: inp.bottomBarMm,
    barCount: count,
    fcu: inp.fcu,
    fy: inp.fy,
    serviceMomentKnm: d.serviceMomentKNm,
    ecMpa: inp.concreteModulusMpa!,
  );
  return '${crackLine(r)}  ·  on ${count} T${inp.bottomBarMm.toStringAsFixed(0)} '
      'read back from As ${d.asPosMm2.toStringAsFixed(0)} mm2, at the service '
      'moment above';
}
