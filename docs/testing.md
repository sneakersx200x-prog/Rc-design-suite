# Testing the app

## Rendering tests: `toImage()` needs `tester.runAsync`

A test that turns a widget into a picture (`RenderRepaintBoundary.toImage`, then
`toByteData(format: ImageByteFormat.png)`) hangs forever inside `testWidgets`
and dies on the harness timeout, with no failing assertion to point at it. The
widget tester's fake clock never gives the image decode the real async gap it
waits on.

Wrap the conversion:

```dart
final png = await tester.runAsync(() async {
  final image = await boundary.toImage();
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return bytes!.buffer.asUint8List();
});
```

`pumpWidget` and `pumpAndSettle` stay outside the `runAsync` block; only the
conversion goes inside it. See `test/drawing_data_changes_test.dart` for the
helper.

## A drawing test must prove the drawing reads its data

A painter that ignores its fields renders the same picture for every design, and
a golden alone does not catch it: the golden was taken from the same broken
painter. `test/drawing_data_changes_test.dart` renders each drawing twice, with
two real designs, and fails when the two PNGs are identical. Any new drawing
needs a pair in that file.

## A golden guards the shape; the data test guards the reading

They answer different questions and neither replaces the other:

- A **golden** (`test/shot_*_test.dart`) fails when the picture changes. It
  cannot tell a drawing that reads its input from one that ignores it, because
  the golden was taken from the same painter. A cap drawn with 54 bars at
  42.5 mm passed its golden without a flicker.
- A **data test** (`test/drawing_data_changes_test.dart`) renders the same
  drawing twice from two real designs and fails when the two pictures are
  identical. That is the only check that proves the drawing reads its data.

So: a golden for review, a pair in the data test for correctness.

## Goldens for review

`test/shot_*_test.dart` render one drawing at 360 px wide with
`matchesGoldenFile`. Regenerate with `flutter test <file> --update-goldens`, then
look at the PNG: a golden that passes can still be an unreadable drawing.

## A harness that builds its own `MaterialApp` forgets the state the screen reads

Four tests failed in one night, and every one of them looked like something
else: a text in the wrong language, a pixel in the wrong place, a frame that
had moved. None of them was. Each harness had built its own `MaterialApp` and
never prepared the state the screen reads from `AppState` / `SheetScope` /
`context.palette`, so the screen drew a state nobody had set.

| test | what it looked like | what it was | the fix |
| --- | --- | --- | --- |
| `eq_render_demo_test` | an English bottom bar under an Arabic card | the harness set no language | `setUp(() => AppState.instance.setLanguage('ar'))` |
| `set_button_render_test` | a light golden against a dark render | the screen reads brightness from the app, not from the theme it is handed | `builder: appSheetScope` + `AppState.instance.setThemeMode('light')` |
| `force_line_screen_test` | four finders finding nothing | the screen prints Arabic, the finders looked for English | finders in the app's language, the influence tab by `ValueKey('infl-moment')` |
| `layout_screen_golden_test` | a tab that matched in no language at all | a bare `MaterialApp(home: LayoutScreen())` with no project, so the screen drew its empty state and the tabs were never built | give it the project, then find the tab |

**Read this before translating a string in a red test.** If a finder matches in
no language, the widget is not there, and the question is what state the screen
needed to build it. `find.byType` and a `debugDumpApp` at the failure point
answer it in a minute; rewriting the string answers nothing.

The same rule covers goldens: a frame drawn without the language, the theme,
the sheet scope or the project is a picture of a screen the app never shows,
and re-cutting it makes that picture permanent.

## A master cut by a harness that never set the language is a picture the app does not show

`zz_all_screens_shot_test.dart` builds its own `MaterialApp` with the theme and
the sheet scope and no language, so `AppState.language` fell back to `'en'`
(the project it makes carries no `app.language`) and every screen's chrome was
drawn in English. The masters were cut that way.

Measured, by adding `setLanguage('ar')` to that harness and running it:

| frame | English chrome (masters) | Arabic chrome |
| --- | --- | --- |
| `all_dark_beam_line.png` | **0.12%** | **11.38%** |
| `all_dark_bar_schedules.png` | **1.46%** | **18.56%** |
| `all_dark_aggregate.png` | 23.20% | 23.33% |

The frames that were nearly matching exploded when the language came in. That
is the proof: the masters were cut by the same English harness, so what was
being measured was not the screen, it was the harness's default.

Two consequences:

- **The central re-cut is cut in Arabic**, because that is the language the
  engineer reads, and a golden in the other one makes every future red be
  judged against a screen the app does not show.
- **The default belongs in `flutter_test_config.dart`, not in each test.** It is
  a `setUp` on the app's state, not a foundation debug variable, so it does not
  trip `debugAssertAllFoundationVarsUnset`. It cannot land before the English
  finders are converted: measured, it turns `beam_page_render_test` from green
  to red, because that test searches for an English string the app no longer
  prints. Same commit as the finders, or after them.

## An empty list is a row, not a gap

A screen that builds its rows from an engine's checks has one more state than
its loop shows: the engine produced none. A `for` over an empty list draws
nothing, and a section that draws nothing reads as "this element has no checks"
- which is the one thing it does not say. It is the same failure as a chip that
disappears: the reader cannot tell a clean element from an unfed screen.

So every feed returns rows, and an empty feed is the board's own row that says
so, with the reason. The board's `BoardState` already has the words for it:
`notComputed` with its reason, and `notApplicable` for a check the element does
not need. Neither is a silent gap, and neither is a zero.

## A screenshot offered as proof comes from the app's own frame

The rule, in one line: **every screenshot that goes out as evidence is rendered
through `test/app_frame.dart` with the language the user runs, right to left,
and the sheet scope the app root publishes.** Not a `MaterialApp` a test built
for itself.

`appFrame(home, language: 'ar')` is that frame: the app's theme, the reader's
direction above the navigator, and `appSheetScope` for the palette. A harness
that builds its own `MaterialApp` gets none of the three, and then the picture
is of a screen nobody runs.

Three times in one day the same root cause was found by looking at a picture
rather than at a test:

| What the picture showed | What the harness had done |
| --- | --- |
| every chip in English on an Arabic screen | never set the language, so `isArabic` was false |
| icons drawn as empty squares | never loaded the app's fonts |
| the sheet's toolbar in English while the app prints Arabic | built its own `MaterialApp` instead of using the frame |

A golden recorded from such a harness is worse than no golden: it is a master
for a screen the app does not show, and every future red is judged against it.

What to do instead:

- Pump `appFrame(home, language: 'ar')`, and give the proof the same viewport
  the app runs at (360 × 780 dp, `devicePixelRatio` 3).
- Tap and find by the words the app prints, which in Arabic are the Arabic
  words: a finder for `'WALL'` is a finder for a screen that is not the app's.
- Read the screenshot before sending it. The three faults above were invisible
  to the tests and obvious in the picture, which is the whole point of the
  picture.

## A branch that is dead, and how it is recorded

`perf-guards` (head `735d0743`) is merged by content, not by history: the two
guards it carries - `waits_have_a_way_out_test` and `no_raw_error_on_screen_test`
- are on `train-preview-ci39` with a `_FailingStore` that makes the failure real
rather than assumed. The branch itself is dead and is kept only so nobody
re-derives it. Do not merge it; merging it would bring back the version of the
guard whose failure was hoped for.
