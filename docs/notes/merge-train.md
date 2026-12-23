# The merge train

`train` is the branch that receives every agent's work before it goes to `build/app`.
It is not a place to edit: a change is made on a branch, and the train takes the
commits. This note is about the two ways that has gone wrong, because both looked
fine in a diff.

## A bundle can carry the same sentence twice

The dictionary `apps/mobile_app/lib/l10n.dart` is a Dart map, and `tr()` returns the
**key itself** in English. So a key is the sentence a person reads, and a key typed
with a long dash (—) is a different key from the same sentence typed with a short
one (-).

A bundle arrived with `"The cover is his workbook's 50 mm and the depth to the steel
is one and a half bar diameters, …"` typed with a long dash, while the dictionary
already held the same sentence with a short one. The analyzer reports this as
`equal_keys_in_const_map`, an **error**, not a warning: the build stops. Nothing in
the bundle's own checks caught it, and a diff read by eye sees one sentence added,
not two keys.

The rule: **a bundle from another agent is checked by the analyzer before it is
merged, not by reading the diff.** Run `flutter analyze` on the merged tree, not only
on the branch it came from.

## A squash can turn other people's work into deletions

`git merge --squash` of a branch built on an old tree rewrote `lib/l10n.dart` and
turned 223 lines of other agents' Arabic into deletions. Every test passed, because
the deleted keys were not the ones the tests looked up. The Arabic simply went back
to English on the screens that used them.

The rule: after any merge that touches the dictionary, compare it against the commit
before the merge:

```sh
git diff <before> -- apps/mobile_app/lib/l10n.dart | grep -c '^-[^-]'   # must be 0
```

## The guard

`.github/workflows/analyze.yml` runs an `l10n guards` step **before** `Analyze`, and
that order is the point: `Analyze` compiles, and a duplicate key or a missing key
breaks the compile. A guard that runs after the compile never runs on the pushes it
exists to stop.

The step checks three things:

1. **No line of `lib/l10n.dart` was deleted** against `github.event.before`, the
   commit this push replaced. It prints the lines it counted, so the message says
   what was lost.
2. **The key count did not fall.** A key removed while another was added keeps the
   line count healthy and still loses a sentence, which is exactly how the duplicate
   above arrived.
3. **An absolute floor of 1116 keys**, for a push whose base commit is not in the
   clone (a new branch, or a force push from nothing). `checkout` uses
   `fetch-depth: 0` so the base is there when it can be.

The sentence count that the tests print (`checked N long sentences, 0 missing`) is a
coverage number, not a floor: it counts the long `tr()` literals that resolve to a
key. It cannot see a key that was deleted while an unused one was added. That is why
the guard counts keys.
