import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// One file the app has exported.
class ReportFile {
  const ReportFile({
    required this.path,
    required this.name,
    required this.bytes,
    required this.modified,
  });

  final String path;
  final String name;
  final int bytes;
  final DateTime modified;
}

/// The reports folder, and the two things a man does with what is in it: see
/// what he has made, and send one again without rebuilding it.
///
/// This is a convenience, not a gap: the share sheet already leaves the file
/// wherever he sent it. This only saves him hunting for it in Files.
class ReportFiles {
  /// The folder the export writes into. One place, so the list and the button
  /// cannot disagree about where a report lives.
  static Future<Directory> folder({Directory? root}) async {
    final dir = root ?? await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/reports');
    if (!folder.existsSync()) folder.createSync(recursive: true);
    return folder;
  }

  /// Newest first, PDFs only, and a file that cannot be read is left out
  /// rather than listed with a size of zero.
  static Future<List<ReportFile>> list({Directory? root}) async {
    final dir = await folder(root: root);
    final out = <ReportFile>[];
    for (final entity in dir.listSync()) {
      if (entity is! File) continue;
      // A DXF is a report the app made too: the shop drawing of an element.
      // The list shows both, and nothing else changes.
      final lower = entity.path.toLowerCase();
      if (!lower.endsWith('.pdf') && !lower.endsWith('.dxf')) continue;
      try {
        final stat = entity.statSync();
        out.add(
          ReportFile(
            path: entity.path,
            name: entity.uri.pathSegments.last,
            bytes: stat.size,
            modified: stat.modified,
          ),
        );
      } on FileSystemException {
        continue;
      }
    }
    out.sort((a, b) => b.modified.compareTo(a.modified));
    return out;
  }

  /// Hands an existing file to the phone's own share sheet, unopened by us.
  static Future<void> share(ReportFile file) => SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: 'application/pdf')],
      subject: file.name,
    ),
  );
}
