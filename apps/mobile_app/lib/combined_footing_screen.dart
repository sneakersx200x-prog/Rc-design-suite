import 'package:material_ui/material_ui.dart';

import 'design/sheet_scaffold.dart';
import 'design/sheet_stored_values.dart';
import 'design/tokens.dart';
import 'eval/value.dart';
import 'eval/workbook_service.dart';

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
      final wb = await WorkbookService.load();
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
    if (v.startsWith('FAIL')) return MColors.fail;
    return MColors.review;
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
      children: [
        SectionLabel('VERDICT', trailing: 'cell C4, as the sheet writes it'),
        const SizedBox(height: 10),
        _VerdictCard(
          text: _verdict.isEmpty ? 'The sheet returned no verdict for this design.' : _verdict,
          label: _verdictLabel,
          tone: _tone,
          loaded: _loaded,
        ),
        const SizedBox(height: 18),
        _block('COLUMNS AND LOAD', const [
          'C7', 'C8', 'C9', 'C10', 'C11', 'C12', 'C13', 'C14',
        ]),
        _block('SOIL AND MATERIALS', const [
          'C16', 'C17', 'C18', 'C19', 'C20', 'C21', 'C22', 'C23', 'C24',
        ]),
        _block('FOOTING AND DETAILS', const [
          'C26', 'C27', 'C28', 'C29', 'C30', 'C31', 'C32', 'C33', 'C34', 'C35',
        ]),
        _block('VALIDATION', const [
          'C37', 'C38', 'C39', 'C40', 'C41', 'C42', 'C43', 'C44', 'C45',
        ]),
        const SizedBox(height: 4),
        const Text(
          'The app has no combined-footing calculation of its own. Every number on this screen is a value his file stored, '
          'shown with the cell it came from, and nothing here was worked out by the app.',
          style: TextStyle(fontFamily: 'Manrope', fontSize: 10, height: 1.45, color: Color(0xFF7E93AA)),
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
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
          const SizedBox(height: 8),
          // His verdict line is Arabic with numbers inside it. Set in the
          // direction he wrote it, or the numbers jump out of their places.
          Directionality(
            textDirection: TextDirection.rtl,
            child: Text(label,
                textAlign: TextAlign.right,
                style: const TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: ['Roboto', 'Noto Sans'],
                    fontSize: 10.5,
                    height: 1.5,
                    color: Color(0xFF9FB3C8))),
          ),
        ],
        const SizedBox(height: 6),
        const Text('C4 his status, B5 his verdict line, exactly as his sheet writes them',
            style: TextStyle(fontFamily: 'Manrope', fontSize: 9, color: Color(0xFF5F7590))),
      ]),
    );
  }
}
