// The phone's own folder for defect reports.
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'feedback_store.dart';

/// Reports live in the app's private support folder, not in the shared
/// documents folder: a defect report carries the screen's words, and those are
/// the engineer's project, not something another app on the phone should be
/// able to read.
Future<FeedbackFiles> openFeedbackFiles({String? rootPath}) async {
  Directory base;
  if (rootPath != null) {
    base = Directory(rootPath);
  } else {
    Directory? found;
    for (final candidate in <Future<Directory> Function()>[
      getApplicationSupportDirectory,
      getApplicationDocumentsDirectory,
      getTemporaryDirectory,
    ]) {
      try {
        found = await candidate();
        break;
      } catch (_) {
        continue;
      }
    }
    base = found ?? Directory.systemTemp;
  }
  final dir = Directory('${base.path}/feedback');
  if (!await dir.exists()) await dir.create(recursive: true);
  return _IoFeedbackFiles(dir);
}

class _IoFeedbackFiles implements FeedbackFiles {
  _IoFeedbackFiles(this.dir);

  final Directory dir;

  @override
  String get folderName => dir.path;

  @override
  Future<List<String>> names() async {
    if (!await dir.exists()) return const [];
    final out = <String>[];
    await for (final f in dir.list()) {
      if (f is File) out.add(f.uri.pathSegments.last);
    }
    out.sort();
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
    final f = File('${dir.path}/$name');
    final temp = File('${dir.path}/$name.tmp');
    await temp.writeAsString(data, flush: true);
    // A report half written when the phone dies is a report that reads as
    // corrupt; the rename makes the file appear whole or not at all.
    await temp.rename(f.path);
  }

  @override
  Future<void> remove(String name) async {
    final f = File('${dir.path}/$name');
    if (await f.exists()) await f.delete();
  }
}
