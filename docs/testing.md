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

## A cache key is a guard's blind spot

`building_screen` caches its column convergence and redraws only when the key
changes. The key was the geometry, so when the column config started carrying
the project's cover, the cached design would have survived the fix: correct code,
stale answer, and nothing red. The cover and the fire period are in the key now,
and any cached design that starts reading a new input owes its key that input -
the test suite cannot see a stale cache, because the code it calls is right.
