// What a report is made of, taken from the screen that is up.
//
// The engineer should not have to describe where he was or retype the numbers
// on it: the app knows the screen, the version, and the words it is showing.
// So the capture walks the widget tree and collects the text, which is the
// closest thing to "the inputs and values on screen" that does not need every
// screen to be rewritten to declare its fields.
//
// The picture is taken from a boundary the app wraps itself in once, so the
// report shows what he saw, chrome and all. A phone that refuses the picture
// still gets a report: the words and the log are the part that carries the
// defect.
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../app_state.dart';
import '../app_version.dart';
import 'app_log.dart';
import 'feedback_entry.dart';

/// The one boundary the app is wrapped in, so a report can photograph it.
final GlobalKey kAppBoundaryKey = GlobalKey(debugLabel: 'app-boundary');

/// Collects the words on screen, in drawing order, duplicates dropped.
///
/// Depth-first over the element tree: the order is the order they appear, which
/// is what makes the list readable as "the screen as he saw it". Capped, because
/// a long sheet has hundreds of lines and a report is not a dump.
List<String> visibleTexts({int limit = 220}) {
  final out = <String>[];
  final seen = <String>{};
  final root = WidgetsBinding.instance.rootElement;
  if (root == null) return out;
  void visit(Element e) {
    if (out.length >= limit) return;
    final w = e.widget;
    if (w is Text) {
      final data = w.data;
      if (data != null && data.trim().isNotEmpty && seen.add(data)) {
        out.add(data);
      }
    } else if (w is EditableText) {
      final data = w.controller.text;
      if (data.trim().isNotEmpty && seen.add(data)) out.add(data);
    }
    e.visitChildren(visit);
  }

  visit(root);
  return out;
}

/// The screen as a PNG, base64, or null when the boundary is not mounted yet or
/// the engine refused the image.
Future<String?> captureScreenBase64() async {
  try {
    final ctx = kAppBoundaryKey.currentContext;
    if (ctx == null) return null;
    final boundary = ctx.findRenderObject();
    if (boundary is! RenderRepaintBoundary) return null;
    final image = await boundary.toImage(pixelRatio: 1.0);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (bytes == null) return null;
    return base64Encode(bytes.buffer.asUint8List());
  } catch (e) {
    AppLog.add('feedback: the picture was not taken: $e');
    return null;
  }
}

/// A string with anything that looks like a key taken out of it.
///
/// The key is never logged and never shown, but an exception can carry a
/// request's headers, and a report that leaks his key to whoever he sends it to
/// is worse than no report. Long unbroken runs of letters and digits, and
/// anything after "Bearer ", are replaced.
String redact(String s) {
  var out = s.replaceAll(
    RegExp(r'(Bearer\s+)[A-Za-z0-9._\-]{8,}'),
    r'$1<redacted>',
  );
  out = out.replaceAll(
    RegExp(r'\b(?:sk|pk|api)[-_][A-Za-z0-9_\-]{12,}'),
    '<redacted>',
  );
  out = out.replaceAll(RegExp(r'\b[A-Za-z0-9_\-]{40,}\b'), '<redacted>');
  return out;
}

/// Builds the report for the screen that is up.
Future<FeedbackEntry> captureReport({
  required String screen,
  required String subtitle,
  String? note,
  String? shot,
}) async {
  final state = AppState.instance;
  final now = DateTime.now();
  final id =
      '${now.toIso8601String().replaceAll(RegExp(r'[^0-9]'), '')}'
      '-${screen.hashCode.toRadixString(16)}';
  final shown = [for (final line in visibleTexts()) redact(line)];
  final log = [for (final line in AppLog.lines) redact(line)];
  return FeedbackEntry(
    id: id,
    at: now,
    screen: screen,
    subtitle: subtitle,
    language: state.language,
    theme: state.themeMode,
    version: kAppVersion,
    build: kAppBuild,
    commit: kAppCommit,
    shown: shown,
    log: log,
    note: note == null || note.trim().isEmpty ? null : redact(note.trim()),
    shot: shot,
  );
}
