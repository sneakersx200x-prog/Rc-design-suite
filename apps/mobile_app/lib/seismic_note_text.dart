// The one sentence about seismic actions, in a file with no Flutter import so
// the screens, the PDF sheets and the DXF drawings can all carry the same
// words. It was in the widget before this, which the drawings cannot import.
//
// The wording is about what reaches the app, not about what the clause asks:
// there is no seismic combination anywhere in the load chain, so a footing or a
// pile cap is not withholding a check, it has nothing to check against. When
// ECP 201 §8 is implemented, this file changes once and every surface follows.
const String kSeismicNote =
    'Not checked against seismic actions: no seismic combination reaches '
    'this calculation, and ECP 201 §8 is not implemented yet.';

/// The same sentence for a drawing: identical words, one character changed.
///
/// A section sign renders as a box in some DXF readers, and a box on a drawing
/// that goes to site is a defect. The words stay the same; only the characters
/// differ, and they differ here so no drawing restates the sentence itself.
const String kSeismicNoteDxf =
    'Not checked against seismic actions: no seismic combination reaches '
    'this calculation, and ECP 201 clause 8 is not implemented yet.';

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
