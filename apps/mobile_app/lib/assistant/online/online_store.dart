// Where the online settings live, and where the key is kept.
//
// The key is the one secret this app holds, so it is kept apart from the rest:
// its own file, in the app's private folder, and nothing else is written into
// it. What it is NOT, and the app says so where the key is entered: a hardware
// keystore. Android's Keystore is reached through a native plugin, and this
// branch was written where no Android build could be run to prove one; a plugin
// that breaks the APK for every engineer is a worse trade than a key in the
// app's private folder. The upgrade is one plugin and one build check away, and
// it is written down in docs/assistant.md rather than promised here.
//
// Two backends behind one interface, as with the reports: dart:io cannot be
// imported into a browser build, and the app is built for the browser too.
import 'dart:convert';

import 'online_config.dart';
import 'online_files_io.dart'
    if (dart.library.html) 'online_files_web.dart'
    as impl;

abstract class OnlineFiles {
  Future<String?> read(String name);

  Future<void> write(String name, String data);

  Future<void> remove(String name);
}

Future<OnlineFiles> openOnlineFiles() => impl.openOnlineFiles();

class OnlineStore {
  OnlineStore({OnlineFiles? files}) : _given = files;

  final OnlineFiles? _given;
  OnlineFiles? _files;

  Future<OnlineFiles> _open() async =>
      _files ??= _given ?? await openOnlineFiles();

  static const String _settings = 'online.json';
  static const String _key = 'key.txt';
  static const String _consent = 'consent.txt';

  /// The configuration, with the key when there is one.
  Future<OnlineConfig> load() async {
    final files = await _open();
    var config = const OnlineConfig();
    final text = await files.read(_settings);
    if (text != null && text.trim().isNotEmpty) {
      config = OnlineConfig.fromJson(_decode(text));
    }
    final key = await files.read(_key);
    return key == null ? config : config.copyWith(key: key.trim());
  }

  Future<void> save(OnlineConfig config) async {
    final files = await _open();
    await files.write(_settings, _encode(config.toJson()));
    if (config.hasKey) {
      await files.write(_key, config.key.trim());
    } else {
      await files.remove(_key);
    }
  }

  /// Whether the reader has agreed that questions are paid for and what is
  /// sent. Kept apart from the key: removing the key does not re-ask, and
  /// agreeing once does not make a key appear.
  Future<bool> hasConsent() async {
    final files = await _open();
    return (await files.read(_consent))?.trim() == 'yes';
  }

  Future<void> setConsent(bool agreed) async {
    final files = await _open();
    if (agreed) {
      await files.write(_consent, 'yes');
    } else {
      await files.remove(_consent);
    }
  }

  Future<void> clearKey() async {
    final files = await _open();
    await files.remove(_key);
  }
}

String _encode(Map<String, Object?> j) => jsonEncode(j);

Map<String, Object?> _decode(String text) {
  try {
    final j = jsonDecode(text);
    if (j is Map) return j.cast<String, Object?>();
  } catch (_) {
    // A settings file that does not parse is a settings file that is gone:
    // the reader is asked for the three fields again rather than shown a crash.
  }
  return const {};
}
