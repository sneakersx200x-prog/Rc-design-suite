# The palette, and the two commits that were held back

The reader chose the palette himself: an absolute black ground, surfaces one step
off it, a grey for what is quiet, an amber for what needs a second look, white
for what he has selected, a green and a red. There is no blue in it and no olive.
`SheetPalette.dark` in `lib/design/tokens.dart` carries his numbers.

## What each colour means

- **The ground is `#000000`, not a very dark grey.** On an OLED panel `#0B0B0A`
  reads as dark grey beside the pixels that are actually off; he said «أسود
  مطلق». The surfaces sit above it at `#0D0D0C`, `#141413` and `#1B1B19`.
- **The accent `#F2F2EE` is SELECTION.** The tab he is on, the option he picked,
  the field he is in. It never means «look here» and it is never a warning: a
  caveat painted the accent would tell him it is the thing he chose.
- **The olive is gone.** It was given to selection for one round, he refused it
  by name («غير اللون الزيتوني اللي مع الاسود دا» and «الميكس مش احسن حاجه»), and
  white took its place. No surface wears it now.
- **Red `#E25348` is FAIL**: a full dot and the word in red.
- **REVIEW is the amber `#C77700`**, the app's own yellow, because he asked for
  the review to stay yellow as it always was. The red ring drawn on the row is
  what separates a review from a pass; the word keeps the amber.
- **Green `#43B072`** exists only for the day the sheet itself says pass.
- The borders `#2A2A26`, the grey `#A6A6A0`.

## The two commits, and which one was let in

Two changes were prepared together on the branch `tab-olive`, and the reader
decided them one at a time:

- `151c13b9` — the selected tab's rule is no longer `MColors.blue500`.
  **Accepted**, merged into `seismic-delta`, and its colour moved from the olive
  to the accent when the olive was refused.
- `104261f4` — `p.review` set to red. **Rejected.** Red is FAIL, and a review
  that wears the failure colour is a review that reads as a failure. `p.review`
  is the amber, and the ring that marks the row is what carries the red.

## The numbers on the page are Latin

The reader works in Latin numerals in engineering, and the Arabic text around
them stays Arabic. The seismic module's Arabic strings were written in
Arabic-Indic digits, and a page that prints «٨٥٪» beside «R = 4.25» is two
number systems on one line. Every number in the module's text is Latin now, and
the units with them.

Two things followed from that, and both had to be fixed with it:

1. A hyphenated reference inside an Arabic sentence comes out with its groups in
   the wrong order — a render printed 6-2-8-6 for 6-8-2-1 — because bidi gives
   the hyphen the paragraph's direction. `ltrRefs` in `lib/l10n.dart` isolates
   every hyphenated number on its way out, and `tr` and `trf` both go through it.
2. A displayed equation is one left-to-right run or it is not an equation. The
   line that read «(٠٫٨٠ × ٠٫٨٥ = ٤٫٢٥)» was the coefficients in the wrong order,
   and the reader multiplied it and got 0.68. The coefficients are now named
   constants in `lib/seismic_detailing.dart` that the calculation itself uses,
   and the page prints `5.0 × 0.85 = 4.25` from them, on its own line.

A check that looks for numbers has to look for Arabic-Indic digits as well as
Latin ones. The citation scan missed four clause references that were written
`٦-٨-٢-٢` until the numerals became Latin, and the register read 88 where the
real number was 92. `[٠-٩]` and `[0-9]` belong in the same pattern, or every
clause written in Arabic walks past the gate.
