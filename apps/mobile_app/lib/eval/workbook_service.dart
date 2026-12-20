// Where the app gets the workbook from.
//
// The graph is a build artifact generated from the reference workbook inside
// the build job, bundled as an asset and never committed. Tests point at a
// generated copy on disk with WORKBOOK_GRAPH, so the same loader serves both.

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;

import 'graph.dart';

class WorkbookService {
  WorkbookService._();

  static Workbook? _cached;
  static const String assetPath = 'assets/graph/workbook.graph.tsv.gz';

  /// The path of a generated graph on disk, when the caller has one. A test
  /// sets it; the app does not.
  static String? overridePath;

  static bool get isLoaded => _cached != null;

  static Future<Workbook> load({Set<String>? only}) async {
    final cached = _cached;
    if (cached != null && only == null) return cached;
    final path = overridePath ?? Platform.environment['WORKBOOK_GRAPH'];
    if (path != null && File(path).existsSync()) {
      final wb = await Workbook.load(path, only: only);
      if (only == null) _cached = wb;
      return wb;
    }
    final bytes = await rootBundle.load(assetPath);
    final data = bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);
    final wb = await Workbook.fromStream(Stream.value(Uint8List.fromList(data)), only: only);
    if (only == null) _cached = wb;
    return wb;
  }
}
