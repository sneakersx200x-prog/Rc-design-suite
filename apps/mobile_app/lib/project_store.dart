import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'number_input.dart';
import 'storage/project_files.dart';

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

/// Bumped when the project's own shape changes. Version 2 adds the per-storey
/// height list and the three section inputs (column side, beam width, slab
/// thickness); version 3 adds the bay he marked for the stair. Older files are
/// read, not refused: [_migrate] fills the height list from the single storey
/// height a version 1 file holds, and a file from before the stair simply has
/// no stair - nothing is invented for it.
const int kSchemaVersion = 3;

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
    String? id,
    this.engineVersion = kEngineVersion,
    Map<String, Map<String, dynamic>>? modules,
    this.sourceBuild,
    this.sourceSha,
    this.site,
    this.type,
    this.imagePath,
    DateTime? created,
    DateTime? modified,
  }) : modules = modules ?? <String, Map<String, dynamic>>{},
       id = id ?? newProjectId(),
       created = created ?? DateTime.now(),
       modified = modified ?? DateTime.now();

  /// The project's own identity, and the name of its file.
  ///
  /// It used to be the name the engineer typed, which made the identity of a
  /// project a thing he could change: a rename moved the file, a rename that
  /// failed to remove the old one left two files carrying one project, and a
  /// delete had to work out which file a project was from the name it happened
  /// to be showing. The id is made once and never changes; the name is a label
  /// on it.
  final String id;

  String name;

  /// Where the project is, and what kind of building it is. Both are the
  /// engineer's own words and both may be absent: a project written before
  /// these fields existed reads with them null, and nothing is invented for it.
  String? site;

  /// One of the kinds the new-project screen offers, or null.
  String? type;

  /// The picture the engineer chose for this project, as a path on this phone.
  /// Absent means he never chose one, and the app's own hero is drawn instead.
  String? imagePath;

  /// The other projects on this phone that carry this one's numbers, when the
  /// old rename left two files for one project. Empty for a project that is
  /// alone. The list shows it and the engineer chooses; nothing is removed for
  /// him, because the copy that looks older may be the one he kept editing.
  List<Project> duplicates = <Project>[];

  bool get hasDuplicate => duplicates.isNotEmpty;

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

  /// The file this project lives in. It does not move when the name changes.
  String get fileName => '$id.json';

  T? value<T>(String module, String key) {
    final v = modules[module]?[key];
    return v is T ? v : null;
  }

  /// Whether this project holds a value at all.
  ///
  /// The difference between "he entered 12.500" and "the app opened on 12.500"
  /// is the difference between a datum and a default, and a level computed on a
  /// default is a level nobody set. A screen that needs the distinction asks
  /// this instead of comparing the number to the default.
  bool has(String module, String key) {
    final m = modules[module];
    if (m == null || !m.containsKey(key)) return false;
    final v = m[key];
    return v != null;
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

  /// Takes a key out of the project, so [has] answers false for it again.
  /// An emptied field is an input he withdrew, not an input of zero.
  void clear(String module, String key) {
    modules[module]?.remove(key);
    modified = DateTime.now();
  }

  void setValue(String module, String key, Object? value) {
    modules.putIfAbsent(module, () => <String, dynamic>{})[key] = value;
    modified = DateTime.now();
  }

  Map<String, dynamic> toJson() => {
    'schema': kSchemaVersion,
    'engine': engineVersion,
    'id': id,
    'name': name,
    'created': created.toIso8601String(),
    'modified': modified.toIso8601String(),
    'source': {'build': sourceBuild, 'sha': sourceSha},
    if (site != null) 'site': site,
    if (imagePath != null) 'image': imagePath,
    if (type != null) 'type': type,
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
    _migrate(modules, schema);
    return Project(
      name: (json['name'] as String?) ?? 'مشروع',
      // A file written before the id existed has none: one is made for it and
      // the store writes it under that id the first time it is read, so the
      // migration happens once and nothing has to be renamed by hand.
      id: json['id'] as String?,
      // A file written before the tag existed is from the first model, and it
      // says so rather than passing itself off as current.
      engineVersion: (json['engine'] as num?)?.toInt() ?? 1,
      site: json['site'] as String?,
      type: json['type'] as String?,
      imagePath: json['image'] as String?,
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

/// Brings a project written by an older version up to this one, in place.
///
/// Version 1 held one storey height for the whole building. Version 2 holds one
/// per storey, so the old value is repeated for every storey the project has:
/// nothing is invented and nothing is lost, the building is the one it was.
void _migrate(Map<String, Map<String, dynamic>> modules, int schema) {
  if (schema >= 2) return;
  final model = modules['model'];
  if (model == null) return;
  if (model.containsKey('storeyHeights')) return;
  final floors = (model['floors'] as num?)?.toInt() ?? 5;
  final height = (model['storeyHeightM'] as num?)?.toDouble() ?? 3.1;
  model['storeyHeights'] = List<double>.filled(floors < 1 ? 1 : floors, height);
}

/// A new project's identity: the clock in microseconds plus a counter, so two
/// projects made in the same microsecond still differ. It is not a security
/// token and does not need to be one; it only has to be unique among this
/// phone's projects and stable for the life of the project.
int _idCounter = 0;
String newProjectId() =>
    '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-${(_idCounter++).toRadixString(36)}';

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
    : _rootPath = root?.path,
      _docsPath = docsRoot?.path;

  final String? _rootPath;

  /// Stands in for the phone's documents directory in a test, so the rename can
  /// be exercised against a tree that looks like a phone's.
  final String? _docsPath;

  /// The platform's files, opened once. Two backends sit behind it: the phone's
  /// folders and the browser's storage.
  ProjectFiles? _files;
  String? _folder;
  Timer? _debounce;
  Project? _active;

  Project? get active => _active;

  /// The folder this store is actually reading, for the screen that names it.
  String get folderName => _folder ?? kProjectsFolder;

  void setActive(Project p) => _active = p;

  /// What the store had to say while reading: a file it could not remove after
  /// migrating it, or two files that turned out to be one project. A screen
  /// shows these; the store never hides them and never deletes anything to make
  /// one go away.
  final List<String> migrationNotes = <String>[];

  /// Where the app keeps its projects, as the platform's own storage.
  ///
  /// Everything goes through here, and here is overridable: a test that needs a
  /// store which cannot write replaces this one method and every write in the
  /// store then meets the failure a phone would.
  Future<ProjectFiles> directory() async {
    final open = _files ??= await openProjectFiles(
      rootPath: _rootPath,
      docsPath: _docsPath,
    );
    // The folder the store actually ended up in: a store that stayed in the old
    // folder after a refused migration must name that one, not the one it never
    // reached.
    _folder = open.folderName;
    return open;
  }

  Future<List<Project>> list() async {
    final files = await directory();
    final out = <Project>[];
    for (final name in await files.names()) {
      final p = await _readName(files, name);
      if (p != null) out.add(p);
    }
    out.sort((a, b) => b.modified.compareTo(a.modified));
    _markDuplicates(out);
    return out;
  }

  /// Marks the projects that carry the same numbers as another one.
  ///
  /// The rename bug wrote a second file for one project, so a phone that ran
  /// the old build can hold two files whose contents are the same building. The
  /// migration gives each its own id, and both would be listed: to the engineer
  /// that is one project twice. They are marked here and the screen asks; the
  /// store never deletes one of them, because the copy that looks older may be
  /// the one he went on editing.
  void _markDuplicates(List<Project> projects) {
    final byContent = <String, List<Project>>{};
    for (final p in projects) {
      p.duplicates = <Project>[];
      byContent.putIfAbsent(_fingerprint(p), () => <Project>[]).add(p);
    }
    for (final group in byContent.values) {
      if (group.length < 2) continue;
      for (final p in group) {
        p.duplicates = group.where((q) => !identical(q, p)).toList();
      }
    }
  }

  /// What the project holds, without its name or its timestamps: two files that
  /// differ only in the name he typed and in when they were written are one
  /// project.
  String _fingerprint(Project p) {
    final modules = p.modules.keys.toList()..sort();
    final buffer = StringBuffer();
    for (final m in modules) {
      final keys = p.modules[m]!.keys.toList()..sort();
      buffer.write(m);
      buffer.write('{');
      for (final k in keys) {
        buffer.write(k);
        buffer.write('=');
        buffer.write(jsonEncode(p.modules[m]![k]));
        buffer.write(';');
      }
      buffer.write('}');
    }
    return buffer.toString();
  }

  Future<Project?> _readName(ProjectFiles files, String name) async {
    try {
      final text = await files.read(name);
      if (text == null) return null;
      final json = jsonDecode(text);
      final Project? p;
      if (json is Map<String, dynamic>) {
        p = Project.fromJson(json);
      } else if (json is Map) {
        p = Project.fromJson(json.map((a, b) => MapEntry('$a', b)));
      } else {
        p = null;
      }
      if (p != null && p.fileName != name) {
        // A file from before the id existed: it is written under its own id and
        // the old name is removed, once. A file left behind is exactly the
        // duplicate this migration exists to stop, so a failed removal is
        // reported rather than swallowed.
        await _write(p);
        try {
          await files.remove(name);
        } catch (e) {
          migrationNotes.add(
            '$name could not be removed after the project was written as '
            '${p.fileName}: $e',
          );
        }
      }
      if (p != null) return p;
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
  }) async {
    final p = await create(name);
    p.setValue('model', 'xSpans', xSpans);
    p.setValue('model', 'ySpans', ySpans);
    p.setValue('model', 'floors', floors);
    p.setValue('model', 'storeyHeightM', storeyHeightM);
    p.setValue(
      'model',
      'storeyHeights',
      List<double>.filled(floors < 1 ? 1 : floors, storeyHeightM),
    );
    p.setValue('model', 'columnSideM', 0.50);
    p.setValue('model', 'beamWidthM', 0.25);
    p.setValue('model', 'slabThicknessM', 0.14);
    await save(p);
    setActive(p);
    return p;
  }

  /// Writes go one at a time. Two screens can flush at the same instant (a
  /// language switch, then the screen that switched it closing), and two
  /// writes to one file race: the second rename finds the first one's temp
  /// file already gone and fails with PathNotFound. Chaining them keeps the
  /// order the app asked for and leaves one temp file at a time.
  Future<void>? _writes;

  Future<void> save(Project p) {
    // The first write starts in the caller's own turn; later ones wait for it.
    // Chaining even the first one through a completed future cost a microtask
    // hop that a caller awaiting the save could not see in a widget test, and a
    // save that never settles is exactly the "Saving..." that never ends.
    final previous = _writes;
    final next = previous == null ? _write(p) : previous.then((_) => _write(p));
    _writes = next.catchError((Object _) {});
    return next;
  }

  Future<void> _write(Project p) async {
    if (_removed.contains(p.id)) return;
    final files = await directory();
    p.modified = DateTime.now();
    // Compact, not indented: the file is read by the app and by nothing else,
    // and the indentation was doubling its size on every save and every read.
    await files.write(p.fileName, jsonEncode(p.toJson()));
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

  /// Ids whose file has been removed. A save that was already in the queue - the
  /// 400 ms one a keystroke starts, or a write the last screen began - would
  /// otherwise land after the file is gone and put the project back, and the
  /// list would show it again on the next read. The delete waits for the queue
  /// and then refuses every later write for that id.
  final Set<String> _removed = <String>{};

  Future<void> delete(Project p) async {
    final files = await directory();
    _removed.add(p.id);
    _debounce?.cancel();
    _debounce = null;
    try {
      await _writes;
    } catch (_) {
      // A failed write before the delete is not the delete's problem.
    }
    await files.remove(p.fileName);
    if (_active?.fileName == p.fileName) _active = null;
  }

  /// Renames a project: the new file is written and verified before the old one
  /// is removed, so a rename that fails leaves the project exactly as it was.
  ///
  /// The old order was the reverse - remove, then write - and any failure in
  /// between left the project with no file at all. A name whose slug lands on
  /// another project's file is refused rather than overwritten: two projects
  /// cannot share one file, and losing one of them to a typo is not a rename.
  Future<Project> rename(Project p, String newName) async {
    final name = newName.trim();
    if (name.isEmpty) {
      throw StorageFailure('rename', p.fileName, 'the name is empty');
    }
    // A rename is a label change, not a move. The file is named after the
    // project's id, so nothing on disk has to be created or removed: the whole
    // class of failure where a new file was written and the old one was left
    // behind - the list then showing the project twice, once under each name -
    // cannot happen.
    final oldDisplay = p.name;
    p.name = name;
    try {
      await save(p);
    } catch (_) {
      p.name = oldDisplay;
      rethrow;
    }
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
    final files = await directory();
    return files.describe(p.fileName);
  }

  void dispose() {
    _debounce?.cancel();
    _debounce = null;
  }
}
