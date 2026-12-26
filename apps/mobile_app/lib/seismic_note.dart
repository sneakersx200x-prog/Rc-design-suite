import 'package:material_ui/material_ui.dart';

import 'l10n.dart';
import 'design/tokens.dart';
import 'seismic_note_text.dart';

/// The one line the footing and pile screens carry about seismic actions.
///
/// It is here rather than copied into both screens so the two cannot drift, and
/// the same sentence is on the PDFs and the drawings. The wording is about what
/// reaches the screen, not about what the clause asks: the app has no seismic
/// combination in its load chain, so the screen is not withholding a check, it
/// has nothing to check against - and the sentence now says what to do about
/// that, because a caveat with no action is a caveat a reader skips.
class SeismicNote extends StatelessWidget {
  const SeismicNote({super.key});

  static const String text = kSeismicNote;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The review colour, not the muted one: this is a caveat about the
          // whole design under it, and the app paints caveats in this colour.
          Icon(
            Icons.warning_amber_rounded,
            size: 13,
            color: context.palette.review,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              tr(text),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 9.5,
                height: lineHeight(1.45),
                color: context.palette.review,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
