import 'dart:io';

import '../app_state.dart';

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

/// Thrown when a page is asked for with no project open. A report of the app's
/// demo building is not a report of his, and a title-block note is not a warning
/// an engineer reads before signing: the page is not made at all.
class NoProjectOpen implements Exception {
  @override
  String toString() =>
      'No project is open, so there is nothing to report. Open a project, or '
      'make one, and the page is made from its own numbers.';
}

/// What came of making the file. [shared] is false when the file was written
/// but the phone's share sheet refused to open: the file is real and he can
/// still get at it, so that is not a failure, and saying "failed" would send
/// him looking for a file that is sitting on his phone.
class ReportSaved {
  ReportSaved(this.path, {this.shared = true, this.shareError});

  final String path;
  final bool shared;
  final Object? shareError;
}

class ReportAction {
  /// Writes the file and returns its path. [share] opens the phone's sheet.
  static Future<ReportSaved> save({
    required String fileName,
    required Future<List<int>> Function() build,
    bool share = true,
    Directory? directory,
    bool requireProject = true,
  }) async {
    if (requireProject && AppState.instance.project == null) {
      throw ReportFailure('no project open', fileName, NoProjectOpen());
    }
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
        // The file exists. Report it as saved, with the share sheet's own words
        // beside it, rather than as a failure that hides a file he can open.
        return ReportSaved(file.path, shared: false, shareError: e);
      }
    }
    return ReportSaved(file.path);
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
