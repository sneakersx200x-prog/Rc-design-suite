// The export button on the project data sheet.
//
// It builds the same page the headless preview builds - one report class, so
// the file he sends and the file a reviewer opens are the same code - and hands
// it to the phone's own share sheet through ReportAction, which is the path
// that already writes into the app's reports folder.

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../building_model.dart';
import '../design/project_data_screen.dart' show projectDataSections;
import '../design/system/tokens.dart';
import '../l10n.dart';
import '../materials/cost_card.dart';
import '../materials/material_cost.dart';
import '../materials/quantity_board.dart';
import '../materials/project_cost.dart';
import '../materials/steel_quantity.dart';
import '../ownership.dart';
import 'no_project_dialog.dart';
import 'project_report.dart';
import 'report_action.dart';
import 'report_fonts.dart';

/// The report of the project on screen, from its own numbers.
Future<List<int>> buildProjectReport() async {
  final fonts = await ReportFonts.load();
  final data = projectReportData();
  return ProjectReport(
    data: data,
    faces: ReportFaces(
      latin: fonts.latin,
      bold: fonts.bold,
      arabic: fonts.arabic,
    ),
  ).build().save();
}

/// The sheet's own building: 15 x 12 m, five floors, a 140 mm slab.
///
/// The sheet's take-off numbers belong to that building and to no other, so the
/// page prints them only when the project on screen is that building. Widening
/// this condition without widening the sheet's numbers would print one
/// building's take-off on another building's report, which is worse than
/// printing no comparison at all.
const double _sheetWidthM = 15.0;
const double _sheetDepthM = 12.0;
const int _sheetFloors = 5;
const double _sheetSlabThicknessM = 0.14;

/// `الكميات BOQ!D15`: slab + beams + columns + footings + tie beams, before
/// waste. And D17, the same with the sheet's 3 % waste and its pile cap.
const double _sheetConcreteM3 = 275.01;
const double _sheetConcreteWithWasteM3 = 292.14;

/// True only on the sheet's own building, within a millimetre and a half-floor
/// of it. Not a tolerance for "close enough": a project that is not this
/// building gets no comparison line.
bool isSheetBuilding(BuildingModel m) =>
    (m.widthM - _sheetWidthM).abs() < 1e-6 &&
    (m.depthM - _sheetDepthM).abs() < 1e-6 &&
    m.floors == _sheetFloors &&
    (m.slabThicknessM - _sheetSlabThicknessM).abs() < 1e-6;

/// The sheet's take-off beside ours, or null when this is not the sheet's
/// building. Labelled as his, because a take-off from another workbook printed
/// on our page reads as ours.
String? sheetTakeoffNote(BuildingModel m) {
  if (!isSheetBuilding(m)) return null;
  return trf(
    'His own sheet\'s take-off on this same building is {0} m3 of concrete, or '
    '{1} m3 with its 3 % waste and its pile cap. That is his take-off, not this '
    'report\'s figure.',
    [
      _sheetConcreteM3.toStringAsFixed(2),
      _sheetConcreteWithWasteM3.toStringAsFixed(2),
    ],
  );
}

/// Everything the page prints, gathered from the project.
ProjectReportData projectReportData() {
  final state = AppState.instance;
  final cost = projectCost();
  final prices = projectPrices();
  // The six figures are the results board's own, and the steel is the bill's
  // total. The page and the screen therefore print one set of numbers: the
  // board is the object the tiles read, and the bill is what the steel line
  // prices. A project whose bill cannot be made prints the steel as not
  // computed and leaves it out of the total, rather than pricing a fragment.
  final board = cost.board;
  final bill = cost.steelBill;
  final fromBoard = board == null
      ? const MaterialQuantities(
          concreteM3: 0,
          steelTon: 0,
          cementBags: 0,
          sandM3: 0,
          dolomiteM3: 0,
          bricks: 0,
        )
      : MaterialQuantities.fromBoard(board);
  final material = MaterialCost.of(
    MaterialQuantities(
      concreteM3: fromBoard.concreteM3,
      steelTon: bill != null && bill.complete ? bill.computedKg / 1000 : 0,
      cementBags: fromBoard.cementBags,
      sandM3: fromBoard.sandM3,
      dolomiteM3: fromBoard.dolomiteM3,
      bricks: fromBoard.bricks,
    ),
    prices,
  );
  final unpriced = material.unpriced;
  return ProjectReportData(
    projectName: state.project?.name ?? tr('Default model (demo)'),
    date: DateTime.now(),
    lang: isArabic ? 'ar' : 'en',
    revision: state.project?.sourceBuild,
    isDemo: state.project == null,
    sections: [
      for (final section in projectDataSectionsForReport())
        ReportSection(section.$1, _withBoardFigures(section.$2, board, bill)),
    ],
    quantitiesNotes: _quantitiesNotes(cost, state.model),
    cost: material,
    costNote: unpriced.isEmpty
        ? null
        : trf('Not in the total, no price yet: {0}', [
            unpriced.map((i) => costItemName(i)).join(' · '),
          ]),
    ownershipAr: Ownership.copyrightAr,
    ownershipEn: Ownership.developedByEnLatin,
    productLine: Ownership.productLine,
  );
}

/// The sentences under the quantities table, in the reader's language: what the
/// steel figure is made of, what the brick line is, what the figure leaves out,
/// and - on the sheet's own building only - what his take-off gives for the
/// same building.
List<String> _quantitiesNotes(ProjectCost cost, BuildingModel model) => [
  if (cost.steelBill case final bill? when bill.complete) steelBillNote(bill),
  if (brickNote(cost.board) case final brick?) brick,
  if (cost.note case final omission?) omission,
  if (sheetTakeoffNote(model) case final sheet?) sheet,
];

/// What the steel figure is: the four parts of the bill, so a reader can see
/// that the number is not the designed bars alone.
String steelBillNote(SteelQuantity bill) => trf(
  'Steel {0} t is the bill: the designed bars {1} t, the laps {2} t, the '
  'anchored ends {3} t, and the {4} % waste {5} t.',
  [
    (bill.computedKg / 1000).toStringAsFixed(2),
    ((bill.designedKg ?? 0) / 1000).toStringAsFixed(2),
    ((bill.lapsKg ?? 0) / 1000).toStringAsFixed(2),
    ((bill.anchorageKg ?? 0) / 1000).toStringAsFixed(2),
    (100 * ((bill.wasteKg ?? 0) / ((bill.designedKg ?? 1)))).toStringAsFixed(0),
    ((bill.wasteKg ?? 0) / 1000).toStringAsFixed(2),
  ],
);

/// The brick line's own sentence: the count, the wall split and what the mortar
/// share is. The share is the takeoff's arithmetic - mortar volume over wall
/// volume - and not a percentage anybody chose, so the page says which it is.
///
/// The sentence is written in the reader's language with the numbers as slots:
/// an English "79 % external" pasted into an Arabic line puts the Latin run in
/// the wrong place and reverses it, which is the defect the sheets were fixed
/// for once already.
String? brickNote(QuantityBoard? board) {
  final brick = board?.tile('brick');
  final share = board?.brickExternalShare;
  if (board == null || brick == null || !brick.computed || share == null) {
    return null;
  }
  final mortar = board.mortarShare;
  return trf(
    'Bricks {0} - {1} % external walls{2}. The mortar share is the takeoff\'s '
    'own: mortar volume over wall volume, not a chosen percentage.',
    [
      brick.value!.toStringAsFixed(0),
      (100 * share).toStringAsFixed(0),
      mortar == null
          ? ''
          : ' · ${(100 * mortar).toStringAsFixed(0)} % mortar joints',
    ],
  );
}

/// The steel row, carrying the bill instead of the designed fold.
///
/// The sheet's row is the schedule's designed steel, which is the right number
/// for a bar list and not the number a price is built on: it has no laps, no
/// anchored ends and no waste. The report replaces that one row's value with the
/// bill's total, and prints «not computed» with the missing part named when the
/// bill cannot be made. Every other row is the sheet's own, unchanged.
List<ReportRow> _withBoardFigures(
  List<ReportRow> rows,
  QuantityBoard? board,
  SteelQuantity? bill,
) {
  if (board == null) return rows;
  // The quantities section is the only one that carries a ton row and a bag
  // row; the sections above it are the project's own data. Everywhere else the
  // rows are left exactly as the sheet prints them.
  final isQuantities =
      rows.any((r) => r.unit == 'ton') && rows.any((r) => r.unit == 'bag');
  if (!isQuantities) return rows;

  double? v(String key) => board.tile(key)?.value;
  String num(double? x, int places) =>
      x == null ? tr('not computed') : x.toStringAsFixed(places);

  // The three cubic-metre rows in the section's own order: concrete, then the
  // two aggregates. The ton, bag and piece rows are identified by their unit,
  // which no other row in the section carries.
  final cubic = [v('concrete'), v('sand'), v('gravel')];
  var cubicAt = 0;
  return [
    for (final row in rows)
      switch (row.unit) {
        'ton' => ReportRow(
          row.label,
          bill != null && bill.complete
              ? (bill.computedKg / 1000).toStringAsFixed(2)
              : tr('not computed'),
          unit: row.unit,
        ),
        'bag' => ReportRow(row.label, num(v('cement'), 2), unit: row.unit),
        'pcs' => ReportRow(row.label, num(v('brick'), 0), unit: row.unit),
        'm3' => ReportRow(
          row.label,
          num(cubicAt < cubic.length ? cubic[cubicAt++] : null, 2),
          unit: row.unit,
        ),
        _ => row,
      },
  ];
}

/// The project data sheet's sections as the page prints them: a title and its
/// label/value rows. The screen and the page read the same function, so a
/// number the sheet shows cannot be missing from the report.
List<(String, List<ReportRow>)> projectDataSectionsForReport() {
  // The sheet prints the beam width on its own, with no depth beside it, and a
  // section named by half of itself is a section a reader has to complete from
  // somewhere else. The page names it the way the screen's key does: the width
  // he entered by the depth the beam engine designed for the deepest line.
  final depthMm = AppState.instance.model.beamDepthM * 1000;
  final widthLabel = tr('Beam width');
  return [
    for (final section in projectDataSections())
      (
        section.title,
        [
          for (final line in section.lines)
            line.label == widthLabel && line.unit == 'mm'
                ? ReportRow(
                    tr('Beam section'),
                    beamSectionValue(line.value, depthMm),
                    unit: line.unit,
                  )
                : ReportRow(line.label, line.value, unit: line.unit),
        ],
      ),
  ];
}

/// The width he entered, then the depth the beam engine designed. The width is
/// the row's own value, so a project that has not entered one keeps its
/// "missing" row instead of borrowing the model's default: the only number the
/// page adds is the depth, and that one is the engine's.
String beamSectionValue(String width, double depthMm) =>
    '$width × ${depthMm.round()}';

/// The button itself: a dark primary button at the design's radius.
class ProjectReportButton extends StatefulWidget {
  const ProjectReportButton({super.key});

  @override
  State<ProjectReportButton> createState() => _ProjectReportButtonState();
}

class _ProjectReportButtonState extends State<ProjectReportButton> {
  bool _making = false;

  Future<void> _make() async {
    setState(() => _making = true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final name =
          AppState.instance.project?.name ?? tr('Default model (demo)');
      final saved = await ReportAction.save(
        fileName: ReportAction.fileName(tr('Project report'), name),
        build: buildProjectReport,
      );
      if (!saved.shared && mounted) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(
              tr('The file is saved, but the share sheet did not open'),
            ),
            content: SingleChildScrollView(
              child: SelectableText('${saved.path}\n\n${saved.shareError}'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(tr('Close')),
              ),
            ],
          ),
        );
      } else {
        messenger?.showSnackBar(
          SnackBar(content: Text(trf('Saved: {0}', [saved.path]))),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _making = false);
        await showExportFailure(
          context,
          e,
          title: tr('The report could not be made'),
        );
      }
    } finally {
      if (mounted) setState(() => _making = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: _making ? null : _make,
        icon: _making
            ? SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: p.surface,
                ),
              )
            : const Icon(Icons.picture_as_pdf_outlined, size: 18),
        label: Text(
          _making ? tr('Making the report…') : tr('Export the report'),
          style: const TextStyle(
            fontFamily: Type.ui,
            fontFamilyFallback: Type.arabicFallback,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: p.textPrimary,
          foregroundColor: p.surface,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }
}
