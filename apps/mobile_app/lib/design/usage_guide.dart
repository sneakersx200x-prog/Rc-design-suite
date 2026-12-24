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
import 'package:material_ui/material_ui.dart';

import 'usage_guide_screen.dart';

/// One step: a number, a name, and the line that says what to do.
class UsageStep {
  const UsageStep(this.n, this.title, this.line);
  final String n, title, line;
}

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
    return IconButton(
      tooltip: label ?? guide.title,
      icon: const Icon(Icons.menu_book_outlined, size: 20),
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => UsageGuideScreen(guide: guide)),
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
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurface.withValues(alpha: 0.62);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => UsageGuideScreen(guide: guide),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: scheme.onSurface.withValues(alpha: 0.14)),
            color: scheme.primary.withValues(alpha: 0.06),
          ),
          child: Row(
            children: [
              Icon(Icons.menu_book_outlined, size: 15, color: scheme.primary),
              const SizedBox(width: 8),
              Text(
                label ?? guide.title,
                maxLines: 1,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  guide.flow,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['NotoSansArabic'],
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
