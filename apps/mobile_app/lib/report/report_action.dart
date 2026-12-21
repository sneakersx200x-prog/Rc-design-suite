import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Produces a report from inside the app: the file is written to the app's
/// documents folder under a reports directory, and the phone's own share sheet
/// is opened so it can go to Files, Drive, mail or a chat.
///
/// Nothing here invents a name: the caller passes the project's own name.
class ReportAction {
  /// Writes the file and returns its path. [share] opens the phone's sheet.
  static Future<String> save({
    required String fileName,
    required Future<List<int>> Function() build,
    bool share = true,
    Directory? directory,
  }) async {
    final bytes = await build();
    final dir = directory ?? await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/reports');
    if (!folder.existsSync()) folder.createSync(recursive: true);
    final file = File('${folder.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    if (share) {
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        subject: fileName,
      ));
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
