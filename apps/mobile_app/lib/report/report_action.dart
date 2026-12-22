import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Produces a report from inside the app: the file is written to the app's
/// documents folder under a reports directory, and the phone's own share sheet
/// is opened so it can go to Files, Drive, mail or a chat.
///
/// Nothing here invents a name: the caller passes the project's own name.
/// Which step of making the file failed, and where. The screen prints this
/// verbatim, so his next attempt is evidence instead of another complaint.
class ReportFailure implements Exception {
  ReportFailure(this.step, this.path, this.cause);

  final String step;
  final String path;
  final Object cause;

  @override
  String toString() =>
      'The report stopped at: $step. '
      'Path: $path. What the platform said: $cause';
}

class ReportAction {
  /// Writes the file and returns its path. [share] opens the phone's sheet.
  static Future<String> save({
    required String fileName,
    required Future<List<int>> Function() build,
    bool share = true,
    Directory? directory,
  }) async {
    List<int> bytes;
    try {
      bytes = await build();
    } catch (e) {
      throw ReportFailure('building the page', fileName, e);
    }
    Directory dir;
    try {
      dir = directory ?? await getApplicationDocumentsDirectory();
    } catch (e) {
      throw ReportFailure('finding the app documents folder', '(platform)', e);
    }
    final folder = Directory('${dir.path}/reports');
    try {
      if (!folder.existsSync()) folder.createSync(recursive: true);
    } catch (e) {
      throw ReportFailure('making the reports folder', folder.path, e);
    }
    final file = File('${folder.path}/$fileName');
    try {
      await file.writeAsBytes(bytes, flush: true);
    } catch (e) {
      throw ReportFailure('writing the PDF', file.path, e);
    }
    if (share) {
      try {
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(file.path, mimeType: 'application/pdf')],
            subject: fileName,
          ),
        );
      } catch (e) {
        throw ReportFailure('opening the share sheet', file.path, e);
      }
    }
    return file.path;
  }

  /// A file name a man can find later: the member, then the project, cleaned of
  /// the characters a file system refuses.
  static String fileName(String member, String project) {
    String clean(String s) => s
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '-')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return '${clean(member)} - ${clean(project)}.pdf';
  }
}
