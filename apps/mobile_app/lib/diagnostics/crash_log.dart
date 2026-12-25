import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// One failure the app caught, kept where he can read it.
class CrashEntry {
  const CrashEntry({
    required this.at,
    required this.kind,
    required this.message,
    this.where = '',
  });

  final DateTime at;

  /// 'build', 'async', 'zone' or 'caught': which door the failure came in by.
  final String kind;

  /// The first line of the failure. A stack is kept under it in the file.
  final String message;

  /// The screen or the step that was running, when the caller knows it.
  final String where;

  String get line =>
      '${at.toUtc().toIso8601String()} $kind ${where.isEmpty ? '-' : where} '
      '${message.replaceAll('\n', ' ')}';

  @override
  String toString() => line;
}

/// Every failure the app catches, in a file on the phone and in memory.
///
/// He said "there are faults". A fault that closes the app leaves nothing
/// behind, and a `catch` that swallows one leaves a screen that says nothing:
/// both read as the app being broken with no way to say how. This keeps the
/// last failures - what failed, where, and the top of the stack - so the next
/// time something goes wrong there is a record to read instead of a guess.
///
/// It never leaves the phone. Nothing here opens a socket.
class CrashLog {
  const CrashLog._();

  static const String fileName = 'faults.txt';

  /// How many failures are kept. A trail, not a history.
  static const int keep = 40;

  /// The same entries, for a screen that is already open when one lands.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static final List<CrashEntry> _memory = <CrashEntry>[];

  /// Where the file lives. A test points it at a temporary folder.
  static String? overridePath;

  /// The entries recorded since the app started, newest last.
  static List<CrashEntry> get recent => List<CrashEntry>.unmodifiable(_memory);

  /// Records one failure. Never throws: a log that fails must not become the
  /// second failure.
  static void record(
    Object error,
    StackTrace? stack, {
    String kind = 'caught',
    String where = '',
  }) {
    final first = error.toString().split('\n').first;
    final entry = CrashEntry(
      at: DateTime.now(),
      kind: kind,
      message: first.length > 300 ? '${first.substring(0, 300)}...' : first,
      where: where,
    );
    _memory.add(entry);
    if (_memory.length > keep) _memory.removeAt(0);
    revision.value++;
    // The line always reaches the debug console, even when the file cannot be
    // written: a phone plugged into a computer can read this one.
    debugPrint('fault: ${entry.line}');
    unawaited(_append(entry, stack));
  }

  static Future<void> _append(CrashEntry entry, StackTrace? stack) async {
    try {
      final path = await _path();
      if (path == null) return;
      final file = File(path);
      final kept = <String>[];
      if (await file.exists()) {
        for (final l in await file.readAsLines()) {
          if (l.trim().isNotEmpty) kept.add(l);
        }
      }
      if (kept.length >= keep) kept.removeRange(0, kept.length - keep + 1);
      final top = stack?.toString().split('\n').take(4).join(' | ') ?? '';
      kept.add('${entry.line}${top.isEmpty ? '' : ' @ $top'}');
      await file.writeAsString('${kept.join('\n')}\n', flush: true);
    } catch (_) {
      // A file that will not write costs the line, not the app.
    }
  }

  /// The lines on disk, newest last.
  static Future<List<String>> read() async {
    try {
      final path = await _path();
      if (path == null) return const <String>[];
      final file = File(path);
      if (!await file.exists()) return const <String>[];
      final lines = <String>[];
      for (final l in await file.readAsLines()) {
        if (l.trim().isNotEmpty) lines.add(l);
      }
      return lines;
    } catch (_) {
      return const <String>[];
    }
  }

  /// Empties the record. His choice, from the screen.
  static Future<void> clear() async {
    _memory.clear();
    revision.value++;
    try {
      final path = await _path();
      if (path != null) {
        final file = File(path);
        if (await file.exists()) await file.delete();
      }
    } catch (_) {}
  }

  static Future<String?> _path() async {
    final override = overridePath;
    if (override != null) return override;
    try {
      final dir = await getApplicationSupportDirectory();
      final folder = Directory('${dir.path}/diagnostics');
      if (!await folder.exists()) await folder.create(recursive: true);
      return '${folder.path}/$fileName';
    } catch (_) {
      return null;
    }
  }

  /// Hooks the three doors a failure can come through. Called once, from
  /// `main`, before anything is built.
  ///
  /// The build door replaces Flutter's own handler but still prints: a
  /// developer reading the console sees what it always did.
  static void install() {
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      record(
        details.exception,
        details.stack,
        kind: 'build',
        where: details.library ?? '',
      );
      previous?.call(details);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      record(error, stack, kind: 'zone');
      return true;
    };
  }

  /// Runs [body] with any failure in it recorded instead of lost. The app's
  /// entry point goes through this.
  static void guard(void Function() body) {
    runZonedGuarded(body, (error, stack) {
      record(error, stack, kind: 'zone');
    });
  }
}
