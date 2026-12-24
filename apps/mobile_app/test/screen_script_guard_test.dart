@TestOn('vm')
@Tags(['spec'])
library;

import 'package:flutter_test/flutter_test.dart';

// THE SCREEN-SIDE SCRIPT GUARD - a specification, not a test yet.
//
// `report_latin_style_test.dart` holds the paper side: every string the report
// shell sets in the Latin style, captured from the real set, must carry no
// Arabic letters. It works because paper has one funnel - ReportShell._cap.
// A screen has none: text is built in a dozen widgets, in a dozen places.
//
// The screen needs the same check, and it has to be built by walking the tree:
//
//   1. Pump the screen under the app frame, in Arabic, at 360 and 390.
//   2. Walk every Text widget under it with `tester.widgetList<Text>(...)`.
//   3. Read the style's primary font family. `Manrope` is the Latin face,
//      `NotoSansArabic` the Arabic one; a style that names Manrope with the
//      Arabic face as its fallback is a LATIN style.
//   4. Classify the string: Arabic letters (U+0600-U+06FF), Latin letters
//      (A-Za-z), or neither (a number, a unit, a symbol).
//   5. Fail when an Arabic-bearing string sits in a Latin style, or a
//      Latin-word-bearing string sits in the Arabic face.
//
// The second half is the one that matters as much as the first, and it is the
// one that would have caught this screen's own defect: six English section
// headings - THE ANSWER, WHAT IS STILL MISSING, THE CHAIN, STEP BY STEP, THE
// STOREYS, THE CHECKS - on a page whose every other word was Arabic. They were
// not a translation gap; the Arabic was in the dictionary the whole time and
// the screen never asked for it. Nobody saw it until a person looked at a
// picture of the page.
//
// Two things to get right when this is built, so it does not become noise:
//
//   - A string that is only symbols, numbers or units passes either way.
//     `F_b 257.5`, `p.116`, `8-4-1-1` and `mm` are not English words.
//   - A deliberate mixed line is not a failure: the answer strip pairs an
//     Arabic label with a Latin symbol in two Text widgets, and each one is
//     single-script on its own. The guard reads each Text, not each row.
//
// It belongs in the tree as a skipped test so the next agent finds the spec by
// running the suite, instead of re-deriving it from a message.
void main() {
  test(
    'every Text on a screen is one script, and in the face for that script',
    () {
      // Deliberately empty: the specification is the comment above.
    },
    skip:
        'Specification, not a build: the walk and the two assertions are '
        'described in the header of this file. Build it before the next screen '
        'is translated, not after.',
  );
}
