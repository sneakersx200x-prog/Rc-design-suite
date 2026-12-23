// A ProjectStore that keeps its projects in memory.
//
// The real store writes to a directory, and inside a widget test's fake clock
// that IO does not land: the screen refreshes, reads nothing, and the assertion
// fails on the harness rather than on the app. Driving the sequence through this
// store tests the screen - the tap, the dialog, the refresh - without the disk in
// the way. The disk itself is held by project_rename_delete_persist_test.dart,
// which opens a second store over the same real folder.

import 'package:astruct/project_store.dart';

class MemoryStore extends ProjectStore {
  MemoryStore() : super(root: null);

  final List<Project> _projects = <Project>[];

  @override
  Future<List<Project>> list() async => List<Project>.from(_projects);

  @override
  Future<Project> create(
    String name, {
    String? sourceBuild,
    String? sourceSha,
  }) async {
    final p = Project(name: name);
    _projects.add(p);
    return p;
  }

  /// Adds a project the way the store's own create would, without the file.
  Project seed(String name) {
    final p = Project(name: name);
    _projects.add(p);
    return p;
  }

  @override
  Future<void> save(Project p) async {
    if (!_projects.any((q) => identical(q, p))) _projects.add(p);
  }

  @override
  void saveSoon(Project p, {Duration? after}) {
    if (!_projects.any((q) => identical(q, p))) _projects.add(p);
  }

  @override
  Future<void> flush(Project p) async {
    if (!_projects.any((q) => identical(q, p))) _projects.add(p);
  }

  @override
  Future<Project> rename(Project p, String newName) async {
    final name = newName.trim();
    if (name.isEmpty) throw StorageFailure('rename', '', 'the name is empty');
    p.name = name;
    return p;
  }

  @override
  Future<void> delete(Project p) async {
    _projects.removeWhere((q) => identical(q, p));
  }

  @override
  Future<Project> duplicate(Project p, String newName) async {
    final copy = Project(name: newName.trim(), modules: p.modules);
    _projects.add(copy);
    return copy;
  }

  @override
  void dispose() {}
}
