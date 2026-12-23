// A block of cells read straight out of the user's own file.
//
// Nothing here is computed: each row shows the value the file stored for that
// cell, labelled with the cell, or says "not stored" when the cell holds no
// value. This is the only way a file's numbers reach a screen, so a reader of
// the screen can always trace a number back to his workbook.

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

import '../eval/evaluator.dart';
import '../eval/graph.dart';
import '../eval/value.dart';
import '../eval/workbook_service.dart';
import 'sheet_scaffold.dart';

/// A sheet name in his file is written in Arabic and English. The screen is in
/// English, so the Latin half is shown and the Arabic is left to the workbook.
String latinOnly(String s) {
  final latin = s
      .replaceAll(
        RegExp(r'[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDFF\uFE70-\uFEFF]'),
        '',
      )
      .trim();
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
    this.labelCells = const {},
    this.unitCells = const {},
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

  /// The cell in his sheet that names a value, for a sheet whose labels sit
  /// beside the numbers. His own words are used, never an invented label.
  final Map<String, String> labelCells;

  /// The cell that carries a value's unit.
  final Map<String, String> unitCells;

  @override
  State<SheetStoredValues> createState() => _SheetStoredValuesState();
}

/// A value as the screen writes it: a whole number without decimals, anything
/// else to two places, a string as the sheet wrote it.
String _asText(V v) {
  if (v.k == VK.num) {
    final n = v.n!;
    return n == n.roundToDouble() ? n.toStringAsFixed(0) : n.toStringAsFixed(2);
  }
  if (v.k == VK.str) return v.s ?? '';
  return '';
}

/// Whether the file's formula produces something other than what it stored.
/// The workbook's own caches carry six decimals of a calculated number, so a
/// difference in the last places is rounding, not a disagreement.
bool _differs(V stored, V calculated) {
  if (stored.k == VK.num && calculated.k == VK.num) {
    final d = (stored.n! - calculated.n!).abs();
    return d > (stored.n!.abs() * 1e-6 + 1e-6);
  }
  return _asText(stored) != _asText(calculated);
}

class _SheetStoredValuesState extends State<SheetStoredValues> {
  Map<String, String>? _values;
  // Cells whose own formula produces a different value from the one stored,
  // and what it produces. The stored value stays the value on the screen.
  Map<String, String> _calculated = const {};
  Map<String, String> _labels = const {};
  Map<String, String> _units = const {};
  String? _error;
  int _foundRow = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      // Only this block's own sheet is read. His file is 15 MB with 29 sheets;
      // reading all of them to show one block is what made a phone sit on a
      // blank page while it worked.
      final wb = await WorkbookService.load(only: {widget.sheet});
      final sheetCells = wb.sheet(widget.sheet);
      final out = <String, String>{};
      var row = widget.row;
      final nameCol = widget.nameColumn;
      if (nameCol != null && widget.name != null) {
        // The row is the one whose name cell says this name. If his sheet has no
        // such row, nothing is shown rather than a guessed row.
        row = 0;
        for (final e in sheetCells.entries) {
          final m = RegExp('^$nameCol(\\d+)\$').firstMatch(e.key);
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
            _error =
                'no row named ${widget.name} in ${latinOnly(widget.sheet)}';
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
          out[ref] = n == n.roundToDouble()
              ? n.toStringAsFixed(0)
              : n.toStringAsFixed(2);
        } else if (v.k == VK.str) {
          out[ref] = v.s ?? '';
        } else {
          out[ref] = '';
        }
      }
      // The same cells, worked out by the file's own formulas. This is the one
      // place his formulas are evaluated, and the answer is used only to say
      // that the stored value and the formula disagree: the stored value keeps
      // its place on the screen, and nothing here replaces it.
      final calculated = <String, String>{};
      if (wb.storedOnly) {
        final shadow = Workbook(wb.sheets, wb.names);
        final ev = Evaluator(shadow, widget.sheet);
        for (final ref in out.keys) {
          final stored = sheetCells[ref]?.cached;
          if (stored == null || stored.k == VK.empty) continue;
          try {
            final c = ev.cell(widget.sheet, ref);
            if (_differs(stored, c)) calculated[ref] = _asText(c);
          } catch (_) {
            // A formula that cannot be worked out (a division by zero in the
            // sheet's chain, for one) says nothing on the screen. It stays in
            // the build log.
          }
        }
      }
      // A label or a unit his sheet keeps in another cell is read the same way
      // a value is: from the file, never invented here.
      String textOf(String ref) {
        final v = sheetCells[ref]?.cached;
        if (v == null) return '';
        return v.k == VK.str ? (v.s ?? '') : (v.k == VK.num ? _asText(v) : '');
      }

      final labels = <String, String>{};
      for (final e in widget.labelCells.entries) {
        final t = textOf(e.value);
        if (t.isNotEmpty) labels[e.key] = latinOnly(t);
      }
      final units = <String, String>{};
      for (final e in widget.unitCells.entries) {
        final t = textOf(e.value);
        if (t.isNotEmpty) units[e.key] = latinOnly(t);
      }

      if (!mounted) return;
      setState(() {
        _values = out;
        _labels = labels;
        _units = units;
        _calculated = calculated;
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(
          widget.title,
          trailing: _error != null
              ? 'could not be read'
              : widget.cells.isNotEmpty
              ? latinOnly(widget.sheet)
              : '${latinOnly(widget.sheet)} row ${_foundRow == 0 ? widget.row : _foundRow}',
        ),
        const SizedBox(height: 6),
        if (_error != null)
          Text(
            _error!,
            style: const TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: 11,
              color: Color(0xFFFFB4AB),
            ),
          )
        else if (values == null)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Text(
              'Reading your file...',
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 11,
                color: context.palette.muted,
              ),
            ),
          )
        else
          for (final e in values.entries)
            // A long stored string, such as a review sentence, is the sheet's own
            // wording and has to wrap: it is set as a block, not squeezed into a
            // number row.
            (e.value.length > 22 ||
                    e.value.contains(' ') ||
                    e.value.runes.any((r) => r > 0x2000))
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.labels[e.key] ??
                              _labels[e.key] ??
                              widget.labels[e.key.replaceAll(
                                RegExp(r'[0-9]'),
                                '',
                              )] ??
                              e.key,
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontFamilyFallback: ['NotoSansArabic'],
                            fontSize: 10,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w700,
                            color: context.palette.muted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          e.value.isEmpty ? 'not stored' : e.value,
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontFamilyFallback: const ['Roboto', 'Noto Sans'],
                            fontSize: 12,
                            height: 1.5,
                            color: e.value.isEmpty
                                ? context.palette.muted
                                : context.palette.ink,
                          ),
                        ),
                        if (_calculated[e.key] != null) ...[
                          const SizedBox(height: 6),
                          _CalcLine(_calculated[e.key]!),
                        ],
                        const SizedBox(height: 3),
                        Text(
                          e.key,
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontFamilyFallback: ['NotoSansArabic'],
                            fontSize: 9,
                            color: context.palette.mutedDeep,
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SheetValue(
                        label:
                            widget.labels[e.key] ??
                            _labels[e.key] ??
                            widget.labels[e.key.replaceAll(
                              RegExp(r'[0-9]'),
                              '',
                            )] ??
                            e.key,
                        value: e.value.isEmpty ? 'not stored' : e.value,
                        unit: _units[e.key] ?? '',
                        source: e.key,
                        valueColor: e.value.isEmpty ? context.palette.muted : null,
                      ),
                      if (_calculated[e.key] != null)
                        Padding(
                          padding: const EdgeInsets.only(left: 2, bottom: 8),
                          child: _CalcLine(_calculated[e.key]!),
                        ),
                    ],
                  ),
        if (values != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _calculated.isEmpty
                  ? 'Read from the workbook you opened. These are the values the file stored, not values the app worked out.'
                  : 'Read from the workbook you opened. These are the values the file stored, not values the app worked out. '
                        'Where a second value is shown, the file stores the first and the same cell\'s own formula produces the second; '
                        'the file\'s saved values may be older than its formulas.',
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 10,
                height: 1.45,
                color: context.palette.fill.withValues(alpha: 0.42),
              ),
            ),
          ),
      ],
    );
  }
}

/// One line under a stored value: what the same cell's own formula produces.
/// It states the second value and leaves the reader to see the difference; it
/// does not say which one is right.
class _CalcLine extends StatelessWidget {
  const _CalcLine(this.value);
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'SAME CELL, CALCULATED',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 8,
            letterSpacing: 1.1,
            fontWeight: FontWeight.w700,
            color: Color(0xFF8CA0B8),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['Roboto', 'Noto Sans'],
              fontSize: 11,
              height: 1.4,
              color: context.palette.inkSoft,
            ),
          ),
        ),
      ],
    );
  }
}
