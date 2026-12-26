// How to use a screen, in the screen's own words.
//
// The app has a guide for the code behind each element (lib/guide_steps.dart):
// every step, its clause and its page. That is a document for checking a
// number. It is not an answer to "أعمل إيه هنا؟", which is the question he asks
// when he opens a screen and finds a drawing, six sliders and no sentence
// saying what to touch first.
//
// So this is the other guide, and it is one pattern for every screen:
//
//   - one line that says the flow, first, because the flow is the thing he was
//     missing: what to do, in order, in a single sentence;
//   - then the steps, one short line each, numbered;
//   - then what the screen refuses to do, if anything, so the limits are not
//     found by accident.
//
// It is deliberately not a paragraph. He asked for the flow in the first two
// lines, and a paragraph is what he was already not reading.
//
// KNOWN GAP, not a finished thing: the guide text in the data files is Arabic
// only. A project set to English draws an English screen with an Arabic guide
// behind this row. The fix is a translation pass over the guide data (each line
// through the dictionary), and until it is done this stays a gap rather than
// becoming an English screen that quietly instructs in Arabic.
import 'tokens.dart';

import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import 'usage_guide_screen.dart';

/// One step: a number, a name, and the line that says what to do.
class UsageStep {
  const UsageStep(this.n, this.title, this.line);
  final String n, title, line;

  /// The step in the screen's language. The number is a digit like any other,
  /// so it moves with the language too: an Arabic-Indic numeral in an English
  /// list is the same defect as an Arabic sentence in an English line.
  UsageStep localized() =>
      UsageStep(isArabic ? n : _latinDigits(n), tr(title), tr(line));
}

/// The same numeral in Latin digits, so a step number follows the language of
/// the list it sits in.
String _latinDigits(String s) => s.replaceAllMapped(
  RegExp('[\u0660-\u0669]'),
  (m) => '${m.group(0)!.codeUnitAt(0) - 0x0660}',
);

/// A screen's usage guide.
class UsageGuide {
  const UsageGuide({
    required this.title,
    required this.subtitle,
    required this.flow,
    required this.steps,
    this.notes = const [],
  });

  final String title, subtitle;

  /// The whole flow in one line. This is the first thing the reader sees.
  final String flow;

  final List<UsageStep> steps;

  /// What the screen does not do, said before it is found out.
  final List<String> notes;

  /// The guide in the screen's language. This is the one place the language is
  /// chosen for a guide: the guides are const data, so they cannot call tr()
  /// while they are built, and every surface that draws one draws this.
  UsageGuide localized() => UsageGuide(
    title: tr(title),
    subtitle: tr(subtitle),
    flow: tr(flow),
    steps: [for (final s in steps) s.localized()],
    notes: [for (final n in notes) tr(n)],
  );
}

/// The row that opens the guide, written where a reader looks for content:
/// under the title, before the first number.
/// The guide as a button in the sheet's header.
///
/// The row costs about fifty pixels of vertical space above the answer, and the
/// stairs sheet has a test that says the answer sits close behind the claim -
/// he asked for that, and the row pushed it from 226 to 273. A header button
/// keeps the guide one tap away and gives the space back to the answer, which
/// is the thing the screen exists to show.
class UsageGuideButton extends StatelessWidget {
  const UsageGuideButton({super.key, required this.guide, this.label});

  final UsageGuide guide;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final g = guide.localized();
    return IconButton(
      tooltip: label ?? g.title,
      icon: const Icon(Icons.menu_book_outlined, size: 20),
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => UsageGuideScreen(guide: g)),
      ),
    );
  }
}

class UsageGuideRow extends StatelessWidget {
  const UsageGuideRow({super.key, required this.guide, this.label});

  final UsageGuide guide;

  /// Overrides the guide's title on the row, for a screen with more than one
  /// guide (the influence screen has one per tab).
  final String? label;

  @override
  Widget build(BuildContext context) {
    final g = guide.localized();
    // The sheet's palette: this row sits on a sheet, and the Material scheme
    // is a different app's colours that happen to look right in the day.
    final p = context.palette;
    final muted = p.muted;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => UsageGuideScreen(guide: g)),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: p.hairline),
            color: p.brand.withValues(alpha: 0.06),
          ),
          child: Row(
            children: [
              Icon(Icons.menu_book_outlined, size: 15, color: p.brand),
              const SizedBox(width: 8),
              // Flexible, and it ellipsises: the title is a sentence in Arabic
              // («دليل شاشة الإطار الجاسئ») and at 360 dp it was wider than the
              // row, so the Row overflowed by 14 px with the flow text beside it
              // asking for room it did not have. The row is a label and a hint,
              // not a page: the title gives way before the hint does.
              Flexible(
                child: Text(
                  label ?? g.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: p.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  g.flow,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 9.5,
                    color: muted,
                  ),
                ),
              ),
              Icon(Icons.chevron_right, size: 16, color: muted),
            ],
          ),
        ),
      ),
    );
  }
}
