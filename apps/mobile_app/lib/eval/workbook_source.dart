// Where the workbook comes from, when it is the user's own file.
//
// The app ships with no workbook inside it. A file is opened from the device,
// read here, and remembered by path so the next launch can offer it again. The
// read is a read: nothing in this file writes to the workbook, and there is no
// code path in the app that can.

import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'graph.dart';
import 'workbook_service.dart';
import 'xlsx_workbook.dart';

/// One opened file: enough to name it on screen and to reopen it.
class WorkbookSource {
  const WorkbookSource({
    required this.path,
    required this.fileName,
    required this.bytes,
  });

  final String path, fileName;
  final int bytes;

  String get sizeLabel => bytes >= 1024 * 1024
      ? '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB'
      : '${(bytes / 1024).round()} KB';
}

class WorkbookFiles {
  WorkbookFiles._();

  static const _pointer = 'workbook-path.txt';

  /// The file the app is currently reading, once one has been opened.
  static WorkbookSource? current;

  /// How long the last open took, in milliseconds, so the app can say it.
  static int? lastOpenMs;

  static Future<File> _pointerFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_pointer');
  }

  /// The path remembered from a previous run, if the file is still there.
  static Future<String?> remembered() async {
    try {
      final f = await _pointerFile();
      if (!f.existsSync()) return null;
      final path = (await f.readAsString()).trim();
      if (path.isEmpty || !File(path).existsSync()) return null;
      return path;
    } catch (_) {
      return null;
    }
  }

  /// Point the app at a remembered file without reading it yet, so a launch does
  /// not wait on a 15 MB parse before it can draw the home screen.
  static Future<WorkbookSource?> rememberOnly() async {
    final path = await remembered();
    if (path == null) return null;
    final f = File(path);
    current = WorkbookSource(
      path: path,
      fileName: path.split(Platform.pathSeparator).last,
      bytes: f.lengthSync(),
    );
    return current;
  }

  /// Open a workbook from a path: read it, adopt it, remember it.
  static Future<WorkbookSource> open(String path) async {
    final t0 = DateTime.now();
    final wb = await XlsxWorkbook.load(path);
    final source = WorkbookSource(
      path: path,
      fileName: path.split(Platform.pathSeparator).last,
      bytes: File(path).lengthSync(),
    );
    WorkbookService.adopt(wb, source: source);
    WorkbookService.filePath = path;
    lastOpenMs = DateTime.now().difference(t0).inMilliseconds;
    current = source;
    try {
      await (await _pointerFile()).writeAsString(path);
    } catch (_) {
      // A file that cannot be remembered is still usable this run.
    }
    return source;
  }

  /// Ask the person for their workbook. Returns null when they cancel.
  static Future<String?> pick() async {
    final result = await FilePicker.pickFiles(
      dialogTitle: 'Open your workbook',
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'xlsm'],
    );
    if (result.length != 1) return null;
    return result.first.path;
  }

  /// True when the file on disk is not the one that was read last time: a newer
  /// save, or a different size. The app says so once rather than showing
  /// yesterday's numbers as if they were today's.
  static bool changedSinceLastRead = false;

  /// Why the remembered workbook could not be reopened, when it could not.
  static String? restoreError;

  static Future<File> _stampFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/workbook-stamp.txt');
  }

  static String _stampOf(String path) {
    final f = File(path);
    final m = f.statSync();
    return '${m.size}:${m.modified.millisecondsSinceEpoch}';
  }

  /// Reopen the workbook from the last run, before anything asks for numbers.
  /// No picker in his path: this is what makes a launch feel like an app.
  static Future<bool> restore() async {
    restoreError = null;
    changedSinceLastRead = false;
    final path = await remembered();
    if (path == null) return false;
    try {
      var previous = '';
      try {
        final s = await _stampFile();
        if (s.existsSync()) previous = (await s.readAsString()).trim();
      } catch (_) {}
      final now = _stampOf(path);
      await open(path);
      changedSinceLastRead = previous.isNotEmpty && previous != now;
      try {
        await (await _stampFile()).writeAsString(now);
      } catch (_) {}
      return true;
    } catch (e) {
      // A picked file whose access has expired, or one that moved. Say it
      // plainly; never leave a screen that looks loaded and read nothing.
      restoreError =
          'The workbook you opened last time could not be reopened, so nothing is loaded. '
          'Pick the file again and the app will remember it.';
      try {
        await forget();
      } catch (_) {}
      return false;
    }
  }

  static Future<void> forget() async {
    current = null;
    try {
      final f = await _pointerFile();
      if (f.existsSync()) f.deleteSync();
    } catch (_) {}
  }
}

/// Convenience for a screen that wants the workbook, whichever way it arrives.
Future<Workbook> loadWorkbook() => WorkbookService.load();
