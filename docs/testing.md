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

## A golden of a refusal pins no number

A golden records whatever the screen draws, including a screen that has drawn
nothing. `test/hall_frame_golden_test.dart` pumped the hall frame tab with no
project open, so all three images showed "The detail needs fcu and fy from the
project" - and they passed, because a refusal is as reproducible as an answer.
The frame's numbers were never in the picture.

Open the project first (`setUp(projectWithMaterials)`), then look at the PNG
and check what it shows against hand arithmetic before recording it. A golden
worth keeping is one whose numbers you can verify on the image itself;
`goldens/influence_hall_frame_loaded.png` carries V = wL/2, the beam's H*h and
the crown's wL^2/8 - H*h, and each one was checked by hand from the picture.

The same trap wears other clothes: a fixture that fills in a plausible default
(`geotech_sample_360`) and a master image recorded from a tab that was still
refusing. All three pass, and none of them tests the thing they are named after.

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
