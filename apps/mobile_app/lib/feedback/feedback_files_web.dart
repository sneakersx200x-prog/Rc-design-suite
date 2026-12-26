// Reports in the browser: kept for the session only.
//
// A defect report is a phone feature - it carries a picture of the screen and
// the build the engineer is running. The browser build exists to look at a
// screen, so this backend holds the reports in memory and forgets them when the
// tab closes, which is better than a browser quietly writing the engineer's
// project words into its own storage.
import 'feedback_store.dart';

Future<FeedbackFiles> openFeedbackFiles({String? rootPath}) async =>
    _MemoryFeedbackFiles();

class _MemoryFeedbackFiles implements FeedbackFiles {
  final Map<String, String> _files = {};

  @override
  String get folderName => 'browser session (not saved)';

  @override
  Future<List<String>> names() async => _files.keys.toList()..sort();

  @override
  Future<String?> read(String name) async => _files[name];

  @override
  Future<void> write(String name, String data) async => _files[name] = data;

  @override
  Future<void> remove(String name) async => _files.remove(name);
}
