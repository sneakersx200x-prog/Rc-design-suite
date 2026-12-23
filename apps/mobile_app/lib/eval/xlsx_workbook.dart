// Read the user's own workbook, in the app, with no build step in between.
//
// An .xlsx is a zip of XML. This reads the parts the app needs: the sheet names,
// the defined names, the shared strings, and for each sheet the cells with the
// value the file stored and the formula if the cell has one.
//
// What it does NOT do is calculate. A formula is carried as text and never
// evaluated: the number a screen shows from a file is the number the file held
// when it was saved, and a cell with no stored value stays missing rather than
// being worked out. That is deliberate. A wrong formula here would appear as a
// plausible number, which is the one failure this app must never have.
//
// The result is the same Workbook the compiled asset produces, so every screen
// reads a file exactly as it read the asset.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'graph.dart';
import 'value.dart';

class XlsxWorkbook {
  XlsxWorkbook._();

  /// Read a workbook from disk. [only] limits the sheets decoded, for screens
  /// that touch one sheet.
  static Future<Workbook> load(String path, {Set<String>? only}) async {
    // Read from the file as a stream, not from a byte array. Decoding the whole
    // archive into memory first costs 165 MB on his file before a single cell
    // is read: every part decompressed at once. Streamed, a part is
    // decompressed when it is asked for and released when it has been read, so
    // the peak is one part rather than all 111.
    final archive = ZipDecoder().decodeStream(InputFileStream(path));
    try {
      return _fromArchive(archive, only: only);
    } finally {
      archive.clearSync();
    }
  }

  static Workbook fromBytes(Uint8List bytes, {Set<String>? only}) {
    final archive = ZipDecoder().decodeBytes(bytes, verify: false);
    try {
      return _fromArchive(archive, only: only);
    } finally {
      archive.clearSync();
    }
  }

  static Workbook _fromArchive(Archive archive, {Set<String>? only}) {

    // The bytes are read in place, not copied: on his file the parts are 152 MB
    // uncompressed and a copy of each one doubles the peak for no reason.
    Uint8List? part(String name) {
      for (final f in archive.files) {
        if (f.name == name && f.isFile) {
          return f.readBytes();
        }
      }
      return null;
    }

    // A part is released as soon as the text has been taken out of it. The
    // archive holds every part decoded at once - 152 MB on his file - and the
    // parse only ever needs one part at a time, so holding them all until the
    // end is memory that is never used. This is what took one open of his
    // workbook from about 580 MB to the number printed in the test that guards
    // it.
    void release(String name) {
      for (final f in archive.files) {
        if (f.name == name && f.isFile) {
          f.closeSync();
          return;
        }
      }
    }

    final wbXml = part('xl/workbook.xml');
    if (wbXml == null) {
      throw const FormatException(
        'this file is not a workbook: xl/workbook.xml is missing',
      );
    }
    final wbText = utf8.decode(wbXml, allowMalformed: true);
    release('xl/workbook.xml');

    // Sheet name to part name, through the relationship ids.
    final relsText = utf8.decode(
      part('xl/_rels/workbook.xml.rels') ?? Uint8List(0),
      allowMalformed: true,
    );
    release('xl/_rels/workbook.xml.rels');
    final relTarget = <String, String>{};
    for (final m in RegExp(r'<Relationship\b[^>]*>').allMatches(relsText)) {
      final tag = m.group(0)!;
      final id = _attr(tag, 'Id');
      final target = _attr(tag, 'Target');
      if (id != null && target != null) relTarget[id] = target;
    }

    final sheetPart = <String, String>{};
    for (final m in RegExp(r'<sheet\b[^>]*>').allMatches(wbText)) {
      final tag = m.group(0)!;
      final name = _attr(tag, 'name');
      final rid = _attr(tag, 'r:id');
      if (name == null || rid == null) continue;
      final target = relTarget[rid];
      if (target == null) continue;
      final clean = target.startsWith('/') ? target.substring(1) : 'xl/$target';
      sheetPart[_unescape(name)] = clean.replaceAll('xl/../', '');
    }

    final names = <String, String>{};
    for (final m in RegExp(
      r'<definedName\b[^>]*>([\s\S]*?)</definedName>',
    ).allMatches(wbText)) {
      final tag = m.group(0)!;
      final name = _attr(tag, 'name');
      if (name == null) continue;
      names[name] = _unescape(m.group(1)!.trim());
    }

    // The shared strings are 20 MB in his file and a phone does not have the
    // time to turn all 36,850 of them into Dart strings for a screen that shows
    // forty cells. The table is indexed once, cheaply, and a string is built
    // only when a cell asks for it.
    final sstBytes = part('xl/sharedStrings.xml');
    _SstTable? table;
    _SstTable sst() => table ??= _SstTable(sstBytes ?? Uint8List(0));

    final sheets = <String, Map<String, Cell>>{};
    for (final entry in sheetPart.entries) {
      if (only != null && !only.contains(entry.key)) continue;
      final partBytes = part(entry.value);
      if (partBytes == null) continue;
      sheets[entry.key] = _cells(
        _stripPrefixes(utf8.decode(partBytes, allowMalformed: true)),
        sst,
      );
      release(entry.value);
    }

    // Nothing in the archive is needed once the cells are built.
    archive.clearSync();
    return Workbook(sheets, names, storedOnly: true);
  }

  /// Some writers put a namespace prefix on every element (`<ns0:si>`), and a
  /// reader that looks for `<si>` then finds nothing and every text cell in the
  /// file reads as empty. The prefix is dropped here, before anything else
  /// looks at the text. Attribute names such as `r:id` are left alone: only a
  /// tag that opens a name is rewritten.
  static String _stripPrefixes(String xml) => xml.replaceAllMapped(
    RegExp(r'<(/?)([A-Za-z_][\w.-]*):'),
    (m) => '<${m.group(1) ?? ''}',
  );

  static Map<String, Cell> _cells(String xml, _SstTable Function() sst) {
    final out = <String, Cell>{};
    for (final m in RegExp(
      r'<c\b([^>]*?)(?:/>|>([\s\S]*?)</c>)',
    ).allMatches(xml)) {
      final attrs = m.group(1) ?? '';
      final body = m.group(2) ?? '';
      final ref = _attr(attrs, 'r');
      if (ref == null) continue;
      final type = _attr(attrs, 't');
      final formula = RegExp(r'<f\b[^>]*>([\s\S]*?)</f>')
          .firstMatch(body)
          ?.group(1);

      String? raw;
      final vm = RegExp(r'<v>([\s\S]*?)</v>').firstMatch(body);
      if (vm != null) {
        raw = vm.group(1);
      } else if (type == 'inlineStr') {
        final im = RegExp(r'<is>([\s\S]*?)</is>').firstMatch(body);
        if (im != null) {
          raw = RegExp(r'<t[^>]*>([\s\S]*?)</t>')
              .allMatches(im.group(1)!)
              .map((t) => t.group(1)!)
              .join();
        }
      }

      V value = const V.empty();
      if (raw != null) {
        switch (type) {
          case 's':
            final i = int.tryParse(raw);
            final t = (i == null || i < 0) ? null : sst().at(i);
            value = t == null ? const V.empty() : V.str(t);
            break;
          case 'str':
          case 'inlineStr':
            value = V.str(_unescape(raw));
            break;
          case 'b':
            value = V.boolean(raw == '1' || raw.toLowerCase() == 'true');
            break;
          case 'e':
            value = V.str(raw); // an error the file already carries
            break;
          default:
            final d = double.tryParse(raw);
            value = d == null ? V.str(_unescape(raw)) : V.num(d);
        }
      }
      // A cell that holds nothing and computes nothing is not stored. His file
      // is mostly formatting: tens of thousands of <c> elements carry a style
      // and no value, and one object per one of them was most of what a phone
      // held for a workbook it never asked a question about. A missing cell
      // answers empty, which is exactly what an empty cell answered before.
      if (formula == null && value.k == VK.empty) continue;
      out[ref] = Cell(formula == null ? null : _unescape(formula), value);
    }
    return out;
  }

  static String? _attr(String tag, String name) {
    final m = RegExp('$name="([^"]*)"').firstMatch(tag);
    return m?.group(1);
  }

  static String _unescape(String s) => s
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAll('&#10;', '\n')
      .replaceAll('&amp;', '&');
}

/// The shared-string table of a workbook, resolved on demand.
///
/// Building every string up front is what a phone cannot afford on his 20 MB
/// table: it is a hundred times more text than any screen shows. The table
/// records where each entry starts with a plain scan of the bytes, and turns an
/// entry into a string only when a cell refers to it, caching what it builds.
///
/// It works on the UTF-8 bytes, not on a decoded String. Decoding the table
/// whole and then copying it to strip the namespace prefixes cost about 170 MB
/// on his file - two full copies of a twenty-one million character document -
/// before a single cell was read. An entry is now decoded when it is asked for,
/// which is the only time anything needs to be a String at all.
class _SstTable {
  _SstTable(this.bytes) {
    var i = _find(bytes, '<si>', 0);
    while (i >= 0) {
      _starts.add(i);
      i = _find(bytes, '<si>', i + 4);
    }
    if (_starts.isEmpty) {
      // A writer that prefixes every element: <ns0:si>. The scan above finds
      // nothing, so the entries are located by the closing form instead.
      var k = _find(bytes, ':si>', 0);
      while (k >= 0) {
        _starts.add(k - 1);
        k = _find(bytes, ':si>', k + 4);
      }
    }
  }

  final Uint8List bytes;
  final List<int> _starts = [];
  final Map<int, String> _built = {};

  static int _find(Uint8List hay, String needle, int from) {
    final n = needle.codeUnits;
    outer:
    for (var i = from; i <= hay.length - n.length; i++) {
      for (var k = 0; k < n.length; k++) {
        if (hay[i + k] != n[k]) continue outer;
      }
      return i;
    }
    return -1;
  }

  String? at(int index) {
    if (index < 0 || index >= _starts.length) return null;
    final cached = _built[index];
    if (cached != null) return cached;
    final start = _starts[index];
    final end = _find(bytes, 'si>', start);
    if (end < 0) return null;
    final body = XlsxWorkbook._stripPrefixes(
      utf8.decode(bytes.sublist(start, end + 3), allowMalformed: true),
    );
    final buf = StringBuffer();
    var t = body.indexOf('<t');
    while (t >= 0) {
      final open = body.indexOf('>', t);
      if (open < 0) break;
      final close = body.indexOf('</t>', open);
      if (close < 0) break;
      buf.write(XlsxWorkbook._unescape(body.substring(open + 1, close)));
      t = body.indexOf('<t', close);
    }
    final value = buf.toString();
    _built[index] = value;
    return value;
  }
}
