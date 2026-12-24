# The engine is right and the caller hands it a constant

Four defects tonight had one shape. The engine was correct, its parameters were
`required`, and the caller passed a plausible number instead of reading one.

| where | the constant | what it cost |
| --- | --- | --- |
| the cap schedule | `qAllow: 250` | a footing sized for soil nobody measured |
| the beam schedule | `designLoadKnm2: 12.853` | the workbook's load, not this building's |
| the cap screen | the demo's allowable | a cap for the sheet's building |
| `bar_schedules_screen.dart` | `shortContinuity: 1, longContinuity: 1` | a/40 on a simply supported panel, thinner than the a/35 of 6-2-1-3-2 |

## Why `required` does not stop it

A `required` parameter stops a default value creeping in. It does nothing about
a caller who writes `1`. The type says "someone must supply this"; it cannot say
"someone must read this".

## The shape of the fix

The value has to come from a function the caller must call, so that the caller
has nothing to type:

```dart
// before: a design decision made by a literal
shortContinuity: 1,

// after: the same function the other screens call
final continuity = panelContinuity(p, model.panels);
shortContinuity: continuity.shortSide,
```

`panelContinuity` reads the edges the grid actually shares with its neighbours.
No new input, no default, no refusal: the model had the answer and the schedule
was not asking for it.

## How to spot the fifth one

Look for a number in an argument list that is not a variable, a field or a
constant with a clause behind it. A literal in a design call is a decision
nobody made on purpose.
