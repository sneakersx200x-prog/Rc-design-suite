# Testing this app

What a failing test here usually means, and what to check before changing the
test or the code. Each entry is a failure that cost time and the reading that
settled it.

## `Bad state: No element` on a widget that is on the screen

A `SheetScaffold` sheet is a `ListView`, and a `ListView` builds the children
around the viewport, not the whole list. A widget below the fold has no element
at all, so `find.byType(...)` returns zero and `tester.widget(...)` throws
`Bad state: No element` - a message that reads like "the screen does not draw
it" and means "the list has not built it yet".

Before concluding the screen is broken: scroll to it.

```dart
for (var i = 0; i < 40 && find.byType(TheWidget).evaluate().isEmpty; i++) {
  await tester.drag(find.byType(ListView).first, const Offset(0, -600));
  await tester.pumpAndSettle();
}
```

The column sheet's section drawing is the case this was found on: the drawing
was there all along, with the design's 25 mm cover and not the painter's 40,
under the group's checks, ties and inputs. The test had never scrolled.

## The app holds no fallback for f_cu and f_y, or for the cover, or the haunch

A screen handed a project with no grades designs nothing: it blocks its inputs
and names what is missing, and a test that expected a designed element fails
looking for a number that was never computed. The fixture enters the project's
own values - 30 and 400 from his sheet (Inputs C27/C28), the cover module's
fields, the 400 mm haunch - and clears the project in `tearDown`. Setting it
once at the top of `main` is not enough: the `tearDown` of the first test
clears it for the second.

## A red test may be mine, not the base's

`plan_editor_model_test` was red because the same branch had replaced the very
strings it looked for. Read `git log` on the screen the test drives before
blaming the base branch.

## An expected number is a claim about the model

When a default moves (a beam depth from 0.60 to 0.70, a flange clamp, a grade
entered), the expected number moves with the arithmetic, and the comment beside
it should carry the arithmetic. Never re-baseline a number to whatever the code
now prints: if the code is wrong, the number is wrong in the same direction.

## A test can be right and the engine wrong

`beam_torsion_review` asked for the clamped flange width to be the width the
design used. The review line beside it said so, and the minimum steel was
computed on the entered width - one result, two widths. The test was right; the
engine was fixed.

## Pending timers

`AppState.instance.touch` writes through the project store, which saves on a
400 ms debounce. A widget test that touches the project and then ends fails on
the timer, not on what it asked about: `await tester.pump(const
Duration(milliseconds: 500));` before the test returns.
