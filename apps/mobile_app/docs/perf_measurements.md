# Where the frame time goes

Measured 25 December 2026 on the `train` tree, after the fixes on
`perf/settings-switch`.

**Every number here is a debug/JIT build of the Flutter test harness, not a
release build on a phone.** A release build compiles the same code AOT, and the
widget-building half of these numbers falls further than the arithmetic half
does. Treat them as a ranking and a before/after, not as the milliseconds he
will feel. No release number exists yet: there is no device here, and a Linux
desktop build needs GTK headers this environment does not have.

## The tool

- `test/screen_build_benchmark_test.dart` - every screen in `kNavCatalogue`,
  measured three ways: the first pump in the process, a **remount with a warm
  engine** (the honest per-open cost), and an in-place rebuild. The first pump
  carries the engine's own first-touch work - fonts, the text shaper, the first
  layer tree - and reading that as the screen's cost made the beams sheet look
  like 328 ms when it opens at 42 ms.
- `test/settings_switch_benchmark_test.dart` - one tap on language, report
  language and theme, through a root built the way `main.dart` builds it.
- `test/startup_benchmark_test.dart` - settings, `ensureLoaded`, the start
  screen alone, the start screen with its film, and the app root's first frame,
  measured separately so the launch check is not read as the screen.

All three write their numbers to a log as they go (`/tmp/*_bench.log`), so a run
that is cut short still holds what it reached.

## Numbers

| | before | after |
|---|---|---|
| launch, first frame of the app root | 863.6 ms | 455.8 ms |
| language switch, Settings open, beams underneath | 81.1 ms | 21.6 ms, rebuild lands on the next frame (30.0 ms), screen kept |
| the same switch, before LanguageScope | 81.1 ms | 33.2 ms (remount: screen thrown away and built again) |
| dark mode switch | 21.1 ms | 4.8 ms |
| beams, per open (remount) | 328 ms (first pump) | 42.0 ms |
| slabs | - | 67.9 ms open, 60.0 ms rebuild |
| punching | - | 57.4 ms open |
| columns | - | 28.8 ms open |
| projects list | - | 12.1 ms open |
| footings | - | 33.9 ms open |

## The sequence he describes, on the shipping head (`31281e38`)

The thumb's sequence, on the real root and on a real sheet: switch the language,
switch the theme, switch it again, go back. Debug/JIT.

| what | tap frame | settled |
|---|---|---|
| language, on the app root alone | 45.0 ms | 45.2 ms |
| language, Settings open over the columns sheet | 87.1 ms | 158.6 ms |
| theme, Settings open over the columns sheet | 26.3 ms | 140.3 ms |
| back to the columns sheet | 38.4 ms | 107.5 ms |
| language, Settings open with nothing underneath | 80.0 ms | 119.2 ms |

What this says: the cost is the switch itself - the Settings screen rebuilt -
not the heavy sheet underneath it (80 ms with nothing under it against 87 ms
with the columns sheet under it). The app root alone switches in 45 ms.

## What was actually wrong

1. **The launch frame computed the same building eleven times.** `_dashConcrete`,
   `_dashSteel`, `_dashFormwork`, `_dashFootings` and `_dashConcreteByElement`
   each ran the footing engine over a whole model; `_dashChecks` ran it again for
   its rows; `_dashModel()` ran four times. Inside the frame: design 250 ms,
   checks + plan + label 296 ms, widget construction 0 ms.
2. **A language tap wrote the whole project file** on the frame the words
   changed (`touch()` -> encode -> write), and bumped the revision twice.
3. **`notificationsEnabled()` was called from `build`**, so every rebuild of
   Settings opened a platform channel and started a three second timeout.
4. **`appTheme()` built two whole `ThemeData` on every build of the root** -
   which is every keystroke in the app.
5. **The beams sheet designed every line twice per frame** (strip and list) and
   twice again per rebuild.
6. **The slab badge asked every panel for its state three times per build**, and
   the build runs twice.

## Still open

- Slabs rebuild 60 ms: it is the panel rows, not the state pass. Instant
  response was judged more important than the 60 ms, so it stays.
- Frame 131 ms and analysis 135 ms on first open.
- `LanguageScope` is done: a switch rebuilds the screen where it stands, keeps
  its state, and no single frame of it passes 40 ms.
