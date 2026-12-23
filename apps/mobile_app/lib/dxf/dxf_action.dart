// Writing a DXF out of the app, the same way a PDF is written out: into the
// app's own folder, under the project's name, and then to the phone's share
// sheet so it can go to Drive, mail, WhatsApp or a computer.
//
// It writes into the same "reports" folder the PDFs go to, because that is the
// folder the Reports screen lists. A drawing in a folder of its own would be a
// file he cannot find from the app: the extension filter there accepts .dxf,
// and that only means something if the file is where the list looks.
//
// It stays a separate file from report_action.dart: this module owns the DXF
// and a failure here names the step it stopped at rather than "the export
// failed".

import 'dart:io';

import '../app_state.dart';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Which step of making the drawing failed, and where. The screen prints this
/// verbatim, so the next attempt is evidence instead of another complaint.
class DxfFailure implements Exception {
  DxfFailure(this.step, this.path, this.cause);

  final String step;
  final String path;
  final Object cause;

  @override
  String toString() =>
      'The DXF stopped at: $step. '
      'Path: $path. What the platform said: $cause';
}

/// What came of making the file. [shared] is false when the drawing was written
/// but the phone's share sheet refused to open: the file is real and he can
/// still get at it, so that is not a failure.
class DxfSaved {
  DxfSaved(this.path, {this.shared = true, this.shareError});

  final String path;
  final bool shared;
  final Object? shareError;
}

class DxfAction {
  /// Writes the drawing and returns its path. [share] opens the phone's sheet.
  static Future<DxfSaved> save({
    required String fileName,
    required Future<List<int>> Function() build,
    bool share = true,
    Directory? directory,
    bool requireProject = true,
  }) async {
    if (requireProject && AppState.instance.project == null) {
      throw DxfFailure(
        'no project open',
        fileName,
        'a drawing of the demo building is not a drawing of his',
      );
    }
    List<int> bytes;
    try {
      bytes = await build();
    } catch (e) {
      throw DxfFailure('building the drawing', fileName, e);
    }
    Directory dir;
    try {
      dir = directory ?? await getApplicationDocumentsDirectory();
    } catch (e) {
      throw DxfFailure('finding the app documents folder', '(platform)', e);
    }
    final folder = Directory('${dir.path}/reports');
    try {
      if (!folder.existsSync()) folder.createSync(recursive: true);
    } catch (e) {
      throw DxfFailure('making the reports folder', folder.path, e);
    }
    final file = File('${folder.path}/$fileName');
    try {
      await file.writeAsBytes(bytes, flush: true);
    } catch (e) {
      throw DxfFailure('writing the DXF', file.path, e);
    }
    if (share) {
      try {
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(file.path, mimeType: 'application/dxf')],
            subject: fileName,
          ),
        );
      } catch (e) {
        return DxfSaved(file.path, shared: false, shareError: e);
      }
    }
    return DxfSaved(file.path);
  }

  /// A file name a man can find later: the member, then the project, cleaned of
  /// the characters a file system refuses.
  static String fileName(String member, String project) {
    String clean(String s) => s
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '-')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return '${clean(member)} - ${clean(project)}.dxf';
  }
}
