import '../beam_design.dart';
import '../beam_loads.dart';
import '../building_model.dart';
import '../column_convergence.dart';
import '../slab_engine.dart';
import '../slab_two_way.dart';
import 'beam_pdf.dart';
import 'boq_pdf.dart';
import 'sections_pdf.dart';
import 'his_comparison_pdf.dart';
import '../his_project.dart';
import 'inputs_pdf.dart';
import '../footing_engine.dart';
import 'combined_footing_pdf.dart';
import 'pile_cap_pdf.dart';
import '../pile_cap_engine.dart';
import '../combined_footing_engine.dart';
import 'footing_pdf.dart';
import 'column_pdf.dart';
import '../family_verdict.dart';
import 'set_pdf.dart';
import 'slab_pdf.dart';
import 'wall_pdf.dart';
import 'schedule_pdf.dart';
import 'punch_pdf.dart';
import '../schedule_engine.dart';
import '../punching_engine.dart';
import '../wall_engine.dart';
import '../cover_inputs.dart';

/// The floor set for the project in the app: one document carrying a sheet for
/// every panel, every column group and every beam line the model holds.
///
/// The numbers are the same engine calls the screens make, so a sheet in the
/// set prints what the screen shows for that member and not a second opinion.
SetPdfReport setForModel(
  BuildingModel model, {
  required String projectName,
  required String revision,
  required DateTime date,
  required bool isDemo,
  List<WallDesign> walls = const [],
  BarSchedule? schedule,
  PunchDesign? punching,
  WallConfig? wallConfig,
  CoverInputs covers = const CoverInputs(),
  List<String> movedOn = const [],
}) {
  final panels = <({String id, TwoWayDesign design})>[];
  for (final p in model.panels) {
    final d = twoWayDesignFor(model, p);
    if (d != null) panels.add((id: p.id, design: d));
  }
  // The slab marks belong on the bar schedule too, and the panels are already
  // designed here, so the schedule reads the same designs the slab sheets print.
  final withSlabs = schedule == null
      ? null
      : scheduleWithPanels(schedule, panels);

  final columns = convergeColumns(model);
  final lines = model.beamLines;
  final beams = [
    for (final line in lines)
      (
        name: line.name,
        design: designBeamLineWithLoads(
          model,
          line,
          columnWidthM: model.columnSideM,
        ),
      ),
  ];

  return SetPdfReport(
    projectName: projectName,
    revision: revision,
    date: date,
    isDemo: isDemo,
    members: [
      ReportMember(
        title: 'Inputs and loads',
        count: 2,
        verdicts: const [
          'ARITHMETIC: the inputs every sheet in this set was designed with',
          'ARITHMETIC: the loads the beams were designed against, with their parts',
        ],
        page: (f, doc, first, total) => [
          InputsPdfReport(
            projectName: projectName,
            revision: revision,
            date: date,
            isDemo: isDemo,
            columns: columns.design.config,
            beam: beams.isEmpty
                ? const BeamDesignInputs()
                : beams.first.design.inputs,
            footings: footingsForModel(model).config,
            wall:
                wallConfig ??
                const WallConfig(
                  fcu: 30,
                  fy: 400,
                  fcd: 15,
                  dc: 16,
                  dcs: 8,
                  ka: 0.8,
                  cbd: 0.85,
                  cover: 25,
                ),
            covers: covers,
            loads: model.loads,
            lines: beams,
            movedOn: movedOn,
          ).page(f, doc, sheetNumber: first, sheetCount: total),
          InputsPdfReport(
            projectName: projectName,
            revision: revision,
            date: date,
            isDemo: isDemo,
            columns: columns.design.config,
            beam: beams.isEmpty
                ? const BeamDesignInputs()
                : beams.first.design.inputs,
            footings: footingsForModel(model).config,
            wall:
                wallConfig ??
                const WallConfig(
                  fcu: 30,
                  fy: 400,
                  fcd: 15,
                  dc: 16,
                  dcs: 8,
                  ka: 0.8,
                  cbd: 0.85,
                  cover: 25,
                ),
            covers: covers,
            loads: model.loads,
            lines: beams,
            movedOn: movedOn,
          ).loadsPage(f, doc, sheetNumber: first + 1, sheetCount: total),
        ],
      ),
      ReportMember(
        title: 'Slab panels',
        count: panels.length,
        verdicts: [for (final _ in panels) slabSheetStatus()],
        page: (f, doc, first, total) => [
          for (var i = 0; i < panels.length; i++)
            SlabPdfReport(
              projectName: projectName,
              revision: revision,
              date: date,
              member: 'Two-way solid slab ${panels[i].id}',
              inputs: SlabInputs(
                fcu: 30,
                fy: 400,
                cover: 20,
                barDiameter: 10,
                thickness: model.slabThicknessM * 1000,
              ),
              design: panels[i].design,
              isDemo: isDemo,
            ).page(f, doc, sheetNumber: first + i, sheetCount: total),
        ],
      ),
      ReportMember(
        title: 'Column groups',
        count: columns.design.groups.length,
        verdicts: [
          for (final g in columns.design.groups)
            columnGroupStatus(g, fireCoverPass: columns.design.fireCoverPass),
        ],
        page: (f, doc, first, total) => [
          for (var i = 0; i < columns.design.groups.length; i++)
            ColumnPdfReport(
              projectName: projectName,
              revision: revision,
              date: date,
              config: columns.design.config,
              group: columns.design.groups[i],
              isDemo: isDemo,
            ).page(f, doc, sheetNumber: first + i, sheetCount: total),
        ],
      ),
      if (walls.isNotEmpty)
        ReportMember(
          title: 'Walls',
          count: walls.length,
          verdicts: [for (final w in walls) wallSheetStatus(w)],
          page: (f, doc, first, total) => [
            for (var i = 0; i < walls.length; i++)
              WallPdfReport(
                projectName: projectName,
                revision: revision,
                date: date,
                wall: walls[i],
                isDemo: isDemo,
              ).page(f, doc, sheetNumber: first + i, sheetCount: total),
          ],
        ),
      if (punching != null)
        ReportMember(
          title: 'Punching check',
          count: 1,
          verdicts: [punching.verdict],
          page: (f, doc, first, total) => [
            PunchPdfReport(
              projectName: projectName,
              revision: revision,
              date: date,
              design: punching,
              isDemo: isDemo,
            ).page(f, doc, sheetNumber: first, sheetCount: total),
          ],
        ),
      if (schedule != null && schedule.rows.isNotEmpty)
        ReportMember(
          title: 'Bar schedule',
          count: (withSlabs ?? schedule).slabMarks.isEmpty ? 1 : 2,
          verdicts: [
            'OPEN: bars chosen from the designs; anchorage checked, laps not carried',
            if ((withSlabs ?? schedule).slabMarks.isNotEmpty) 'OPEN: slab marks read from the slab sheets; anchorage checked, laps not carried',
          ],
          page: (f, doc, first, total) => [
            SchedulePdfReport(
              projectName: projectName,
              revision: revision,
              date: date,
              schedule: withSlabs ?? schedule,
              isDemo: isDemo,
            ).page(f, doc, sheetNumber: first, sheetCount: total),
            if ((withSlabs ?? schedule).slabMarks.isNotEmpty)
              SchedulePdfReport(
                projectName: projectName,
                revision: revision,
                date: date,
                schedule: withSlabs ?? schedule,
                isDemo: isDemo,
              ).slabPage(f, doc, sheetNumber: first + 1, sheetCount: total),
          ],
        ),
      ReportMember(
        title: 'Footings',
        count: 3,
        // One status per sheet, or the family count is a guess: page one is the
        // model's footings, page two is his parity case, and both carry the same
        // REVIEW for the same reason.
        verdicts: const [
          'REVIEW: the footing model is not verified against a code clause',
          'ARITHMETIC: the governing footing depth and dowels, and this model summary',
          'REVIEW: his own Footings sheet prints review OPEN and footing code/model OPEN',
        ],
        page: (f, doc, first, total) => [
          FootingPdfReport(
            projectName: projectName,
            revision: revision,
            date: date,
            design: footingsForModel(model),
            his: hisFootings(),
            isDemo: isDemo,
            hisSummary: const {
              'area': 79.56,
              'rc': 56.806,
              'plain': 9.228,
              'steel': 1.749,
              'exc': 180.9,
              'back': 112.873,
              'form': 87.394,
            },
          ).page(f, doc, sheetNumber: first, sheetCount: total),
          FootingPdfReport(
            projectName: projectName,
            revision: revision,
            date: date,
            design: footingsForModel(model),
            his: hisFootings(),
            isDemo: isDemo,
            hisSummary: const {
              'area': 79.56,
              'rc': 56.806,
              'plain': 9.228,
              'steel': 1.749,
              'exc': 180.9,
              'back': 112.873,
              'form': 87.394,
            },
          ).hisPage(f, doc, sheetNumber: first + 1, sheetCount: total),
          FootingPdfReport(
            projectName: projectName,
            revision: revision,
            date: date,
            design: footingsForModel(model),
            his: hisFootings(),
            isDemo: isDemo,
            hisSummary: const {
              'area': 79.56,
              'rc': 56.806,
              'plain': 9.228,
              'steel': 1.749,
              'exc': 180.9,
              'back': 112.873,
              'form': 87.394,
            },
          ).detailPage(f, doc, sheetNumber: first + 2, sheetCount: total),
        ],
      ),
      ReportMember(
        title: 'Combined footing',
        count: 2,
        verdicts: const [
          'REVIEW: his own sheet prints REVIEW, and the transverse arm and the top steel are the '
              'app\'s reading of the code rather than his cells',
          'REVIEW: the top steel is the app own design and the transverse arm is the app reading',
        ],
        page: (f, doc, first, total) => [
          CombinedFootingPdfReport(
            projectName: projectName,
            revision: revision,
            date: date,
            design: CombinedFootingDesign(const CombinedFootingInput()),
            isDemo: isDemo,
          ).page(f, doc, sheetNumber: first, sheetCount: total),
          CombinedFootingPdfReport(
            projectName: projectName,
            revision: revision,
            date: date,
            design: CombinedFootingDesign(const CombinedFootingInput()),
            isDemo: isDemo,
          ).flexurePage(f, doc, sheetNumber: first + 1, sheetCount: total),
        ],
      ),
      ReportMember(
        title: 'Pile cap',
        count: 3,
        verdicts: const [
          'REVIEW: the strut-and-tie stress limit is not in this print of the code, so the tie is sized and not checked',
          'REVIEW: the crack check governs the bar size and the loop that lands on it is printed',
          'REVIEW: seven open items are named one row each, not counted',
        ],
        page: (f, doc, first, total) => [
          PileCapPdfReport(
            projectName: projectName,
            revision: revision,
            date: date,
            design: PileCapDesign(const PileCapInput()),
            isDemo: isDemo,
          ).page(f, doc, sheetNumber: first, sheetCount: total),
          PileCapPdfReport(
            projectName: projectName,
            revision: revision,
            date: date,
            design: PileCapDesign(const PileCapInput()),
            isDemo: isDemo,
          ).steelPage(f, doc, sheetNumber: first + 1, sheetCount: total),
          PileCapPdfReport(
            projectName: projectName,
            revision: revision,
            date: date,
            design: PileCapDesign(const PileCapInput()),
            isDemo: isDemo,
          ).statusPage(f, doc, sheetNumber: first + 2, sheetCount: total),
        ],
      ),
      ReportMember(
        title: 'Beam lines',
        count: beams.length,
        verdicts: [for (final _ in beams) beamSheetStatus()],
        page: (f, doc, first, total) => [
          for (var i = 0; i < beams.length; i++)
            BeamPdfReport(
              projectName: projectName,
              revision: revision,
              date: date,
              member: 'Beam ${beams[i].name}',
              inputs: beams[i].design.inputs,
              design: beams[i].design.design,
              isDemo: isDemo,
            ).page(f, doc, sheetNumber: first + i, sheetCount: total),
        ],
      ),
      ReportMember(
        title: 'Bill of quantities',
        count: 1,
        verdicts: const [
          'ARITHMETIC: summed from the designs in this set, each line naming its sheets',
        ],
        page: (f, doc, first, total) => [
          BoqPdfReport(
            projectName: projectName,
            revision: revision,
            date: date,
            isDemo: isDemo,
            footings: footingsForModel(model),
            columns: convergeColumns(model).design,
            schedule:
                withSlabs ?? schedule ?? const BarSchedule(rows: [], note: ''),
            pileCap: PileCapDesign(const PileCapInput()),
            combined: CombinedFootingDesign(const CombinedFootingInput()),
            wallCount: walls.length,
            storeys: model.floors,
            overallHeightM: model.heightM,
            columnLocations: convergeColumns(model).design.byLocation.length,
            columnGroups: convergeColumns(model).design.groups.length,
            beamLineCount: model.beamLines.length,
          ).page(f, doc, sheetNumber: first, sheetCount: total),
        ],
      ),
      ReportMember(
        title: 'His building, his sheet beside this set',
        count: 2,
        verdicts: const [
          'COMPARISON: his cells and ours, every value with the cell it came from',
          'RECONCILED: the steel difference named line by line',
        ],
        page: (f, doc, first, total) {
          final his = hisProject();
          final hisModel = his.model;
          final panels = <({String id, TwoWayDesign design})>[];
          for (final p in hisModel.panels) {
            final d = twoWayDesignFor(hisModel, p);
            if (d != null) panels.add((id: p.id, design: d));
          }
          // These two sheets are about his building, not the project the rest
          // of the set describes, so they carry his name and not the demo tag.
          final report = HisComparisonPdfReport(
            projectName: hisProjectName,
            revision: revision,
            date: date,
            isDemo: false,
            project: his,
            footings: footingsForModel(hisModel),
            columns: convergeColumns(hisModel).design,
            schedule: scheduleForModel(hisModel, panels: panels),
            pileCap: PileCapDesign(const PileCapInput()),
            combined: CombinedFootingDesign(const CombinedFootingInput()),
          );
          return [
            report.page(f, doc, sheetNumber: first, sheetCount: total),
            report.pageTwo(f, doc, sheetNumber: first + 1, sheetCount: total),
          ];
        },
      ),
      ReportMember(
        title: 'Sections and bars',
        count: 2,
        verdicts: const [
          'ARITHMETIC: every column group and beam line with its own bars',
          'ARITHMETIC: every footing, and the families that choose no bar',
        ],
        page: (f, doc, first, total) {
          final sections = SectionsPdfReport(
            projectName: projectName,
            revision: revision,
            date: date,
            isDemo: isDemo,
            columns: columns.design,
            schedule:
                withSlabs ?? schedule ?? const BarSchedule(rows: [], note: ''),
            footings: footingsForModel(model),
            walls: walls,
            slabMarkCount: (withSlabs ?? schedule)?.slabMarks.length ?? 0,
          );
          return [
            sections.pageOne(f, doc, sheetNumber: first, sheetCount: total),
            sections.pageTwo(f, doc, sheetNumber: first + 1, sheetCount: total),
          ];
        },
      ),
    ],
  );
}

/// The panel's two-way design, from the same engine call the slab screen makes.
TwoWayDesign? twoWayDesignFor(BuildingModel model, PanelNode p) {
  final lx = p.x1 - p.x0, ly = p.y1 - p.y0;
  final long = lx > ly ? lx : ly;
  final short = lx > ly ? ly : lx;
  if (short <= 0 || long / short >= 2) return null;
  return designTwoWaySolid(
    shortSpan: short,
    longSpan: long,
    wuKnm2: model.designLoadKnm2,
    wDeadKnm2: model.loads.slabSelfKnm2 + model.loads.sdlKnm2,
    wLiveKnm2: model.loads.liveKnm2,
    fcu: 30,
    fy: 400,
    coverMm: 20,
    barMm: 10,
    shortContinuity: 1,
    longContinuity: 1,
    thicknessOverrideMm: model.slabThicknessM * 1000,
  );
}
