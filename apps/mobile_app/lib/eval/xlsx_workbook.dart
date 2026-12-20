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
    final file = File(path);
    final bytes = await file.readAsBytes();
    return fromBytes(bytes, only: only);
  }

  static Workbook fromBytes(Uint8List bytes, {Set<String>? only}) {
    final archive = ZipDecoder().decodeBytes(bytes, verify: false);

    Uint8List? part(String name) {
      for (final f in archive.files) {
        if (f.name == name && f.isFile) return Uint8List.fromList(f.content as List<int>);
      }
      return null;
    }

    final wbXml = part('xl/workbook.xml');
    if (wbXml == null) {
      throw const FormatException('this file is not a workbook: xl/workbook.xml is missing');
    }
    final wbText = utf8.decode(wbXml, allowMalformed: true);

    // Sheet name to part name, through the relationship ids.
    final relsText = utf8.decode(part('xl/_rels/workbook.xml.rels') ?? Uint8List(0), allowMalformed: true);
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
    for (final m in RegExp(r'<definedName\b[^>]*>([\s\S]*?)</definedName>').allMatches(wbText)) {
      final tag = m.group(0)!;
      final name = _attr(tag, 'name');
      if (name == null) continue;
      names[name] = _unescape(m.group(1)!.trim());
    }

    final sst = <String>[];
    final sstBytes = part('xl/sharedStrings.xml');
    if (sstBytes != null) {
      final sstText = _stripPrefixes(utf8.decode(sstBytes, allowMalformed: true));
      for (final m in RegExp(r'<si>([\s\S]*?)</si>').allMatches(sstText)) {
        final body = m.group(1)!;
        final buf = StringBuffer();
        for (final t in RegExp(r'<t[^>]*>([\s\S]*?)</t>').allMatches(body)) {
          buf.write(_unescape(t.group(1)!));
        }
        sst.add(buf.toString());
      }
    }

    final sheets = <String, Map<String, Cell>>{};
    for (final entry in sheetPart.entries) {
      if (only != null && !only.contains(entry.key)) continue;
      final partBytes = part(entry.value);
      if (partBytes == null) continue;
      sheets[entry.key] = _cells(_stripPrefixes(utf8.decode(partBytes, allowMalformed: true)), sst);
    }

    return Workbook(sheets, names, storedOnly: true);
  }

  /// Some writers put a namespace prefix on every element (`<ns0:si>`), and a
  /// reader that looks for `<si>` then finds nothing and every text cell in the
  /// file reads as empty. The prefix is dropped here, before anything else
  /// looks at the text. Attribute names such as `r:id` are left alone: only a
  /// tag that opens a name is rewritten.
  static String _stripPrefixes(String xml) =>
      xml.replaceAllMapped(RegExp(r'<(/?)([A-Za-z_][\w.-]*):'), (m) => '<${m.group(1) ?? ''}');

  static Map<String, Cell> _cells(String xml, List<String> sst) {
    final out = <String, Cell>{};
    for (final m in RegExp(r'<c\b([^>]*?)(?:/>|>([\s\S]*?)</c>)').allMatches(xml)) {
      final attrs = m.group(1) ?? '';
      final body = m.group(2) ?? '';
      final ref = _attr(attrs, 'r');
      if (ref == null) continue;
      final type = _attr(attrs, 't');
      final formula = RegExp(r'<f\b[^>]*>([\s\S]*?)</f>').firstMatch(body)?.group(1);

      String? raw;
      final vm = RegExp(r'<v>([\s\S]*?)</v>').firstMatch(body);
      if (vm != null) {
        raw = vm.group(1);
      } else if (type == 'inlineStr') {
        final im = RegExp(r'<is>([\s\S]*?)</is>').firstMatch(body);
        if (im != null) {
          raw = RegExp(r'<t[^>]*>([\s\S]*?)</t>').allMatches(im.group(1)!).map((t) => t.group(1)!).join();
        }
      }

      V value = const V.empty();
      if (raw != null) {
        switch (type) {
          case 's':
            final i = int.tryParse(raw);
            value = (i != null && i >= 0 && i < sst.length) ? V.str(sst[i]) : const V.empty();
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
