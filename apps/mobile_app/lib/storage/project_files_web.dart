import 'dart:convert';
import 'dart:html' as html;

import 'project_files.dart';

/// The browser's own storage, behind the same interface as the phone's folders.
///
/// Nothing here is a file. One key per project under a fixed prefix, which is
/// enough for the save-and-load path to be exercised in a browser: create a
/// project, reload the page, it is still there and still selected.
Future<ProjectFiles> openProjectFiles({
  String? rootPath,
  String? docsPath,
}) async => _WebFiles();

const String kProjectsFolderName = 'browser storage';
const String kLegacyProjectsFolderName = 'mansha-projects';
const String kMigrationMarker = '.migrated-from-mansha';

class _WebFiles implements ProjectFiles {
  static const String _key = 'astruct.projects';

  html.Storage get _store => html.window.localStorage;

  Map<String, String> _all() {
    final raw = _store[_key];
    if (raw == null || raw.isEmpty) return <String, String>{};
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return <String, String>{};
    return decoded.map((k, v) => MapEntry('$k', '$v'));
  }

  void _saveAll(Map<String, String> all) {
    _store[_key] = jsonEncode(all);
    if ((_store[_key] ?? '').isEmpty) {
      throw StateError('the browser did not keep the project');
    }
  }

  @override
  String get folderName => kProjectsFolderName;

  @override
  Future<List<String>> names() async => _all().keys.toList();

  @override
  Future<String?> read(String name) async => _all()[name];

  @override
  Future<void> write(String name, String data) async {
    final all = _all()..[name] = data;
    _saveAll(all);
    // Read it back: a browser that refuses the write (a full quota, a private
    // window) says nothing, and a silent failure here is the defect that made
    // "add project" look broken.
    if (_all()[name] != data) {
      throw StateError('the browser did not keep the project');
    }
  }

  @override
  Future<void> remove(String name) async {
    final all = _all()..remove(name);
    _saveAll(all);
  }

  @override
  Future<String> describe(String name) async => '$kProjectsFolderName / $name';
}
