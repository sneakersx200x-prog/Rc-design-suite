// The one sentence about seismic actions, in a file with no Flutter import so
// the screens, the PDF sheets and the DXF drawings can all carry the same
// words. It was in the widget before this, which the drawings cannot import.
//
// The wording is about what reaches the app, not about what the clause asks:
// a screen showing this sentence is not withholding a check, it has nothing to
// check against. The sentence that stood here said the ECP 201 chapter 8 module
// was built and not connected - which stopped being true when the rigid frame
// began applying the project's storey force (9878d4ba), and a sentence saying
// seismic is not computed on a screen that computes it is worse than no
// sentence: an engineer builds on it. It now says only what is true wherever it
// is shown: no seismic case reached THIS calculation.
/// The words are the same as [kSeismicNoteDxf] on purpose: the section sign
/// renders as «gB» in the app's own font stack, which was caught in a widget
/// render and would be caught by a man reading a code reference off the sheet.
/// A reference that reads as two letters is worse than one spelled out.
const String kSeismicNote =
    'Not checked against seismic actions: no seismic case reaches this '
    'calculation. This design carries gravity and the other loads alone; '
    'carry the seismic case in yourself until the two are joined.';

/// The same sentence for a drawing. It used to differ by one character, the
/// section sign; it is now the same words as [kSeismicNote] because that sign
/// failed in the app's own font too. It stays a separate constant so no drawing
/// restates the sentence itself.
const String kSeismicNoteDxf =
    'Not checked against seismic actions: no seismic case reaches this '
    'calculation. This design carries gravity and the other loads alone; '
    'carry the seismic case in yourself until the two are joined.';

/// The same sentence cut into drawing lines. A DXF text entity has one line, so
/// a long note has to be wrapped where it is printed, and the words still come
/// from [kSeismicNote] and nowhere else.
List<String> seismicNoteLines({int maxChars = 46}) {
  final words = kSeismicNoteDxf.split(' ');
  final lines = <String>[];
  var line = '';
  for (final w in words) {
    final next = line.isEmpty ? w : '$line $w';
    if (next.length > maxChars && line.isNotEmpty) {
      lines.add(line);
      line = w;
    } else {
      line = next;
    }
  }
  if (line.isNotEmpty) lines.add(line);
  return lines;
}
