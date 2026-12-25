// The export button on the project data sheet.
//
// It builds the same page the headless preview builds - one report class, so
// the file he sends and the file a reviewer opens are the same code - and hands
// it to the phone's own share sheet through ReportAction, which is the path
// that already writes into the app's reports folder.

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../design/project_data_screen.dart' show projectDataSections;
import '../design/system/tokens.dart';
import '../l10n.dart';
import '../materials/cost_card.dart';
import '../materials/material_cost.dart';
import '../materials/quantity_board.dart';
import '../materials/project_cost.dart';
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

/// Everything the page prints, gathered from the project.
ProjectReportData projectReportData() {
  final state = AppState.instance;
  final cost = projectCost();
  final prices = projectPrices();
  final material =
      cost.withPrices(prices) ??
      MaterialCost.of(
        const MaterialQuantities(
          concreteM3: 0,
          steelTon: 0,
          cementBags: 0,
          sandM3: 0,
          dolomiteM3: 0,
          bricks: 0,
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
        ReportSection(section.$1, section.$2),
    ],
    quantitiesNote: brickNote(cost.board),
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

/// The project data sheet's sections as the page prints them: a title and its
/// label/value rows. The screen and the page read the same function, so a
/// number the sheet shows cannot be missing from the report.
List<(String, List<ReportRow>)> projectDataSectionsForReport() {
  return [
    for (final section in projectDataSections())
      (
        section.title,
        [
          for (final line in section.lines)
            ReportRow(line.label, line.value, unit: line.unit),
        ],
      ),
  ];
}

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
