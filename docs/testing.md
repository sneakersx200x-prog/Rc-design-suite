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
