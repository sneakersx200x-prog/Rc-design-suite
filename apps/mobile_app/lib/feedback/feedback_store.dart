// Where reports are kept: a folder of text files the app owns.
//
// One file per report plus one file per picture, rather than one growing
// document, because a report that cannot be read because the file before it is
// corrupt is a report he cannot send. The text of a report is JSON; a picture
// is written beside it as base64 text, because the store here is a text store
// and a PNG is not text - the export turns it back into a .png when the file
// leaves the app.
//
// Two backends behind one interface, for the same reason the project store has
// two: dart:io cannot be imported into a browser build, and the app is built for
// the browser too when a screen has to be checked by eye.
import 'dart:convert';

import 'feedback_entry.dart';
import 'feedback_files_io.dart'
    if (dart.library.html) 'feedback_files_web.dart'
    as impl;

/// The text files the reports live in.
abstract class FeedbackFiles {
  Future<List<String>> names();

  /// The file's text, or null when it is not there.
  Future<String?> read(String name);

  Future<void> write(String name, String data);

  Future<void> remove(String name);

  /// The folder as a reader would name it, for the export line.
  String get folderName;
}

Future<FeedbackFiles> openFeedbackFiles({String? rootPath}) =>
    impl.openFeedbackFiles(rootPath: rootPath);

class FeedbackStore {
  FeedbackStore({FeedbackFiles? files}) : _given = files;

  final FeedbackFiles? _given;
  FeedbackFiles? _files;

  Future<FeedbackFiles> _open() async =>
      _files ??= _given ?? await openFeedbackFiles();

  static const String _suffix = '.json';

  /// Every report, newest first. A file that does not parse is skipped rather
  /// than thrown: one bad report must not hide the other twenty.
  Future<List<FeedbackEntry>> all() async {
    final files = await _open();
    final out = <FeedbackEntry>[];
    for (final name in await files.names()) {
      if (!name.endsWith(_suffix)) continue;
      final text = await files.read(name);
      if (text == null) continue;
      try {
        final j = jsonDecode(text);
        if (j is Map) {
          out.add(FeedbackEntry.fromJson(j.cast<String, Object?>()));
        }
      } catch (_) {
        continue;
      }
    }
    out.sort((a, b) => b.at.compareTo(a.at));
    return out;
  }

  Future<void> add(FeedbackEntry entry, {String? shotBase64}) async {
    final files = await _open();
    await files.write('${entry.id}$_suffix', jsonEncode(entry.toJson()));
    // Written under the name the entry records, not a name made up here: the
    // report says which file is its picture, and the two must not disagree.
    if (shotBase64 != null && entry.shot != null) {
      await files.write(entry.shot!, shotBase64);
    }
  }

  Future<String?> shotOf(FeedbackEntry entry) async {
    if (entry.shot == null) return null;
    final files = await _open();
    return files.read(entry.shot!);
  }

  Future<void> remove(FeedbackEntry entry) async {
    final files = await _open();
    await files.remove('${entry.id}$_suffix');
    if (entry.shot != null) await files.remove(entry.shot!);
  }

  Future<void> clear() async {
    final files = await _open();
    for (final name in await files.names()) {
      await files.remove(name);
    }
  }

  Future<String> describeFolder() async => (await _open()).folderName;
}
