# Tests that cannot run against this tree

`beam_doubly_test.dart.pending` is not collected by the runner: the name does
not end in `_test.dart`, and that is deliberate. It imports
`package:monsha/beam_engine.dart` (the package is `astruct`) and it tests
`kTable41`, `kTable42`, `rMaxRowFor` and the doubly reinforced section search,
none of which exist in `lib/beam_engine.dart` on this tree. It came in from a
withdrawn branch, so renaming its import would only turn a compile error into
an undefined-name error.

It is kept rather than deleted because it holds hand-worked reference numbers
for cl. 4-2-1-2-d. To land it, the doubly reinforced path has to land first.
