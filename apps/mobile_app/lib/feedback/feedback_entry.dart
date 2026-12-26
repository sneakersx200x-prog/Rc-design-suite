// One defect report, and the one shape it is written in.
//
// The report is a file because the app is offline: nothing is sent from inside
// the app, and the engineer hands the file over the way he already sends a
// drawing - a chat, mail, a cable. So the shape is the contract: the same keys
// in the same order every time, so a batch of reports can be turned into a work
// list without reading them one by one.
//
// What is in it: the screen it came from, the version and build, the words the
// screen was showing, the last log lines, and - when the phone could take one -
// a picture. What is not: anything the app would have to guess.
import 'dart:convert';

/// The schema string every report carries. Bumping it is how a reader knows the
/// file is from a newer app than the one it is reading.
const String kFeedbackSchema = 'ASTRUCT-FEEDBACK/1';

class FeedbackEntry {
  const FeedbackEntry({
    required this.id,
    required this.at,
    required this.screen,
    required this.subtitle,
    required this.language,
    required this.theme,
    required this.version,
    required this.build,
    required this.commit,
    required this.shown,
    required this.log,
    this.note,
    this.shot,
  });

  /// Sortable and unique without a clock the reader has to trust: the instant,
  /// then the screen, then a counter the caller supplies.
  final String id;
  final DateTime at;

  /// The screen's own title and subtitle, as the app drew them.
  final String screen, subtitle;

  final String language, theme, version, commit;
  final int build;

  /// The words the screen was showing when the report was made, in order, with
  /// duplicates dropped. This is the "inputs and values" the engineer would
  /// otherwise have to photograph and retype.
  final List<String> shown;

  /// The last log lines, redacted.
  final List<String> log;

  /// What the engineer wrote, in his own words. Null when he wrote nothing:
  /// an empty string would read as "he said nothing worth quoting".
  final String? note;

  /// File name of the picture inside the reports folder, when one was taken.
  final String? shot;

  Map<String, Object?> toJson() => {
    'schema': kFeedbackSchema,
    'id': id,
    'at': at.toIso8601String(),
    'screen': screen,
    'subtitle': subtitle,
    'app': {'version': version, 'build': build, 'commit': commit},
    'device': {'language': language, 'theme': theme},
    'note': note,
    'shown': shown,
    'log': log,
    'shot': shot,
  };

  static FeedbackEntry fromJson(Map<String, Object?> j) {
    final app = (j['app'] as Map?)?.cast<String, Object?>() ?? const {};
    final device = (j['device'] as Map?)?.cast<String, Object?>() ?? const {};
    return FeedbackEntry(
      id: '${j['id'] ?? ''}',
      at: DateTime.tryParse('${j['at'] ?? ''}') ?? DateTime(1970),
      screen: '${j['screen'] ?? ''}',
      subtitle: '${j['subtitle'] ?? ''}',
      language: '${device['language'] ?? ''}',
      theme: '${device['theme'] ?? ''}',
      version: '${app['version'] ?? ''}',
      build: app['build'] is int ? app['build'] as int : 0,
      commit: '${app['commit'] ?? ''}',
      shown: [for (final s in (j['shown'] as List? ?? const [])) '$s'],
      log: [for (final s in (j['log'] as List? ?? const [])) '$s'],
      note: j['note'] == null ? null : '${j['note']}',
      shot: j['shot'] == null ? null : '${j['shot']}',
    );
  }

  /// The report as a person reads it: the header first, then his words, then
  /// the screen, then the log. The JSON beside it is for a program; this is for
  /// whoever opens the file.
  String toText() {
    final b = StringBuffer()
      ..writeln(kFeedbackSchema)
      ..writeln('id: $id')
      ..writeln('at: ${at.toIso8601String()}')
      ..writeln('screen: $screen')
      ..writeln('subtitle: $subtitle')
      ..writeln('app: v$version (build $build) · $commit')
      ..writeln('language: $language · theme: $theme');
    if (note != null && note!.trim().isNotEmpty) {
      b
        ..writeln()
        ..writeln('WHAT HE SAID')
        ..writeln(note!.trim());
    }
    b
      ..writeln()
      ..writeln('WHAT THE SCREEN SHOWED (${shown.length} lines)');
    for (final line in shown) {
      b.writeln('  $line');
    }
    if (log.isNotEmpty) {
      b
        ..writeln()
        ..writeln('LOG (${log.length} lines, oldest first)');
      for (final line in log) {
        b.writeln('  $line');
      }
    }
    if (shot != null) {
      b
        ..writeln()
        ..writeln('PICTURE: $shot');
    }
    return b.toString();
  }

  /// The whole batch as one JSON document, so a folder of reports becomes one
  /// file a work list can be made from.
  static String batchJson(List<FeedbackEntry> entries) =>
      const JsonEncoder.withIndent('  ').convert({
        'schema': kFeedbackSchema,
        'count': entries.length,
        'reports': [for (final e in entries) e.toJson()],
      });

  /// The same batch as one text file, one report after another.
  static String batchText(List<FeedbackEntry> entries) {
    final b = StringBuffer()
      ..writeln(kFeedbackSchema)
      ..writeln();
    b.writeln('reports: ${entries.length}');
    for (final e in entries) {
      b
        ..writeln()
        ..writeln('----------------------------------------')
        ..writeln(e.toText());
    }
    return b.toString();
  }
}
