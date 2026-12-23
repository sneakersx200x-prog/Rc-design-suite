import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'release_check.dart';

/// The last update check the phone made, whoever made it.
class LastCheck {
  const LastCheck({
    required this.at,
    required this.ok,
    this.version,
    this.failure,
    this.source,
  });

  /// Local time, so the line in Settings reads as his own clock.
  final DateTime at;
  final bool ok;

  /// The newest published version, when the check succeeded.
  final String? version;

  /// Why it did not, when it failed. See [CheckFailure].
  final String? failure;

  /// 'app' for the check inside the app, 'bg' for the one the alarm makes.
  final String? source;
}

/// A one-line record of the last update check, kept beside the download.
///
/// The app never shows a notice it could not stand behind, and a notice that
/// never arrives is worse when nobody knows why. This is the trail: one line per
/// check, written by the app and by the Android alarm into the same file, and
/// read by the Settings screen. It survives the app being closed, and a phone
/// that clears its cache starts again at "not run yet", which is the truth.
class CheckLog {
  const CheckLog._();

  static const String fileName = 'last_check.txt';

  /// How many lines are kept. The file is a trail, not a history.
  static const int keep = 20;

  /// The folder the download uses, so both live in one place.
  static Future<Directory?> _dir({String? intoPath}) async {
    try {
      final base = intoPath ?? '${(await getTemporaryDirectory()).path}/update';
      final dir = Directory(base);
      if (!await dir.exists()) await dir.create(recursive: true);
      return dir;
    } catch (_) {
      return null;
    }
  }

  /// Records one check. [intoPath] is the seam a test writes through.
  static Future<void> record(
    ReleaseCheck result, {
    String source = 'app',
    String? intoPath,
  }) async {
    final ok = result.isOk;
    final detail = result.release?.version ?? result.failure ?? 'unknown';
    final line =
        '${DateTime.now().toUtc().toIso8601String()} ${ok ? 'ok' : 'fail'} '
        '$detail $source';
    // The log always gets the line, even when the file cannot be written: a
    // phone plugged into a computer can read this one.
    debugPrint('update check: $line');
    final dir = await _dir(intoPath: intoPath);
    if (dir == null) return;
    try {
      final file = File('${dir.path}/$fileName');
      final kept = <String>[];
      if (await file.exists()) {
        for (final l in await file.readAsLines()) {
          if (l.trim().isNotEmpty) kept.add(l);
        }
      }
      if (kept.length >= keep) kept.removeRange(0, kept.length - keep + 1);
      kept.add(line);
      await file.writeAsString('${kept.join('\n')}\n', flush: true);
    } catch (_) {
      // A file that will not write costs the line, not the app.
    }
  }

  /// The newest line, or null when no check has run or none can be read.
  static Future<LastCheck?> read({String? intoPath}) async {
    final dir = await _dir(intoPath: intoPath);
    if (dir == null) return null;
    try {
      final file = File('${dir.path}/$fileName');
      if (!await file.exists()) return null;
      final lines = <String>[];
      for (final l in await file.readAsLines()) {
        if (l.trim().isNotEmpty) lines.add(l);
      }
      if (lines.isEmpty) return null;
      return parse(lines.last);
    } catch (_) {
      return null;
    }
  }

  /// Reads one line: `2026-12-23T18:55:04.120Z ok 1.15.0 app`.
  static LastCheck? parse(String line) {
    final parts = line.trim().split(RegExp(r'\s+'));
    if (parts.length < 3) return null;
    final at = DateTime.tryParse(parts[0]);
    if (at == null) return null;
    final ok = parts[1] == 'ok';
    final detail = parts[2];
    return LastCheck(
      at: at.toLocal(),
      ok: ok,
      version: ok ? detail : null,
      failure: ok ? null : detail,
      source: parts.length > 3 ? parts[3] : null,
    );
  }
}
