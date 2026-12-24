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

## The list, 24 December, after the four decisions

| function | file | what it computes | state |
|---|---|---|---|
| _none_ | | | the engine files carry no static computed function without a caller |

The list is empty because the four names that were on it were each resolved:
three were wired or shown, one was removed. An empty list is the guard's pass
state, not its switch-off.

### Resolved, with what happened to each

| function | was | now |
|---|---|---|
| `jointCapacity` | tests only, no caller since it was written (`seismic_engine.dart`) | called by `portal_frame_engine.dart _jointChecks`; printed as 6-8-2-3-2 (ج) with both sums, on the frame page and in its verdict |
| `detailingOpen` | defined in `seismic_detailing.dart`, read by nothing | shown: `_OpenItemsLine` on the seismic page prints «{0} من {1} بند لسه مفتوح» above the item list, from this function's own count |
| `verticalElastic` | defined in `seismic_engine.dart`, called by nothing but its own test | **removed.** The clause that consumes a vertical spectrum is 8-7-3-5-2 (p.145), «المركبة الرأسية لأحمال الزلازل», and what is read of it is its heading: the vertical component enters the six cases. Which six, and for which elements, is not read, so a vertical force has no load case to enter. A number with no consumer is worse than no number. It comes back with that clause and with a caller |
| `verticalAgRatio` | table (8-5)'s a_vg/a_g ratio, called only by `verticalElastic` | **removed with it.** An orphan whose only caller is an orphan is an orphan |

## What the guard should do with it

- Fail a build that adds a `static` computed function with no caller, unless the
  name is on this list with a reason.
- Fail a build that leaves a name on this list for more than one release without
  a reason dated.
- Treat a caller that is itself an orphan as no caller. `verticalAgRatio` is the
  example: one call, from a function nothing called, and both went together.
