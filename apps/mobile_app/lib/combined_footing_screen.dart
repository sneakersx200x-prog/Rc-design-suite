import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'bar_schedules.dart';
import 'combined_footing_engine.dart';
import 'design/bar_schedule_table.dart';
import 'design/sheet_scaffold.dart';
import 'report/combined_footing_pdf.dart';
import 'report/export_button.dart';
import 'design/sheet_stored_values.dart';
import 'design/tokens.dart';
import 'eval/value.dart';
import 'eval/workbook_service.dart';
import 'l10n.dart';

// ---- combined footing -----------------------------------------------------
// His Combined Footing sheet is one design, not a table: the value in column C,
// the unit in D, and his own description in E. So this screen is that sheet,
// section by section, every number labelled with the cell it came from.
//
// The app has no combined-footing calculation of its own. Nothing here is
// worked out by the app, and the screen says so rather than leaving a reader to
// assume the numbers are ours.
class CombinedFootingScreen extends StatefulWidget {
  const CombinedFootingScreen({super.key});

  @override
  State<CombinedFootingScreen> createState() => _CombinedFootingScreenState();
}

class _CombinedFootingScreenState extends State<CombinedFootingScreen> {
  static const String sheetName = 'قاعدة مشتركة Combined Footing';

  String _verdict = '';
  String _verdictLabel = '';
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final wb = await WorkbookService.load(only: {sheetName});
      final cells = wb.sheet(sheetName);
      final v = cells['C4']?.cached;
      final l = cells['B5']?.cached;
      if (!mounted) return;
      setState(() {
        _verdict = v != null && v.k == VK.str ? (v.s ?? '') : '';
        _verdictLabel = l != null && l.k == VK.str ? (l.s ?? '') : '';
        _loaded = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loaded = true);
    }
  }

  /// His word decides the colour. Nothing is a pass unless the sheet says so.
  Color get _tone {
    final v = _verdict.toUpperCase();
    if (v.startsWith('PASS')) return MColors.blue500;
    if (v.startsWith('FAIL')) return Sheet.p.fail;
    return Sheet.p.review;
  }

  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      title: 'Combined footing',
      subtitle: 'FOOTINGS / COMBINED',
      stateWord: _verdict.isEmpty ? 'REVIEW' : _verdict,
      stateColor: _tone,
      tabs: const ['DESIGN'],
      tabIndex: 0,
      onTab: (_) {},
      actions: [
        ExportPdfButton(
          member: 'Combined footing',
          project: AppState.instance.projectName,
          build: (name, isDemo) => CombinedFootingPdfReport(
            projectName: name,
            revision: 'A',
            date: DateTime.now(),
            design: CombinedFootingDesign(const CombinedFootingInput()),
            isDemo: isDemo,
          ).build(),
        ),
      ],
      children: [
        SectionLabel(
          tr('VERDICT'),
          trailing: tr('cell C4, as the sheet writes it'),
        ),
        const SizedBox(height: 10),
        _VerdictCard(
          text: _verdict.isEmpty
              ? tr('The sheet returned no verdict for this design.')
              : _verdict,
          label: _verdictLabel,
          tone: _tone,
          loaded: _loaded,
        ),
        const SizedBox(height: 18),
        _block('COLUMNS AND LOAD', const [
          'C7',
          'C8',
          'C9',
          'C10',
          'C11',
          'C12',
          'C13',
          'C14',
        ]),
        _block('SOIL AND MATERIALS', const [
          'C16',
          'C17',
          'C18',
          'C19',
          'C20',
          'C21',
          'C22',
          'C23',
          'C24',
        ]),
        _block('FOOTING AND DETAILS', const [
          'C26',
          'C27',
          'C28',
          'C29',
          'C30',
          'C31',
          'C32',
          'C33',
          'C34',
          'C35',
        ]),
        _block('VALIDATION', const [
          'C37',
          'C38',
          'C39',
          'C40',
          'C41',
          'C42',
          'C43',
          'C44',
          'C45',
        ]),
        const SizedBox(height: 4),
        Text(
          tr(
            'The numbers on this screen are the values his file stored, shown with the cell they came from. The bar schedule below is not his: it is the app\'s combined-footing engine\'s, the same design the PDF exports, and every count in it comes from that engine.',
          ),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 10,
            height: 1.45,
            color: Sheet.p.muted,
          ),
        ),
        const SizedBox(height: 18),
        // The same six columns every other element prints, from the engine the
        // PDF already uses.
        ScheduleBlock(
          schedule: combinedFootingElementSchedule(
            CombinedFootingDesign(const CombinedFootingInput()),
          ),
        ),
      ],
    );
  }

  /// One section of his sheet: the heading in column B, then the values with the
  /// unit in D and his own description in E.
  Widget _block(String title, List<String> cells) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: SheetStoredValues(
        sheet: sheetName,
        title: title,
        cells: cells,
        labelCells: {for (final c in cells) c: 'E${c.substring(1)}'},
        unitCells: {for (final c in cells) c: 'D${c.substring(1)}'},
        labels: const {},
      ),
    );
  }
}

/// His verdict line, cut into the clauses he wrote, in his order. The four
/// ratios at the end become one line each; everything else keeps its place.
List<String> verdictLines(String text) {
  final parts = text.split(' | ');
  final lines = <String>[];
  var rest = parts;
  if (parts.length > 1 &&
      parts[1].trimLeft().toUpperCase().startsWith('VERDICT')) {
    lines.add('${parts[0]} | ${parts[1]}');
    rest = parts.sublist(2);
  }
  for (final p in rest) {
    for (final sub in p.split(' · ')) {
      final t = sub.trim();
      if (t.isNotEmpty) lines.add(t);
    }
  }
  return lines;
}

/// True when the clause is written in Arabic, so it is set right to left.
bool _isArabic(String s) => RegExp(r'[\u0600-\u06FF]').hasMatch(s);

class _Clause extends StatelessWidget {
  const _Clause(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final rtl = _isArabic(text);
    // Inside an Arabic clause, a number or a Latin word is isolated so it keeps
    // its own direction. Without this, "(6-7-3-2)" comes out "(2-3-7-6)".
    final shown = rtl
        ? text.replaceAllMapped(
            RegExp(r'[!-~]+'),
            (m) => '\u2068${m.group(0)!}\u2069',
          )
        : text;
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Directionality(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        child: Text(
          shown,
          textAlign: rtl ? TextAlign.right : TextAlign.left,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['Roboto', 'Noto Sans'],
            fontSize: 11,
            height: 1.5,
            color: Sheet.p.inkSoft,
          ),
        ),
      ),
    );
  }
}

class _VerdictCard extends StatelessWidget {
  const _VerdictCard({
    required this.text,
    required this.label,
    required this.tone,
    required this.loaded,
  });

  final String text;
  final String label;
  final Color tone;
  final bool loaded;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: tone.withValues(alpha: 0.10),
        border: Border.all(color: tone.withValues(alpha: 0.42)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            loaded ? text : 'Reading your file...',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['Roboto', 'Noto Sans'],
              fontSize: 14,
              height: 1.5,
              fontWeight: FontWeight.w700,
              color: tone,
            ),
          ),
          if (label.isNotEmpty) ...[
            const SizedBox(height: 10),
            // His verdict line is several clauses with Arabic, English and
            // numbers in it. Each clause keeps its own line and its own
            // direction, so a reader can run down it and stop at the one that
            // governs. Nothing is reworded, reordered or removed.
            for (final line in verdictLines(label)) _Clause(line),
          ],
          const SizedBox(height: 6),
          Text(
            tr(
              'C4 his status, B5 his verdict line, exactly as his sheet writes them',
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: 9,
              color: Sheet.p.mutedDeep,
            ),
          ),
        ],
      ),
    );
  }
}
