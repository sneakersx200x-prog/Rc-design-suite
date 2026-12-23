# How a screen gets its colours, and why a flip can miss one

Written after the theme-toggle test found that home does not come back to its
dark pixels, and that a warm-up render made the third pass come back in the
wrong theme entirely.

## The path today

`Sheet.p` is a global getter. It decides in this order:

1. `Sheet.inTree`, a mutable static published by the `MaterialApp` builder on
   every build (`Sheet.follow(Theme.of(context).brightness)`).
2. Failing that, `AppState.instance.themeMode`, the project's own setting.

Painters and const-bearing helpers read `Sheet.p` directly, because they have no
`BuildContext`.

## The two faults this shape allows

**Order inside a frame.** `Sheet.inTree` is published while the builder runs.
Anything that reads `Sheet.p` earlier in the same frame - a widget built before
the builder's side effect lands, a `static final` that captured the palette at
library load, a value passed into a constructor - reads the previous theme and
keeps it until it rebuilds for another reason.

**A subtree that does not rebuild.** A flip changes `ThemeData` and the global.
A widget whose inputs did not otherwise change can be skipped by the element
tree, and a colour it resolved on an earlier build stays on screen. This is the
same class of fault as the 3D panel and the plan rectangle, in a different
mechanism: those held a constant, this holds a resolved value.

## What the test showed

`test/zzz_theme_toggle_test.dart` renders each screen dark, light, dark and
compares bytes. Ten screens pass. Home differs only in an 18 by 19 pixel patch
at the wordmark - consistent with an asset image still decoding on the first
capture rather than with a cached colour.

Adding a warm-up render before the three captures made it worse: the third
capture came back in the light palette (ground 174,180,188 where the first had
7,23,41). That is fault two above, and it says the palette's resolution path
must be read before any screen is changed.

## The fix this points at

Give the palette a context-bound reader - `SheetPalette.of(context)` over
`Theme.of(context).brightness`, with the global kept only as the fallback for
painters with no context - and have the painters take the palette as a
constructor argument instead of reading the global at paint time. Then a flip is
a rebuild of a widget whose inherited dependency changed, and no screen can keep
a resolved colour: the dependency is what rebuilds it.

That is a refactor across every screen and every painter. It is not a corner
fix, and it should not be attempted alongside other work.
