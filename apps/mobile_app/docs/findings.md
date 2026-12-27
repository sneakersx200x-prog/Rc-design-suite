# Findings that outlive the bug

Rules learned from defects found in this app, each with the defect that taught
it. They are here because the same shape keeps arriving under a new name.

## A failure stays the size of its cause

A missing number is a missing number. It is not a missing column, and it is not
a missing building.

The column engine refused **every column** when one storey group had no moment:
`groupMoment` returned null for the group above the model's storeys and
`_designLocation` returned an empty list for the whole column. A three-storey
model designed against a five-storey config produced nine refused columns, each
one silent about the single group that was actually missing.

The scope of a refusal is part of what it says. A group with no moment is a
group not computed; the other groups of that column are computed and sound, and
the column's own state is `partial` - not `pass`, because it is incomplete, and
not `fail`, because nothing failed. The summary names what is missing: "4 of 5
groups computed; storey 3 has no moment."

Read it upward: a partial column is not a refused building, and a building with
one unanalysed member is not an app that says "failed". One clear sentence at
the level of the mismatch beats nine errors scattered over the columns.

## A comment that describes a hole which is not there

`frame3d.dart` said the solver had no diaphragm long after `Frame3Diaphragm`
was added; `lateral_cases_for_project.dart` said "this file is the join" while
the wind join was never written; `tributaryHeights` returned `(above + below)/4`
under a comment that says `(above + below)/2`. Each one sent the next reader to
build what already existed, or to trust a number that was half what it claimed.

A function nothing calls cannot contradict itself loudly enough to be noticed.
Grep the callers before believing the doc.

## A printed number is the number that was compared

`t_c = 1238 >= 0.8 t_b = 1238` beside a 1548 mm beam reads as a false
statement: 0.8 x 1548 is 1238.4. The code compared 1238.4 and the condition
held; both sides were printed with `.round()`. A reader who checks the
arithmetic and finds it wrong learns to stop checking, which costs more than the
rounding saved.
