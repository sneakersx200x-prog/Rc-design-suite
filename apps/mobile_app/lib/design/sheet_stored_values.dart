// A block of cells read straight out of the user's own file.
//
// Nothing here is computed: each row shows the value the file stored for that
// cell, labelled with the cell, or says "not stored" when the cell holds no
// value. This is the only way a file's numbers reach a screen, so a reader of
// the screen can always trace a number back to his workbook.

import 'package:material_ui/material_ui.dart';

import '../eval/value.dart';
import '../eval/workbook_service.dart';
import 'sheet_scaffold.dart';

/// A sheet name in his file is written in Arabic and English. The screen is in
/// English, so the Latin half is shown and the Arabic is left to the workbook.
String latinOnly(String s) {
  final latin = s.replaceAll(RegExp(r'[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDFF\uFE70-\uFEFF]'), '').trim();
  return latin.isEmpty ? s : latin;
}

class SheetStoredValues extends StatefulWidget {
  const SheetStoredValues({
    super.key,
    required this.sheet,
    this.row = 0,
    this.refs = const [],
    this.cells = const [],
    this.nameColumn,
    this.name,
    this.title = 'FROM YOUR FILE',
    this.labels = const {},
  });

  /// The sheet in his workbook, exactly as it is named there.
  final String sheet;

  /// The row these cells belong to.
  final int row;

  /// Columns to show, in order.
  final List<String> refs;

  /// Whole cell references, for a sheet whose values are not on one row.
  final List<String> cells;

  /// When the row is found by name rather than by number: the column that holds
  /// the name in his sheet, and the name to look for.
  final String? nameColumn;
  final String? name;

  /// A short name per column, when one is known. A column with no name shows
  /// its own cell reference rather than an invented one.
  final Map<String, String> labels;

  final String title;

  @override
  State<SheetStoredValues> createState() => _SheetStoredValuesState();
}

class _SheetStoredValuesState extends State<SheetStoredValues> {
  Map<String, String>? _values;
  String? _error;
  int _foundRow = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      // The whole workbook was read when the file was opened, so this is a
      // cache lookup, not a second parse of a 15 MB file.
      final wb = await WorkbookService.load();
      final sheetCells = wb.sheet(widget.sheet);
      final out = <String, String>{};
      var row = widget.row;
      final nameCol = widget.nameColumn;
      if (nameCol != null && widget.name != null) {
        // The row is the one whose name cell says this name. If his sheet has no
        // such row, nothing is shown rather than a guessed row.
        row = 0;
        for (final e in sheetCells.entries) {
          final m = RegExp('^${nameCol}(\\d+)\$').firstMatch(e.key);
          if (m == null) continue;
          if ((e.value.cached.s ?? '') == widget.name) {
            row = int.parse(m.group(1)!);
            break;
          }
        }
        if (row == 0) {
          if (!mounted) return;
          setState(() {
            _values = const {};
            _error = 'no row named ${widget.name} in ${latinOnly(widget.sheet)}';
          });
          return;
        }
      }
      final wanted = widget.cells.isNotEmpty
          ? widget.cells
          : [for (final col in widget.refs) '$col$row'];
      for (final ref in wanted) {
        final v = sheetCells[ref]?.cached;
        if (v == null) {
          out[ref] = '';
          continue;
        }
        if (v.k == VK.num) {
          final n = v.n!;
          out[ref] = n == n.roundToDouble() ? n.toStringAsFixed(0) : n.toStringAsFixed(2);
        } else if (v.k == VK.str) {
          out[ref] = v.s ?? '';
        } else {
          out[ref] = '';
        }
      }
      if (!mounted) return;
      setState(() {
        _values = out;
        _foundRow = row;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    // With no file open there is nothing of his to show, and the asset is not
    // his file: the block stays out rather than wearing the wrong label.
    if (WorkbookService.source == null) return const SizedBox.shrink();
    final values = _values;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionLabel(widget.title,
          trailing: _error != null
              ? 'could not be read'
              : widget.cells.isNotEmpty
                  ? latinOnly(widget.sheet)
                  : '${latinOnly(widget.sheet)} row ${_foundRow == 0 ? widget.row : _foundRow}'),
      const SizedBox(height: 6),
      if (_error != null)
        Text(_error!, style: const TextStyle(fontFamily: 'Manrope', fontSize: 11, color: Color(0xFFFFB4AB)))
      else if (values == null)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 10),
          child: Text('Reading your file...',
              style: TextStyle(fontFamily: 'Manrope', fontSize: 11, color: Color(0xFF9FB3C8))),
        )
      else
        for (final e in values.entries)
          // A long stored string, such as a review sentence, is the sheet's own
          // wording and has to wrap: it is set as a block, not squeezed into a
          // number row.
          (e.value.length > 22 || e.value.contains(' ') || e.value.runes.any((r) => r > 0x2000))
              ? Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(widget.labels[e.key] ?? widget.labels[e.key.replaceAll(RegExp(r'[0-9]'), '')] ?? e.key,
                        style: const TextStyle(
                            fontFamily: 'Manrope',
                            fontSize: 10,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF7E93AA))),
                    const SizedBox(height: 4),
                    Text(e.value.isEmpty ? 'not stored' : e.value,
                        style: TextStyle(
                            fontFamily: 'Manrope',
                            fontFamilyFallback: const ['Roboto', 'Noto Sans'],
                            fontSize: 12,
                            height: 1.5,
                            color: e.value.isEmpty ? const Color(0xFF7E93AA) : Colors.white)),
                    const SizedBox(height: 3),
                    Text(e.key,
                        style: const TextStyle(fontFamily: 'Manrope', fontSize: 9, color: Color(0xFF5F7590))),
                  ]),
                )
              : SheetValue(
                  label: widget.labels[e.key] ?? widget.labels[e.key.replaceAll(RegExp(r'[0-9]'), '')] ?? e.key,
                  value: e.value.isEmpty ? 'not stored' : e.value,
                  unit: '',
                  source: e.key,
                  valueColor: e.value.isEmpty ? const Color(0xFF7E93AA) : null,
                ),
      if (values != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            'Read from the workbook you opened. These are the values the file stored, not values the app worked out.',
            style: TextStyle(
                fontFamily: 'Manrope', fontSize: 10, height: 1.45, color: Colors.white.withValues(alpha: 0.42)),
          ),
        ),
    ]);
  }
}
