import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../project_store.dart' show StorageFailure;
import 'project_files.dart';

/// The phone's own folders: documents, then support, then temporary.
Future<ProjectFiles> openProjectFiles({
  String? rootPath,
  String? docsPath,
}) async {
  if (rootPath != null) {
    final dir = Directory(rootPath);
    if (!await dir.exists()) await dir.create(recursive: true);
    return _IoFiles(dir);
  }
  Directory base;
  if (docsPath != null) {
    base = Directory(docsPath);
  } else {
    final attempts = <String>[];
    Directory? found;
    for (final candidate in <Future<Directory> Function()>[
      getApplicationDocumentsDirectory,
      getApplicationSupportDirectory,
      getTemporaryDirectory,
    ]) {
      try {
        final dir = await candidate();
        if (!await dir.exists()) await dir.create(recursive: true);
        found = dir;
        break;
      } catch (e) {
        attempts.add('$e');
      }
    }
    if (found == null) {
      throw StorageFailure(
        'find a folder the app can write to',
        '(documents, support, temporary)',
        attempts.join(' | '),
      );
    }
    base = found;
  }
  final next = Directory('${base.path}/${kProjectsFolderName}');
  final legacy = Directory('${base.path}/${kLegacyProjectsFolderName}');
  try {
    return _IoFiles(await _openOrMigrate(next, legacy));
  } catch (e) {
    throw StorageFailure('open the projects folder', next.path, e);
  }
}

const String kProjectsFolderName = 'astruct-projects';
const String kLegacyProjectsFolderName = 'mansha-projects';
const String kMigrationMarker = '.migrated-from-mansha';

/// Opens the new folder, bringing the old folder's projects with it. The old
/// folder is never written to, overwritten or deleted here, and a copy that does
/// not read back byte for byte leaves the store in the old folder rather than
/// pretending the move worked.
Future<Directory> _openOrMigrate(Directory next, Directory legacy) async {
  if (!await legacy.exists()) {
    if (!await next.exists()) await next.create(recursive: true);
    return next;
  }
  final carried = await _carryAcross(legacy, next);
  if (carried == null) return legacy;
  try {
    await File('${next.path}/$kMigrationMarker').writeAsString(
      'moved from $kLegacyProjectsFolderName\n${carried.join('\n')}\n',
      flush: true,
    );
  } on FileSystemException {
    // The projects are there; the marker is only a note.
  }
  return next;
}

Future<List<String>?> _carryAcross(Directory from, Directory to) async {
  final carried = <String>[];
  try {
    if (!await to.exists()) await to.create(recursive: true);
    await for (final e in from.list()) {
      if (e is! File) continue;
      final name = e.uri.pathSegments.last;
      final target = File('${to.path}/$name');
      if (await target.exists()) continue;
      await target.writeAsBytes(await e.readAsBytes(), flush: true);
      if (!await _sameBytes(e, target)) return null;
      carried.add(name);
    }
  } on FileSystemException {
    return null;
  }
  return carried;
}

Future<bool> _sameBytes(File a, File b) async {
  final ab = await a.readAsBytes();
  final bb = await b.readAsBytes();
  if (ab.length != bb.length) return false;
  for (var i = 0; i < ab.length; i++) {
    if (ab[i] != bb[i]) return false;
  }
  return true;
}

class _IoFiles implements ProjectFiles {
  _IoFiles(this.dir);

  final Directory dir;

  @override
  String get folderName => dir.path.split(Platform.pathSeparator).last;

  @override
  Future<List<String>> names() async {
    if (!await dir.exists()) await dir.create(recursive: true);
    final out = <String>[];
    await for (final e in dir.list()) {
      if (e is! File) continue;
      final name = e.uri.pathSegments.last;
      if (name.endsWith('.json')) out.add(name);
    }
    return out;
  }

  @override
  Future<String?> read(String name) async {
    final f = File('${dir.path}/$name');
    if (!await f.exists()) return null;
    return f.readAsString();
  }

  @override
  Future<void> write(String name, String data) async {
    if (!await dir.exists()) await dir.create(recursive: true);
    final target = File('${dir.path}/$name');
    final tmp = File('${target.path}.tmp');
    await tmp.writeAsString(data, flush: true);
    await tmp.rename(target.path);
  }

  @override
  Future<void> remove(String name) async {
    final f = File('${dir.path}/$name');
    if (await f.exists()) await f.delete();
  }

  @override
  Future<String> describe(String name) async => '${dir.path}/$name';
}

/// Kept so a caller that only wants the folder name still compiles.
String projectsFolderName() => kProjectsFolderName;

/// Unused on this platform, but the interface has one shape everywhere.
String encodeJson(Object value) =>
    const JsonEncoder.withIndent('  ').convert(value);
