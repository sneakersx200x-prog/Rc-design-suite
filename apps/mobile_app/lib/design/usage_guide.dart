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
          MaterialPageRoute<void>(builder: (_) => UsageGuideScreen(guide: guide)),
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

/// The guide as its own page: the flow, then the steps, then the limits.
class UsageGuideScreen extends StatelessWidget {
  const UsageGuideScreen({super.key, required this.guide});

  final UsageGuide guide;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurface.withValues(alpha: 0.62);
    const arabic = ['NotoSansArabic'];
    TextStyle style(double size, Color colour, {FontWeight? weight, double h = 1.45}) =>
        TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: arabic,
          fontSize: size,
          height: h,
          color: colour,
          fontWeight: weight,
        );
    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: scheme.surface,
        title: Text(
          guide.title,
          style: style(16, scheme.onSurface, weight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: scheme.primary.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  guide.subtitle,
                  style: style(9.5, muted),
                ),
                const SizedBox(height: 6),
                Text(
                  guide.flow,
                  style: style(12.5, scheme.onSurface, weight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (final s in guide.steps) ...[
            Container(
              padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
              decoration: BoxDecoration(
                color: scheme.onSurface.withValues(alpha: 0.03),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: scheme.onSurface.withValues(alpha: 0.10),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: scheme.onSurface.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      s.n,
                      style: style(
                        11,
                        scheme.onSurface,
                        weight: FontWeight.w700,
                        h: 1.1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.title,
                          style: style(
                            12,
                            scheme.onSurface,
                            weight: FontWeight.w700,
                            h: 1.25,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(s.line, style: style(11, muted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (guide.notes.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'حدود الشاشة',
              style: style(11.5, muted, weight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            for (final n in guide.notes)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('•  ', style: style(11, muted)),
                    Expanded(child: Text(n, style: style(11, muted))),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
