# Walls guide statuses against the current engine

Written down for the WallsEngine run. Not resolved here, and deliberately not
merged.

The guide agent's `walls-guide.json` marks 14 of its 17 steps `missing`: it says
the sheet has no cell for them. The engine in this build (`WallsEngine.run`)
returns 15 step values marked computed. Both cannot be right about the same
screen.

The two readings differ in what a step is. The guide's steps follow the printed
clauses, one step per clause the paper states, including clauses the engine
does not implement (6-8-3-6 non-seismic elements, 6-8-3-7 coupling beams). The
engine's steps follow its own fifteen values. A status of `missing` in the
guide means "the app has no step for this clause", which is true of those two
and untrue of the other twelve, where the engine does compute a value.

So the merge is held until the engine is rewritten: taking the guide's statuses
now would print on the wall screen that most of what the engine does does not
exist, and correcting them by hand would be a status written by us rather than
read from the page.

What the run has to settle, in order:

1. One step list, keyed so a step can be matched to an engine value.
2. For every step, is the status read from the page or derived from the engine?
   The guide's statuses are read; they win where they speak.
3. Re-render the wall guide goldens once, after the engine agrees.
