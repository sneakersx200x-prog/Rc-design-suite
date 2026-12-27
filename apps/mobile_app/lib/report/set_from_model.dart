import '../joint_beam_depth.dart';
import '../beam_design.dart';
import '../beam_loads.dart';
import '../building_model.dart';
import '../column_convergence.dart';
import '../column_engine.dart';
import '../slab_engine.dart';
import '../slab_panel_continuity.dart';
import '../slab_two_way.dart';
import '../bar_schedules.dart';
import '../stairs_project.dart';
import '../combined_footing_project.dart';
import '../pile_cap_project.dart';
import '../dxf/dxf_set_sources.dart';
import 'beam_pdf.dart';
import 'stair_pdf.dart';
import 'boq_pdf.dart';
import 'sections_pdf.dart';
import 'inputs_pdf.dart';
import '../footing_engine.dart';
import 'combined_footing_pdf.dart';
import 'pile_cap_pdf.dart';

import 'package:pdf/widgets.dart' as pw;

import 'report_shell.dart';
import '../pile_cap_engine.dart';
import 'footing_pdf.dart';
import 'geotech_pdf.dart';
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
import '../app_state.dart';
import '../seismic_engine.dart';
import '../seismic_project.dart';
import 'seismic_pdf.dart';
import '../cover_inputs.dart';

/// The floor set for the project in the app: one document carrying a sheet for
/// every panel, every column group and every beam line the model holds.
///
/// The numbers are the same engine calls the screens make, so a sheet in the
/// set prints what the screen shows for that member and not a second opinion.
SetPdfReport setForModel(
  BuildingModel model, {
  required String lang,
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
  SlabSettings slab = const SlabSettings(),
}) {
  final panels = <({String id, TwoWayDesign design})>[];
  for (final p in model.panels) {
    final d = twoWayDesignFor(model, p, slab: slab);
    if (d != null) panels.add((id: p.id, design: d));
  }
  // The slab marks belong on the bar schedule too, and the panels are already
  // designed here, so the schedule reads the same designs the slab sheets print.
  final withSlabs = schedule == null
      ? null
      : scheduleWithPanels(schedule, panels);

  // The grades the set prints on its slab sheets are the grades its columns
  // are designed on: one sheet, one pair of numbers.
  // The cover and the period are the project's, like the grades: the set's
  // column sheets were converged on the engine's own 25 mm and two hours,
  // so a report could print a column the column screen had sized differently.
  final columnsConfig = ColumnsConfig(
    fcu: slab.fcu,
    fy: slab.fy,
    // The model's storeys, not the engine's five: a report set built on the
    // wrong count refuses every column and prints a set with no columns in it.
    nFloors: model.floors,
      // The building's own `bm_tmax`, computed from its lines.
      beamMaxDepthMm: beamMaxDepthInBuilding(model),
    coverMm: covers.columnMm,
    fireHours: covers.fireHours,
  );
  final columns = convergeColumns(
    model,
    overrides: AppState.instance.columnOverrides,
    config: columnsConfig,
  );
  final lines = model.beamLines;
  // A line with no design load is left out of the set, and the set says the
  // loads are not entered rather than printing a beam on a number nobody gave.
  final beams = [
    for (final line in lines)
      // The grades the set prints on its slab sheets are the grades its beams are
      // designed on: one set, one pair of numbers. Without them the engine falls
      // back to the project, and a set built for a project that has not entered
      // them printed a loads page with no beam row on it at all.
      if (designBeamLineWithLoads(
            model,
            line,
            columnWidthM: model.columnSideM,
            fcu: slab.fcu,
            fy: slab.fy,
          )
          case final d?)
        (name: line.name, design: d),
  ];

  // The stair's detail once, so the two questions below - is there a stair, and
  // does it fit the room it has - are asked of the same object.
  final stairDetail = StairsProject.shared.detail;
  // The cap's design, built once. The three branches below ask the same
  // question of the same object, and none of them unwraps a null.
  final capDesign = PileCapDesign.tryFrom(PileCapProject.shared.designInput);

  // The bill, built once. Its sheet count is what the member declares and its
  // pages are what the member prints, so the cover cannot promise a sheet the
  // bill does not carry.
  final boq = BoqPdfReport(
    lang: lang,
    projectName: projectName,
    revision: revision,
    date: date,
    isDemo: isDemo,
    footings: footingsForModel(model, config: footingsConfigFromAppState()),
    columns: columns.design,
    schedule: withSlabs ?? schedule ?? const BarSchedule(rows: [], note: ''),
    pileCap: pileCapIsSet()
        ? PileCapDesign.tryFrom(PileCapProject.shared.designInput)
        : null,
    combined: combinedFootingIsSet()
        ? CombinedFootingProject.shared.design()
        : null,
    wallCount: walls.length,
    storeys: model.floors,
    overallHeightM: model.heightM,
    columnLocations: columns.design.byLocation.length,
    columnGroups: columns.design.groups.length,
    beamLineCount: model.beamLines.length,
  );

  return SetPdfReport(
    lang: lang,
    projectName: projectName,
    revision: revision,
    date: date,
    isDemo: isDemo,
    members: [
      // The seismic sheet first, beside the loads: it is the other half of the
      // load the chapter gives the building. Absent when the page has not been
      // filled, and the index says why rather than printing a sheet of nothing.
      ...seismicMembers(
        lang: lang,
        projectName: projectName,
        revision: revision,
        date: date,
        isDemo: isDemo,
      ),
      ReportMember(
        title: 'Inputs and loads',
        // Two sheets, and a third when the beam-line tables are too tall to
        // share the loads' sheet - the same threshold the writer splits on.
        count: 2 + (beams.length > InputsPdfReport.lineRowsPerPage ? 1 : 0),
        verdicts: [
          'ARITHMETIC: the inputs every sheet in this set was designed with',
          'ARITHMETIC: the loads the beams were designed against, with their parts',
          // One verdict per sheet, or the cover's count is a guess: the third
          // sheet carries the same designs' line loads, moment and shear.
          if (beams.length > InputsPdfReport.lineRowsPerPage) 'ARITHMETIC: the load every beam line was designed against, moment and shear',
        ],
        page: (f, doc, first, total) => [
          InputsPdfReport(
            lang: lang,
            projectName: projectName,
            revision: revision,
            date: date,
            isDemo: isDemo,
            columns: columns.design.config,
            beam: beams.isEmpty
                // Nothing is designed on this placeholder: the inputs page
                // prints only the bar sizes from it, and a set with no beam
                // line has no beam sheet to design.
                ? BeamDesignInputs(fcu: slab.fcu ?? 0, fy: slab.fy ?? 0)
                : beams.first.design.inputs,
            footings: footingsForModel(
              covers: covers,
              model,
              config: footingsConfigFromAppState(),
            ).config,
            // The walls' grades are the project's. The report used to carry its
            // own 30/400 here, so the inputs page printed a wall that was
            // designed on a building nobody had entered.
            wall: wallConfig ?? wallConfigFromAppState(),
            covers: covers,
            slab: slab,
            loads: model.loads,
            lines: beams,
            movedOn: movedOn,
          ).page(f, doc, sheetNumber: first, sheetCount: total),
          InputsPdfReport(
            lang: lang,
            projectName: projectName,
            revision: revision,
            date: date,
            isDemo: isDemo,
            columns: columns.design.config,
            beam: beams.isEmpty
                // Nothing is designed on this placeholder: the inputs page
                // prints only the bar sizes from it, and a set with no beam
                // line has no beam sheet to design.
                ? BeamDesignInputs(fcu: slab.fcu ?? 0, fy: slab.fy ?? 0)
                : beams.first.design.inputs,
            footings: footingsForModel(
              covers: covers,
              model,
              config: footingsConfigFromAppState(),
            ).config,
            // The walls' grades are the project's. The report used to carry its
            // own 30/400 here, so the inputs page printed a wall that was
            // designed on a building nobody had entered.
            wall: wallConfig ?? wallConfigFromAppState(),
            covers: covers,
            slab: slab,
            loads: model.loads,
            lines: beams,
            movedOn: movedOn,
          ).loadsPage(f, doc, sheetNumber: first + 1, sheetCount: total),
          if (beams.length > InputsPdfReport.lineRowsPerPage)
            InputsPdfReport(
              lang: lang,
              projectName: projectName,
              revision: revision,
              date: date,
              isDemo: isDemo,
              columns: columns.design.config,
              beam: beams.isEmpty
                  ? BeamDesignInputs(fcu: slab.fcu ?? 0, fy: slab.fy ?? 0)
                  : beams.first.design.inputs,
              footings: footingsForModel(
                model,
                config: footingsConfigFromAppState(),
              ).config,
              wall: wallConfig ?? wallConfigFromAppState(),
              covers: covers,
              slab: slab,
              loads: model.loads,
              lines: beams,
              movedOn: movedOn,
            ).linesPage(f, doc, sheetNumber: first + 2, sheetCount: total),
        ],
      ),
      ReportMember(
        title: 'Slab panels',
        count: panels.length,
        verdicts: [for (final _ in panels) slabSheetStatus()],
        page: (f, doc, first, total) => [
          for (var i = 0; i < panels.length; i++)
            SlabPdfReport(
              lang: lang,
              projectName: projectName,
              revision: revision,
              date: date,
              member: 'Two-way solid slab ${panels[i].id}',
              inputs: SlabInputs(
                fcu: slab.fcu ?? 0,
                fy: slab.fy ?? 0,
                cover: slab.cover ?? 0,
                barDiameter: slab.barDiameter ?? 0,
                thickness: (slab.thicknessMm ?? model.slabThicknessM * 1000),
                durabilityCoverMm: slab.durabilityCoverMm,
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
              lang: lang,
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
                lang: lang,
                projectName: projectName,
                revision: revision,
                date: date,
                wall: walls[i],
                isDemo: isDemo,
              ).page(f, doc, sheetNumber: first + i, sheetCount: total),
          ],
        ),
      // The punching sheet is always in the set. It used to be dropped when
      // there was no design, and a dropped sheet reads as «this was not needed»
      // to the man holding the file - the same information as a refusal and
      // none of it. A null design now prints the refusal on the page, naming
      // the field.
      ReportMember(
        title: 'Punching check',
        count: 1,
        verdicts: [punching?.verdict ?? punchNoFcu],
        page: (f, doc, first, total) => [
          PunchPdfReport(
            lang: lang,
            projectName: projectName,
            revision: revision,
            date: date,
            design: punching,
            isDemo: isDemo,
            refusal: punching == null
                ? 'the concrete grade f_cu is not entered, so the capacity is '
                      'not computed'
                : null,
          ).page(f, doc, sheetNumber: first, sheetCount: total),
        ],
      ),
      if (schedule != null && schedule.rows.isNotEmpty)
        ReportMember(
          title: 'Bar schedule',
          // The table paginates itself by a fixed number of members per sheet,
          // so the count comes from the rows and not from a constant: the same
          // data takes the same number of pages in either language.
          count:
              SchedulePdfReport(
                lang: lang,
                projectName: projectName,
                revision: revision,
                date: date,
                schedule: withSlabs ?? schedule,
                isDemo: isDemo,
              ).sheetCount +
              ((withSlabs ?? schedule).slabMarks.isEmpty ? 0 : 1),
          verdicts: [
            'OPEN: bars chosen from the designs; anchorage checked, laps not carried',
            if ((withSlabs ?? schedule).slabMarks.isNotEmpty) 'OPEN: slab marks read from the slab sheets; anchorage checked, laps not carried',
          ],
          page: (f, doc, first, total) => [
            ...SchedulePdfReport(
              lang: lang,
              projectName: projectName,
              revision: revision,
              date: date,
              schedule: withSlabs ?? schedule,
              isDemo: isDemo,
            ).pages(f, doc, first: first, total: total),
            if ((withSlabs ?? schedule).slabMarks.isNotEmpty)
              SchedulePdfReport(
                lang: lang,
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
        count: 2,
        // One status per sheet, or the family count is a guess: page one is the
        // model's footings, page two the governing one's depth and dowels. The
        // parity sheet against his workbook is gone with the workbook reader.
        verdicts: const [
          'REVIEW: the footing model is not verified against a code clause',
          'ARITHMETIC: the governing footing depth and dowels, and this model summary',
        ],
        page: (f, doc, first, total) => [
          // Both sheets print even when nothing is designed: the detail page
          // then says which input is missing. A member that dropped its sheets
          // made the set emit fewer pages than its own footers promised, which
          // the set caught and refused.
          FootingPdfReport(
            lang: lang,
            projectName: projectName,
            revision: revision,
            date: date,
            design: footingsForModel(
              covers: covers,
              model,
              config: footingsConfigFromAppState(),
            ),
            isDemo: isDemo,
          ).page(f, doc, sheetNumber: first, sheetCount: total),
          FootingPdfReport(
            lang: lang,
            projectName: projectName,
            revision: revision,
            date: date,
            design: footingsForModel(
              covers: covers,
              model,
              config: footingsConfigFromAppState(),
            ),
            isDemo: isDemo,
          ).detailPage(f, doc, sheetNumber: first + 1, sheetCount: total),
        ],
      ),
      ...geotechReportMembers(
        lang: lang,
        projectName: projectName,
        revision: revision,
        date: date,
        isDemo: isDemo,
      ),
      // Only when the engineer has set it: an untouched starter footing is
      // numbers nobody entered, and a sheet of them beside his real columns is
      // a plausible number that belongs to nothing. The set asks the same
      // question the DXF set asks (dxf_set_sources.dart). When it is not in the
      // project the member stays on the index and says so, and carries no page:
      // a set that silently has fewer sheets cannot be told from a set that
      // lost one.
      if (!combinedFootingIsSet())
        const ReportMember(
          title: 'Combined footing',
          count: 0,
          absentReason: 'no combined footing in this project',
        ),
      // Set but without the soil report or the grades: one sheet that says so,
      // in the footing's place. Its size comes from the pressure, so there is
      // nothing to draw and nothing to leave out.
      if (combinedFootingIsSet() &&
          CombinedFootingProject.shared.design() == null)
        ReportMember(
          title: 'Combined footing',
          count: 1,
          verdicts: const ['NOT ENTERED: q_all, f_cu, f_y'],
          page: (f, doc, first, total) => [
            ReportShell.page(
              sheetNumber: first,
              sheetCount: total,
              f: f,
              lang: lang,
              member: 'Combined footing',
              subtitle: 'ECP 203-2025 · cl 6-7-3 · two columns on one base',
              projectName: projectName,
              revision: revision,
              date: date,
              isDemo: isDemo,
              documentTitle: 'Combined footing',
              meta: const [
                ('Footing', 'not computed'),
                ('Soil', 'not entered'),
              ],
              drawing: (height) => pw.SizedBox(height: height),
              showDrawing: false,
              note:
                  'Nothing on this sheet is a design: the size comes from the '
                  'soil report\'s allowable bearing pressure, and the steel from '
                  'the two grades. None of the three is entered for this footing.',
              flow: [
                ReportShell.section(f, lang, 'NOT COMPUTED', [
                  ReportShell.row(
                    f,
                    lang,
                    'This sheet',
                    'refused',
                    '',
                    'the allowable bearing pressure and the two grades are not '
                        'entered for this footing',
                    'REFUSED',
                  ),
                ]),
              ],
            ),
          ],
        ),
      if (combinedFootingIsSet() &&
          CombinedFootingProject.shared.design() != null)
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
              lang: lang,
              projectName: projectName,
              revision: revision,
              date: date,
              design: CombinedFootingProject.shared.design()!,
              isDemo: isDemo,
            ).page(f, doc, sheetNumber: first, sheetCount: total),
            CombinedFootingPdfReport(
              lang: lang,
              projectName: projectName,
              revision: revision,
              date: date,
              design: CombinedFootingProject.shared.design()!,
              isDemo: isDemo,
            ).flexurePage(f, doc, sheetNumber: first + 1, sheetCount: total),
          ],
        ),
      if (!pileCapIsSet())
        const ReportMember(
          title: 'Pile cap',
          count: 0,
          absentReason: 'no pile cap in this project',
        ),
      // The cap's three sheets, or one sheet that says why there are none. A
      // cap the project set but gave no grades for has no capacity and no
      // steel, and the set says so in the cap's place rather than leaving the
      // reader to notice a missing group.
      if (pileCapIsSet() && capDesign == null)
        ReportMember(
          title: 'Pile cap',
          count: 1,
          verdicts: const ['NOT ENTERED: f_cu and f_y'],
          page: (f, doc, first, total) => [
            ReportShell.page(
              sheetNumber: first,
              sheetCount: total,
              f: f,
              lang: lang,
              member: 'Pile cap',
              subtitle: 'ECP 203-2025 · cl 6-7-2 · punching and one-way shear',
              projectName: projectName,
              revision: revision,
              date: date,
              isDemo: isDemo,
              documentTitle: 'Pile cap',
              meta: const [('Cap', 'not computed'), ('Grades', 'not entered')],
              drawing: (height) => pw.SizedBox(height: height),
              showDrawing: false,
              note:
                  'Nothing on this sheet is a design: the capacity is '
                  'q_cup ~ sqrt(fcu / gamma_c) and the steel is As ~ 1/fy, so '
                  'the two grades are part of the design and neither is entered.',
              flow: [
                ReportShell.section(f, lang, 'NOT COMPUTED', [
                  ReportShell.row(
                    f,
                    lang,
                    'This sheet',
                    'refused',
                    '',
                    'the concrete grade f_cu and the steel grade f_y are not '
                        'entered for this cap',
                    'REFUSED',
                  ),
                ]),
              ],
            ),
          ],
        ),
      if (pileCapIsSet() && capDesign != null)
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
              lang: lang,
              projectName: projectName,
              revision: revision,
              date: date,
              design: capDesign,
              isDemo: isDemo,
            ).page(f, doc, sheetNumber: first, sheetCount: total),
            PileCapPdfReport(
              lang: lang,
              projectName: projectName,
              revision: revision,
              date: date,
              design: capDesign,
              isDemo: isDemo,
            ).steelPage(f, doc, sheetNumber: first + 1, sheetCount: total),
            PileCapPdfReport(
              lang: lang,
              projectName: projectName,
              revision: revision,
              date: date,
              design: capDesign,
              isDemo: isDemo,
            ).statusPage(f, doc, sheetNumber: first + 2, sheetCount: total),
          ],
        ),
      // The stair the app designs and schedules was missing from the document
      // altogether: the app had it on the screen and in the schedule page, and
      // the set a man prints never carried it. Same rule as the cap and the
      // combined footing: the project's own stair, or a line on the index that
      // says there is none.
      if (!stairIsSet() || stairDetail.flights.isEmpty)
        ReportMember(
          title: 'Stair',
          count: 0,
          absentReason: stairIsSet()
              ? 'the stair does not fit the room it has, so there is no flight to draw'
              : 'no stair in this project',
        ),
      if (stairIsSet() && stairDetail.flights.isNotEmpty)
        ReportMember(
          title: 'Stair',
          count: 1,
          verdicts: const [
            'the flight, the waist and its steel are the stair engine\'s own numbers, '
                'from the stair the project holds; no code clause is claimed for them',
          ],
          page: (f, doc, first, total) => [
            StairPdfReport(
              lang: lang,
              detail: stairDetail,
              projectName: projectName,
              date: date,
              revision: revision,
            ).sheetPage(f, doc, sheetNumber: first, sheetCount: total),
          ],
        ),
      ReportMember(
        title: 'Beam lines',
        count: beams.length,
        verdicts: [for (final _ in beams) beamSheetStatus()],
        page: (f, doc, first, total) => [
          for (var i = 0; i < beams.length; i++)
            if (_drawnCallsForLine(model, model.beamLines[i], beams[i].design)
                case final calls?)
              BeamPdfReport(
                lang: lang,
                projectName: projectName,
                revision: revision,
                date: date,
                member: 'Beam ${beams[i].name}',
                inputs: beams[i].design.inputs,
                design: beams[i].design.design,
                // The bar marks come from the line's own schedule row. A line
                // with no row - a project whose loads are not entered designs no
                // beam - used to throw while the report was being built, which is
                // the report failing on a project that is simply empty.
                calls: calls,
                isDemo: isDemo,
              ).page(f, doc, sheetNumber: first + i, sheetCount: total),
        ],
      ),
      ReportMember(
        title: 'Bill of quantities',
        // One sheet while the priced lines fit, more when they do not: the
        // count comes from the bill's own split.
        count: boq.sheetCount,
        verdicts: [
          'ARITHMETIC: summed from the designs in this set, each line naming its sheets',
          // One verdict per sheet: the second sheet carries the rest of the
          // same lines, and the cover counts sheets, not members.
          if (boq.sheetCount > 1) 'ARITHMETIC: the rest of the bill, each line still naming its sheets',
        ],
        page: (f, doc, first, total) =>
            boq.pages(f, doc, first: first, total: total),
      ),
      ReportMember(
        title: 'Sections and bars',
        // Two sheets, and a third when the beam table is too tall to share the
        // columns' sheet: the count is what the footers and the cover print, so
        // it is read off the same threshold the writer splits on.
        count:
            2 +
            (((withSlabs ?? schedule)?.rows.length ?? 0) >
                    SectionsPdfReport.beamRowsPerPage
                ? 1
                : 0),
        verdicts: const [
          'ARITHMETIC: every column group and beam line with its own bars',
          'ARITHMETIC: every footing, and the families that choose no bar',
        ],
        page: (f, doc, first, total) {
          final sections = SectionsPdfReport(
            lang: lang,
            projectName: projectName,
            revision: revision,
            date: date,
            isDemo: isDemo,
            columns: columns.design,
            schedule:
                withSlabs ?? schedule ?? const BarSchedule(rows: [], note: ''),
            footings: footingsForModel(
              covers: covers,
              model,
              config: footingsConfigFromAppState(),
            ),
            walls: walls,
            slabMarkCount: (withSlabs ?? schedule)?.slabMarks.length ?? 0,
          );
          return [
            sections.pageOne(f, doc, sheetNumber: first, sheetCount: total),
            if (sections.beamsOnTheirOwn)
              sections.beamsPage(
                f,
                doc,
                sheetNumber: first + 1,
                sheetCount: total,
              ),
            sections.pageTwo(
              f,
              doc,
              sheetNumber: first + (sections.beamsOnTheirOwn ? 2 : 1),
              sheetCount: total,
            ),
          ];
        },
      ),
    ],
  );
}

/// The panel's two-way design, from the same engine call the slab screen makes.
TwoWayDesign? twoWayDesignFor(
  BuildingModel model,
  PanelNode p, {
  required SlabSettings slab,
}) {
  final lx = p.x1 - p.x0, ly = p.y1 - p.y0;
  final long = lx > ly ? lx : ly;
  final short = lx > ly ? ly : lx;
  if (short <= 0 || long / short >= 2) return null;
  // The continuity the panels beside this one give it. These were 1 and 1, so a
  // panel on the edge of the building was designed as a panel in the middle of
  // the floor, and the sheet could disagree with the screen it was exported
  // from. One function, the slab screen's own.
  final c = panelContinuity(p, model.panels);
  // Every number here is the project's own. These were constants (fcu 30,
  // fy 400, cover 20, bar 10), so the sheet in the set was designed from
  // numbers no screen showed and no project held. When the project has not set
  // one, the panel is not designed: a page that cannot say what it was built
  // from must not print a design.
  if (!slab.complete) return null;
  // And the loads: a panel designed on a load the project does not have is the
  // same defect as one designed on a grade it does not have.
  final wu = model.designLoadKnm2;
  final dead = model.loads.totalDeadKnm2;
  final live = model.loads.liveKnm2;
  if (wu == null || dead == null || live == null) return null;
  return designTwoWaySolid(
    shortSpan: short,
    longSpan: long,
    wuKnm2: wu,
    wDeadKnm2: dead,
    wLiveKnm2: live,
    fcu: slab.fcu!,
    fy: slab.fy!,
    coverMm: slab.cover!,
    barMm: slab.barDiameter!,
    shortContinuity: c.shortSide,
    longContinuity: c.longSide,
    thicknessOverrideMm: slab.thicknessMm ?? model.slabThicknessM * 1000,
  );
}

/// The bar marks for one line, or null when the line has no schedule row.
///
/// A line with no row is a line that was not designed - a project whose loads
/// are not entered designs no beam - and the sheet is left out rather than
/// built with empty marks, or thrown away while the report is being assembled,
/// which is what it did: the report failed on a project that is simply empty.
DrawnCalls? _drawnCallsForLine(
  BuildingModel model,
  BeamLine line,
  BeamLineDesign design,
) {
  final rows = beamElementSchedules(
    model,
    line,
    design,
    nominalMaxAggMm: projectAggregateMm(),
  );
  if (rows.isEmpty) return null;
  // A schedule whose rows carry no bars has no marks to draw: the project holds
  // no aggregate size, so the row names the input instead of printing a call,
  // and the sheet is left out for the same reason as a line never designed.
  if (rows.first.countedRows == 0) return null;
  return drawnBeamCalls(rows.first);
}

/// The seismic sheet, or its absence. The input comes from the project, so the
/// sheet prints what the page holds and not a second opinion: the same engine,
/// the same rows, the same clause and page on every step.
List<ReportMember> seismicMembers({
  required String lang,
  required String projectName,
  required String revision,
  required DateTime date,
  required bool isDemo,
}) {
  final input = decodeSeismicInput(
    AppState.instance.project?.modules[kSeismicModule]?[kSeismicInputKey]
        as String?,
  );
  if (input == null) {
    return const [
      ReportMember(
        title: 'Seismic',
        count: 0,
        absentReason:
            'The seismic page has not been filled in this project: no zone, '
            'no soil class, no storeys. Chapter 8 needs them before a base '
            'shear exists.',
      ),
    ];
  }
  final report = SeismicActions.run(input);
  return [
    ReportMember(
      title: 'Seismic',
      count: SeismicPdfReport.sheetCount,
      verdicts: [
        report.values == null
            ? 'NOT COMPUTED: ${report.gates.length} questions or refusals, '
                  'named on the sheet with their clauses'
            : 'ECP 201 chapter 8: F_b ${report.values!.baseShearKN.toStringAsFixed(2)} kN '
                  'from zone ${report.values!.zone}, S_d '
                  '${report.values!.sdG.toStringAsFixed(4)} g, theta '
                  '${report.values!.thetaMax.toStringAsFixed(3)}',
      ],
      page: (f, doc, first, total) => SeismicPdfReport(
        lang: lang,
        projectName: projectName,
        revision: revision,
        date: date,
        isDemo: isDemo,
        report: report,
        input: input,
      ).pages(f, doc, firstSheet: first, sheetCount: total),
    ),
  ];
}
