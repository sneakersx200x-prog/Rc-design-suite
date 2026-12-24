# The palette, and the two commits that were held back

The reader chose the palette himself, and it is six colours: a black ground, a
raised surface one step off it, a grey for what is quiet, an olive, a green and a
red. There is no blue in it and no amber. `SheetPalette.dark` in
`lib/design/tokens.dart` carries his numbers.

## What each colour means

- **Olive `#8C9A32` is SELECTION.** The tab he is on, the option he picked, the
  field he is in. It never means «look here» and it is never a warning: a caveat
  painted olive would tell him it is the thing he chose.
- **Red `#E25348` is FAIL**: a full dot and the word in red.
- **REVIEW is not red.** A red ring, and the word in grey `#A6A6A0`. What needs
  a second look must not shout as loudly as what failed.
- **Green `#43B072`** exists only for the day the sheet itself says pass.
- The ground `#0B0B0A`, the surfaces `#141413` and `#1B1B19`, the borders
  `#2A2A26`, the grey `#A6A6A0`.

## The two commits, and which one was let in

Two changes were prepared together on the branch `tab-olive`, and the reader
decided them one at a time:

- `151c13b9` — the selected tab's rule is the palette's olive instead of
  `MColors.blue500`. **Accepted, merged into `seismic-delta`.**
- `104261f4` — `p.review` set to red. **Rejected.** Amber was not one of the six,
  but the answer to that is not red: red is FAIL, and a review that wears the
  failure colour is a review that reads as a failure. `p.review` is the grey of
  the six, and the ring that marks the row is what carries the red.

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
