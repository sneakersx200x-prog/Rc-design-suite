import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'number_input.dart';

// The constructor takes named parameters and assigns them to private fields.
// The linter suggests initialising formals instead, which Dart does not allow
// for a named parameter: a named argument cannot start with an underscore. The
// lint is impossible to satisfy here, so it is switched off for this file
// rather than left as a permanent red mark on every analyse run.
// ignore_for_file: prefer_initializing_formals

// ---------------------------------------------------------------------------
// Projects on disk. One JSON file per named project, in the app's own documents
// directory, named after the project so it can be found in a file manager.
//
// The file is written atomically: to a temp file, flushed, then renamed over the
// target, so a kill mid-write leaves the previous version intact rather than a
// half-written project. Reads check the schema version and refuse a file from a
// future version instead of guessing at its shape.
// ---------------------------------------------------------------------------

const int kSchemaVersion = 1;

/// The model the numbers in a project were computed with. Bumped whenever a
/// change moves a computed number, so a project saved by an older model can say
/// so instead of quietly showing numbers from an engine that no longer exists.
const int kEngineVersion = 2;

/// One project: the numbers the user typed, the workbook it was edited against,
/// and the timestamps. Modules are keyed by name so a new screen adds a key
/// without a schema change.
class Project {
  Project({
    required this.name,
    this.engineVersion = kEngineVersion,
    Map<String, Map<String, dynamic>>? modules,
    this.sourceBuild,
    this.sourceSha,
    DateTime? created,
    DateTime? modified,
  }) : modules = modules ?? <String, Map<String, dynamic>>{},
       created = created ?? DateTime.now(),
       modified = modified ?? DateTime.now();

  String name;
  final Map<String, Map<String, dynamic>> modules;
  String? sourceBuild;
  String? sourceSha;

  /// The model this project's numbers were computed with.
  int engineVersion;

  /// True when the project was saved by an older model: it still opens, and it
  /// says so, because its numbers came from an engine that has changed.
  bool get fromOlderEngine => engineVersion < kEngineVersion;
  DateTime created;
  DateTime modified;

  /// File stem for this project. Arabic is kept as it is, because the point of
  /// naming the file after the project is that a person can read it.
  String get fileName => '${_slug(name)}.json';

  T? value<T>(String module, String key) {
    final v = modules[module]?[key];
    return v is T ? v : null;
  }

  double number(String module, String key, double fallback) {
    final v = modules[module]?[key];
    if (v is num) return v.toDouble();
    if (v is String) return parseNumber(v) ?? fallback;
    return fallback;
  }

  List<double> numbers(String module, String key, List<double> fallback) {
    final v = modules[module]?[key];
    if (v is List) {
      final out = v.whereType<num>().map((e) => e.toDouble()).toList();
      if (out.isNotEmpty) return out;
    }
    return fallback;
  }

  void setValue(String module, String key, Object? value) {
    modules.putIfAbsent(module, () => <String, dynamic>{})[key] = value;
    modified = DateTime.now();
  }

  Map<String, dynamic> toJson() => {
    'schema': kSchemaVersion,
    'engine': engineVersion,
    'name': name,
    'created': created.toIso8601String(),
    'modified': modified.toIso8601String(),
    'source': {'build': sourceBuild, 'sha': sourceSha},
    'modules': modules,
  };

  static Project fromJson(Map<String, dynamic> json) {
    final schema = json['schema'];
    if (schema is! int || schema > kSchemaVersion) {
      throw FormatException(
        'project schema $schema is newer than $kSchemaVersion',
      );
    }
    final modules = <String, Map<String, dynamic>>{};
    final raw = json['modules'];
    if (raw is Map) {
      raw.forEach((k, v) {
        if (v is Map) modules['$k'] = v.map((a, b) => MapEntry('$a', b));
      });
    }
    final src = json['source'];
    return Project(
      name: (json['name'] as String?) ?? 'مشروع',
      // A file written before the tag existed is from the first model, and it
      // says so rather than passing itself off as current.
      engineVersion: (json['engine'] as num?)?.toInt() ?? 1,
      modules: modules,
      sourceBuild: src is Map ? src['build'] as String? : null,
      sourceSha: src is Map ? src['sha'] as String? : null,
      created:
          DateTime.tryParse((json['created'] as String?) ?? '') ??
          DateTime.now(),
      modified:
          DateTime.tryParse((json['modified'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

String _slug(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return 'مشروع';
  // Keep letters and digits in any script, collapse everything else.
  final kept = trimmed.replaceAll(
    RegExp(r'[^\p{L}\p{N}]+', unicode: true),
    '-',
  );
  final clean = kept.replaceAll(RegExp(r'^-+|-+$'), '');
  return clean.isEmpty ? 'مشروع' : clean;
}

/// The folder projects live in now, and the one the first builds used. The
/// rename is the app's, not the user's: a phone that has run the old build has
/// his projects in the old folder, and losing one of those is not acceptable.
const String kProjectsFolder = 'astruct-projects';
const String kLegacyProjectsFolder = 'mansha-projects';

/// Written into the new folder once every file from the old one is in it.
/// Informational: the app decides by comparing files, never by this marker.
const String kMigrationMarker = '.migrated-from-mansha';

/// A storage step that failed, named so the screen can say where it happened
/// instead of swallowing it. The path is the one the app tried, on the phone.
class StorageFailure implements Exception {
  StorageFailure(this.step, this.path, this.cause);

  final String step;
  final String path;
  final Object cause;

  @override
  String toString() => 'StorageFailure($step): $path: $cause';
}

class ProjectStore {
  ProjectStore({Directory? root, Directory? docsRoot})
    : _root = root,
      _docsRoot = docsRoot;

  Directory? _root;

  /// Stands in for the phone's documents directory in a test, so the rename can
  /// be exercised against a tree that looks like a phone's.
  final Directory? _docsRoot;
  String? _folder;
  Timer? _debounce;
  Project? _active;

  Project? get active => _active;

  /// The folder this store is actually reading, for the screen that names it.
  String get folderName => _folder ?? kProjectsFolder;

  void setActive(Project p) => _active = p;

  Future<Directory> directory() async {
    if (_root != null) {
      _folder ??= _root!.path.split(Platform.pathSeparator).last;
      return _root!;
    }
    Directory docs;
    try {
      docs = _docsRoot ?? await _platformFolder();
    } on StorageFailure {
      rethrow;
    } catch (e) {
      throw StorageFailure('find the app documents folder', '(platform)', e);
    }
    final next = Directory('${docs.path}/$kProjectsFolder');
    final legacy = Directory('${docs.path}/$kLegacyProjectsFolder');
    Directory dir;
    try {
      dir = await _openOrMigrate(next, legacy);
    } catch (e) {
      throw StorageFailure('open the projects folder', next.path, e);
    }
    _root = dir;
    _folder = dir.path.split(Platform.pathSeparator).last;
    return dir;
  }

  /// Where the app keeps its projects, with a fallback chain.
  ///
  /// One call to one platform folder is a single point of failure: a phone that
  /// refuses the documents directory (scoped storage, a folder that was never
  /// created, a permission the manifest does not carry) would leave the app
  /// unable to save anything, and the button would look like it did nothing.
  /// Each candidate is tried in turn and the first one that exists or can be
  /// created wins; only when every one of them fails is an error raised, and it
  /// names each attempt rather than the first.
  Future<Directory> _platformFolder() async {
    final attempts = <String>[];
    for (final candidate in <Future<Directory> Function()>[
      getApplicationDocumentsDirectory,
      getApplicationSupportDirectory,
      getTemporaryDirectory,
    ]) {
      try {
        final dir = await candidate();
        if (!await dir.exists()) await dir.create(recursive: true);
        return dir;
      } catch (e) {
        attempts.add('$e');
      }
    }
    throw StorageFailure(
      'find a folder the app can write to',
      '(documents, support, temporary)',
      attempts.join(' | '),
    );
  }

  /// Opens the new folder, bringing the old folder's projects with it.
  ///
  /// The old folder is never written to, never overwritten and never deleted
  /// here. Files are copied only where the new folder has none of that name, so
  /// the merge can add a project but cannot destroy one, and a copy that does
  /// not read back byte for byte is treated as a failure: the store then keeps
  /// working in the old folder and tries again next time. A phone that has run
  /// this once still has every file where the old build left it.
  Future<Directory> _openOrMigrate(Directory next, Directory legacy) async {
    if (!await legacy.exists()) {
      if (!await next.exists()) await next.create(recursive: true);
      return next;
    }
    final carried = await _carryAcross(legacy, next);
    if (carried == null) return legacy;
    try {
      await File('${next.path}/$kMigrationMarker').writeAsString(
        'moved from $kLegacyProjectsFolder\n${carried.join('\n')}\n',
        flush: true,
      );
    } on FileSystemException {
      // The projects are already there; the marker is only a note.
    }
    return next;
  }

  /// Copies what the new folder is missing and proves every copy landed.
  /// Returns the names it carried, or null when a copy could not be verified.
  Future<List<String>?> _carryAcross(Directory from, Directory to) async {
    final carried = <String>[];
    try {
      if (!await to.exists()) await to.create(recursive: true);
      await for (final e in from.list()) {
        if (e is! File) continue;
        final name = e.uri.pathSegments.last;
        final target = File('${to.path}/$name');
        if (await target.exists()) continue; // never overwrite a newer copy
        await target.writeAsBytes(await e.readAsBytes(), flush: true);
        if (!await _sameBytes(e, target)) return null;
        carried.add(name);
      }
    } on FileSystemException {
      return null;
    }
    return carried;
  }

  static Future<bool> _sameBytes(File a, File b) async {
    final ab = await a.readAsBytes();
    final bb = await b.readAsBytes();
    if (ab.length != bb.length) return false;
    for (var i = 0; i < ab.length; i++) {
      if (ab[i] != bb[i]) return false;
    }
    return true;
  }

  Future<void> _ensure() async {
    final dir = await directory();
    if (!await dir.exists()) await dir.create(recursive: true);
  }

  Future<List<Project>> list() async {
    await _ensure();
    final dir = await directory();
    final out = <Project>[];
    await for (final e in dir.list()) {
      if (e is! File || !e.path.endsWith('.json')) continue;
      final p = await _readFile(e);
      if (p != null) out.add(p);
    }
    out.sort((a, b) => b.modified.compareTo(a.modified));
    return out;
  }

  Future<Project?> _readFile(File f) async {
    try {
      final json = jsonDecode(await f.readAsString());
      if (json is Map<String, dynamic>) return Project.fromJson(json);
      if (json is Map) {
        return Project.fromJson(json.map((a, b) => MapEntry('$a', b)));
      }
    } on FormatException {
      return null;
    } on FileSystemException {
      return null;
    } catch (_) {
      // One unreadable file must not hide every other project. A throw here
      // used to escape list() and leave the screen on its spinner, which reads
      // as "all my projects are gone".
      return null;
    }
    return null;
  }

  Future<Project> create(
    String name, {
    String? sourceBuild,
    String? sourceSha,
  }) async {
    await _ensure();
    final p = Project(
      name: name,
      sourceBuild: sourceBuild,
      sourceSha: sourceSha,
    );
    await save(p);
    _active = p;
    return p;
  }

  /// Atomic: write the temp file, flush it, then rename over the target. A
  /// rename within one directory is atomic on Android's filesystems, so a kill
  /// during a save leaves either the old file or the new one, never a partial.
  /// A project with the geometry the user typed, saved to disk and made the
  /// active one. This is the whole of "create a project": the name alone made a
  /// project that had nothing in it.
  Future<Project> createWithGeometry({
    required String name,
    required List<double> xSpans,
    required List<double> ySpans,
    required int floors,
    required double storeyHeightM,
    required double designLoadKnm2,
  }) async {
    final p = await create(name);
    p.setValue('model', 'xSpans', xSpans);
    p.setValue('model', 'ySpans', ySpans);
    p.setValue('model', 'floors', floors);
    p.setValue('model', 'storeyHeightM', storeyHeightM);
    p.setValue('model', 'designLoadKnm2', designLoadKnm2);
    await save(p);
    setActive(p);
    return p;
  }

  /// Writes go one at a time. Two screens can flush at the same instant (a
  /// language switch, then the screen that switched it closing), and two
  /// writes to one file race: the second rename finds the first one's temp
  /// file already gone and fails with PathNotFound. Chaining them keeps the
  /// order the app asked for and leaves one temp file at a time.
  Future<void> _writes = Future<void>.value();

  Future<void> save(Project p) {
    final next = _writes.then((_) => _write(p));
    _writes = next.catchError((Object _) {});
    return next;
  }

  Future<void> _write(Project p) async {
    await _ensure();
    final dir = await directory();
    final target = File('${dir.path}/${p.fileName}');
    final tmp = File('${target.path}.tmp');
    p.modified = DateTime.now();
    final data = const JsonEncoder.withIndent('  ').convert(p.toJson());
    await tmp.writeAsString(data, flush: true);
    await tmp.rename(target.path);
    _active = p;
  }

  /// Debounced save for typing: several keystrokes in a row produce one write.
  void saveSoon(
    Project p, {
    Duration after = const Duration(milliseconds: 400),
  }) {
    _debounce?.cancel();
    _debounce = Timer(after, () {
      // Fire and forget: a failed write is reported by the next explicit save.
      unawaited(save(p));
    });
  }

  Future<void> flush(Project p) async {
    _debounce?.cancel();
    _debounce = null;
    await save(p);
  }

  Future<void> delete(Project p) async {
    final dir = await directory();
    final f = File('${dir.path}/${p.fileName}');
    if (await f.exists()) await f.delete();
    if (_active?.fileName == p.fileName) _active = null;
  }

  Future<Project> rename(Project p, String newName) async {
    final dir = await directory();
    final oldFile = File('${dir.path}/${p.fileName}');
    p.name = newName;
    final newFile = File('${dir.path}/${p.fileName}');
    if (oldFile.path != newFile.path && await oldFile.exists()) {
      await oldFile.delete();
    }
    await save(p);
    return p;
  }

  Future<Project> duplicate(Project p, String newName) async {
    final copy = Project(
      name: newName,
      modules: {
        for (final e in p.modules.entries)
          e.key: Map<String, dynamic>.from(e.value),
      },
      sourceBuild: p.sourceBuild,
      sourceSha: p.sourceSha,
    );
    await save(copy);
    return copy;
  }

  /// A human-readable path for the project screen: where the file actually is.
  Future<String> pathOf(Project p) async {
    final dir = await directory();
    return '${dir.path}/${p.fileName}';
  }

  void dispose() {
    _debounce?.cancel();
    _debounce = null;
  }
}
