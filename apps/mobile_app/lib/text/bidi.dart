// Direction of a mixed line, and the isolation of its runs.
//
// An Arabic sentence with a Latin symbol or an Arabic-Indic number inside it is
// the normal case in a design guide and in a citation, and the layout engine
// will reorder a run that sits in the wrong base direction: the words stay where
// they were written and the numbers move, so the line prints something nobody
// wrote and reads as correct while it does it. One place decides the direction
// and isolates the runs, and every surface that draws such a line uses it.
library;

import 'package:material_ui/material_ui.dart';

final RegExp numberRun = RegExp('[\u0660-\u0669]+(?:-[\u0660-\u0669]+)*');

/// The strong left-to-right override (U+202D) and its pop (U+202C), which the
/// layout engine honours inside a right-to-left paragraph, unlike the isolate
/// pair that Skia drops.
String citeNumber(String s) =>
    s.replaceAllMapped(numberRun, (m) => '\u202D${m[0]}\u202C');

/// A run of Latin letters, Western digits, or the symbols a law is made of. A
/// guide sentence is Arabic and carries laws inside it, and the layout engine
/// reorders a Latin or numeric run that sits in a right-to-left paragraph: the
/// words stay where they were written and the numbers move, so the sentence
/// prints something nobody wrote and reads as correct while it does it. Each
/// such run is set as its own left-to-right span.
final RegExp latinRun = RegExp(
  r'[A-Za-z0-9][A-Za-z0-9._\-+/=<>≤≥√·×%()^ ]*[A-Za-z0-9%)\]]|[A-Za-z]',
);

/// True when the string mixes Arabic and Latin script, which is the only case
/// that needs the isolation: a pure Arabic line and a pure Latin line are each
/// laid out in their own direction and neither reorders.
bool mixesScripts(String s) =>
    RegExp('[\u0600-\u06FF]').hasMatch(s) && RegExp('[A-Za-z]').hasMatch(s);

/// Isolates every Latin or numeric run inside an Arabic sentence, so the runs
/// keep their own order. Arabic-Indic numbers are isolated too, for the same
/// reason and with the same pair, which the layout engine honours inside a
/// right-to-left paragraph unlike the isolate pair it drops.
String isolateRuns(String s) {
  if (!mixesScripts(s)) return citeNumber(s);
  final out = StringBuffer();
  var i = 0;
  for (final m in latinRun.allMatches(s)) {
    out.write(citeNumber(s.substring(i, m.start)));
    out.write('\u202D${m[0]}\u202C');
    i = m.end;
  }
  out.write(citeNumber(s.substring(i)));
  return out.toString();
}

/// The base direction a guide string is set in. The app's own direction is left
/// to right, so an Arabic paragraph left to inherit it is laid out with a
/// left-to-right base and every number and punctuation mark at a run boundary
/// lands in the wrong place: a reader sees «0.24 أو أو 70٪» and clause numbers
/// written backwards. An Arabic line is set right to left, on purpose, wherever
/// it is drawn.
TextDirection directionOf(String s) => RegExp('[\u0600-\u06FF]').hasMatch(s)
    ? TextDirection.rtl
    : TextDirection.ltr;
