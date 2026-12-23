import 'project_files_io.dart'
    if (dart.library.html) 'project_files_web.dart'
    as impl;

/// Where a project's files live, as four operations and a name.
///
/// The store used to call dart:io directly, so the same code could not run in a
/// browser and there was no way to test the save-and-load path without a phone.
/// Two backends sit behind this interface now: the phone's own folders, and the
/// browser's storage. The rest of the app does not know which one it has.
abstract class ProjectFiles {
  /// Every project file, by name.
  Future<List<String>> names();

  /// The text of one file, or null when it is not there.
  Future<String?> read(String name);

  /// Writes one file. Where the platform allows it the write is atomic.
  Future<void> write(String name, String data);

  Future<void> remove(String name);

  /// What to show a person as "where this is kept".
  Future<String> describe(String name);

  /// The folder as a reader would name it.
  String get folderName;
}

/// Opens the store for this platform.
///
/// [rootPath] is a test's own directory and [docsPath] stands in for the
/// phone's documents folder; both are ignored by the browser backend, which has
/// neither.
Future<ProjectFiles> openProjectFiles({String? rootPath, String? docsPath}) =>
    impl.openProjectFiles(rootPath: rootPath, docsPath: docsPath);
