# Functions computed with no caller

The list the capabilities guard reads. A function that computes something and
is called by nobody is a defect, not unfinished work: the wrong number shows up
on a page and gets argued with, and the orphan waits forever looking like work
that was done. `work-rules.md` carries the rule; this file carries the list.

## How the list is made

A scan over `apps/mobile_app/lib`, not a reading:

1. Every identifier of eight characters or more, counted over every `.dart`
   file under `lib/`.
2. Every `static` declaration in the engine files (`*engine*.dart`,
   `*seismic*.dart`) whose name is one of those identifiers.
3. A name whose count is 1 appears only where it is defined: no caller in
   `lib/`, and tests are not a caller.

The scan is deliberately narrow. It does not prove a function is reachable, and
it does not see a function called through a tear-off or a string. It finds the
plain case, which is the one that keeps happening.

## The list, 24 December, after the two fixes below

| function | file | what it computes | state |
|---|---|---|---|
| `verticalElastic` | `lib/seismic_engine.dart:654` | Eq (8-6) to (8-9), p.124: the elastic vertical spectrum, on table (8-5)'s T_B 0.05, T_C 0.15, T_D 1.0 and factor 3.0 | **orphan.** Nothing calls it. The page prints the row «مش منفّذ» under 8-5, which is the honest label for it, and this line is what keeps it visible instead of letting the label stand in for the work |
| `verticalAgRatio` | `lib/seismic_engine.dart:532` | table (8-5): the vertical a_g as 0.45 or 0.90 of the horizontal | orphan by the same call: its only caller is `verticalElastic` |

### Fixed today, kept here so the guard can see the shape

| function | was | now |
|---|---|---|
| `jointCapacity` | tests only, no caller since it was written (`seismic_engine.dart:1762`) | called by `portal_frame_engine.dart _jointChecks`, printed as 6-8-2-3-2 (ج) with both sums |
| `detailingOpen` | defined in `seismic_detailing.dart`, read by nothing | still open: the page reads `detailingClauses`, `detailingCount` and `detailingReason`, and the count of open items is what a reader asks for. Either it goes on the page or it goes |
| `detailingCount` / `detailingReason` | read by the page and the card, not by anything that decides | read where it is shown; R is decided by `detailingMet`, which the page does not print. Not an orphan, but the pair a reader sees is not the pair the number is made from |

## What the guard should do with it

- Fail a build that adds a `static` computed function with no caller, unless the
  name is on this list with a reason.
- Fail a build that leaves a name on this list for more than one release without
  a reason dated.
- Treat a caller that is itself an orphan as no caller. `verticalAgRatio` is the
  example: one call, from a function nothing calls.
