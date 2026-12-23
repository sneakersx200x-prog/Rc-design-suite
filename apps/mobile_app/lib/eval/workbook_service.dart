// Where the app gets the workbook from.
//
// The graph is a build artifact generated from the reference workbook inside
// the build job, bundled as an asset and never committed. Tests point at a
// generated copy on disk with WORKBOOK_GRAPH, so the same loader serves both.

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;

import 'graph.dart';
import 'xlsx_workbook.dart';

class WorkbookService {
  WorkbookService._();

  static Workbook? _cached;

  /// Set when the workbook on screen came from the user's own file rather than
  /// from the asset compiled into the build. The screens label their sources
  /// from this, so a number read out of a file never wears the same label as a
  /// number the app computed.
  static Object? source;

  /// Adopt a workbook read from somewhere else, such as the user's file.
  static void adopt(Workbook wb, {Object? source}) {
    _cached = wb;
    WorkbookService.source = source;
  }

  static void clear() {
    _cached = null;
    source = null;
  }

  static const String assetPath = 'assets/graph/workbook.graph.tsv.gz';

  /// The path of a generated graph on disk, when the caller has one. A test
  /// sets it; the app does not.
  static String? overridePath;

  /// The user's own workbook, when one has been opened. It wins over the asset,
  /// because the point of opening a file is to see that file's numbers.
  static String? filePath;

  static bool get isLoaded => _cached != null;

  static Future<Workbook> load({Set<String>? only}) async {
    final cached = _cached;
    if (cached != null && only == null) return cached;
    // A screen asks for the one sheet it draws. Sheets already read are kept and
    // the rest are added to them, so opening his 15 MB file costs one sheet the
    // first time and nothing after that. Reading all 29 sheets took 7.4 s here;
    // on a phone that is the difference between a screen and a blank page.
    if (cached != null && only != null && only.every(cached.sheets.containsKey))
      return cached;
    final file = filePath;
    if (file != null && File(file).existsSync()) {
      final wb = await XlsxWorkbook.load(file, only: only);
      if (only == null) {
        _cached = wb;
      } else if (cached != null) {
        cached.sheets.addAll(wb.sheets);
        return cached;
      } else {
        _cached = wb;
      }
      return wb;
    }
    final path = overridePath ?? Platform.environment['WORKBOOK_GRAPH'];
    if (path != null && File(path).existsSync()) {
      final wb = await Workbook.load(path, only: only);
      if (only == null) _cached = wb;
      return wb;
    }
    if (filePath == null && overridePath == null) {
      // Nothing to read at all. Say so rather than failing with a bundle error
      // the person on the phone cannot act on.
      throw const WorkbookMissing(
        'No workbook is open. Open your file from the home screen.',
      );
    }
    final bytes = await rootBundle.load(assetPath);
    final data = bytes.buffer.asUint8List(
      bytes.offsetInBytes,
      bytes.lengthInBytes,
    );
    final wb = await Workbook.fromStream(
      Stream.value(Uint8List.fromList(data)),
      only: only,
    );
    if (only == null) _cached = wb;
    return wb;
  }
}

/// Thrown when a screen asks for numbers and there is no workbook to give it.
class WorkbookMissing implements Exception {
  const WorkbookMissing(this.message);
  final String message;
  @override
  String toString() => message;
}
