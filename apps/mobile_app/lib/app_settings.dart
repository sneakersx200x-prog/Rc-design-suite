// The app's own settings, in their own file.
//
// The theme and the language used to be written into the open project, which
// made them the project's data: switching dark to light wrote the whole project
// file, and a phone doing that on every tap is where the theme switch's delay
// came from. They are settings of the app, not numbers of his building, and
// they live in a small file of their own that is written once per change.
//
// Reading is synchronous and cached: the first frame needs the theme before any
// await can land, so the file is loaded once at startup and every read after
// that is a map lookup.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

class AppSettings {
  AppSettings._();

  static final AppSettings instance = AppSettings._();

  static const _fileName = 'settings.json';

  Map<String, dynamic> _values = <String, dynamic>{};
  Directory? _dir;
  Future<void> _writes = Future<void>.value();

  /// Where the file is. Overridable so a test can point it at a temporary
  /// folder without touching the phone's own.
  Directory? overrideDir;

  /// Reads the file once. A missing file, an unreadable one, or one that is not
  /// what was expected leaves the defaults in place: a settings file must never
  /// be the reason the app does not open.
  Future<void> load() async {
    try {
      final dir = overrideDir ?? Directory.current;
      _dir = dir;
      final f = File('${dir.path}/$_fileName');
      if (!await f.exists()) return;
      final decoded = jsonDecode(await f.readAsString());
      if (decoded is Map) {
        _values = decoded.map((k, v) => MapEntry('$k', v));
      }
    } catch (_) {
      _values = <String, dynamic>{};
    }
  }

  /// The stored value, or null. Synchronous: the first frame reads it.
  String? operator [](String key) {
    final v = _values[key];
    return v is String ? v : null;
  }

  /// Writes one value. The write is serialised and never blocks the caller: a
  /// tap that changes the theme paints the next frame and the file follows.
  void set(String key, String value) {
    if (_values[key] == value) return;
    _values[key] = value;
    final dir = _dir;
    if (dir == null) return;
    final body = jsonEncode(_values);
    _writes = _writes.then((_) async {
      try {
        await File('${dir.path}/$_fileName').writeAsString(body, flush: true);
      } catch (_) {
        // A settings write that fails costs the next launch the remembered
        // theme, and nothing else. It is not worth an error over his work.
      }
    });
  }

  /// Waits for the writes in flight. Tests use it; the app does not need it.
  Future<void> settled() => _writes;

  void resetForTest() {
    _values = <String, dynamic>{};
    _dir = null;
    _writes = Future<void>.value();
    overrideDir = null;
  }
}
