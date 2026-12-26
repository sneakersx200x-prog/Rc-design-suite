# The capability guard

His words, 24 Dec 2026: «مش عايز حاجة من اللي عملناها تضيع» - nothing we made may
be lost. The app carries a lot of work now, and until this guard the only thing
that noticed a piece of it going missing was him, later, on his phone.

Three pieces, all of them gates in CI and steps in `tool/preflight.sh`:

| what | where | fails when |
| --- | --- | --- |
| the register | `tool/capabilities.tsv` | a capability's proof is gone, skipped, or proves a namesake |
| the register, checked | `tool/capability_gate.py` | coverage, duplicates, builders, the floor, the gap list |
| the tree | `tool/tree_regression.py` | a file under `tool/` or `tools/` is older than `origin/train` |
| one file alone | `tool/tests_alone.sh` | a changed test file passes in the suite and fails on its own |

## The register

One row per capability:

```
id              module.beams | screen.panel_screen | engine.beam_engine | check.ld-by-grade | tool.citecheck
kind            module | screen | engine | check | tool
title           what he would call it
where           the file it lives in, under lib/ (or the script under tool/)
proof           test/file_test.dart::the test name
                test/screens_from_home_test.dart::walk:SlabScreen
                tool/citecheck.py
                two proofs are separated by " ; "
status          proven | gap
```

`proven` rows are held to their proof: the file must exist, the test must be
there, it must not be skipped, its file must not carry a tag the run leaves out
(`golden`, `diagnostic`, `live`, `spec`), and it must import the file the row
covers - a proof that imports nothing near the capability is proving a
namesake. A `tool/` proof must be run by `tool/preflight.sh`: a checker the gate
never runs proves nothing.

`gap` rows are capabilities with no proof. They are listed in
`tool/capability-gaps.tsv` with the reason and the next step, and the gate fails
when one of them gains its proof and stays on the list. `tool/capability-floor.txt`
records how many rows and how many gaps there are; a merge cannot drop rows and
stay green.

## What the guard holds, and what each piece was built for

Every one of these happened in one day:

| the loss | what catches it now |
| --- | --- |
| a merge brought `citecheck.py` and `gen_pending_clauses.py` back 87 lines, and the register reported 61 citations that were not there | `tool/tree_regression.py`, rule 1 |
| the Charts tab was built twice on two branches because nobody could see it existed | `capability_gate.py`, one title over two files; `check.catalog` rows |
| `kPlannedModules = 18`, typed by hand, nothing computes it | `check.planned-modules`, an open gap in `tool/capability-gaps.tsv` |
| `const supportWidth = 350.0` in the stairs hid a real failure | `check.stair-landing-bearing`: the sheet prints bearing, support and their sum, and the test holds the check to those numbers |
| `LdRule fcu = 30` printed 1037 mm where the project's grade gives 898 | `check.ld-by-grade`, `test/ld_rule_test.dart` |
| `+60` inside `steelPct`, so the percentage came from a section that is not there | `check.beam-steel-percent`, an open gap |
| the beam badge decided at 0.995 on its own while the column beside it used `DemandBand` | `check.demand-band`, `test/demand_band_test.dart` |
| Geotech and Aggregate were built, tested, and had no way in | every `module.*` row carries `walk:<Screen>`, and the gate fails when a screen in `lib/` is in no row |
| a test passed in the suite and failed on its own | `tool/tests_alone.sh` |

## Adding a capability

1. Build it, and write the test that would go red if it disappeared.
2. Add the row to `tool/capabilities.tsv` with that test as its proof.
3. If it is a screen, add a walk to `test/screens_from_home_test.dart` and raise
   `kScreens` and `kWalks` there - a screen he cannot open is not a capability.
4. If it is a catalog tile, `capability_gate.py` will find it: a tile with no
   builder, or with no row, fails.
5. Run `python3 tool/capability_gate.py` and `python3 tool/capability_gate.py --counts`.

No capability is ever removed from the register without the row going with it in
the same commit, and the floor moving down with a message that says why.

## Two things this guard learned the hard way

**A check is only as visible as the step that runs it.** The golden tests lived
inside `flutter test` behind a tag, CI excluded the tag, and sixty of them failed
before they measured a pixel - a check that could not fail, inside a run that
said green. This guard is a step of its own in `analyze.yml` and `apk2.yml`, so a
check that stops running shows up as a missing step in the log, not as a silence
inside another one. Do not fold it into the suite to save a step.

**A red is only a red on the head that ships.** `git checkout origin/train`
carries uncommitted files across, so the gate can read a branch's ledger against
the head's floor and call it a red on train. Three agents in one night reported
"train is red" from a tree that was not train. Read it like this, and say the
head in the same sentence as the verdict:

    bash tool/gate_state.sh              # origin/train, clean worktree
    bash tool/gate_state.sh <sha>        # any ref

It prints `gate state on origin/train (c00a4c32): green` or `RED`, after running
the gate, its selftest, the tree regression and the test-state check.

## The catalog is the file the drawer draws

The gate reads the doors from `lib/design/module_nav.dart`, and from nothing
else. It read `lib/design/home_premium.dart` until 26 Dec, and by then the app
had moved its catalogue: `module_nav.dart` carried 39 `NavEntry` and the old file
kept a design-page list of its own, so the gate was checking a grid the drawer no
longer drew. Twenty-three doors were outside it. A module added there neither
passed nor failed, and a module taken out of the drawer went on being counted.

One `NavEntry` is an id, a title, a group, an ink and a builder:

    NavEntry(
      'beams',
      'Beams',
      NavGroup.modules,
      ModuleInk.beams,
      (_) => const BeamsScreen(),
      blurb: 'Flexure, shear, stirrups',
    ),

so the row id is `module.<id>` and it must name the class the builder opens.
When the file is not in the tree the gate stops with `the catalog moved, and this
gate is reading a tree it does not know` rather than reading an older file: a
gate that falls back reports green about code nobody ships.

Two things follow. A new module is a row in the same commit that adds it. And
when the catalogue moves, the rows move with it: `page.slabs` became
`module.slabs`, `page.model` became `module.plan`, and the register kept one row
per door instead of two for the same screen.

## The rule this guard earned on ci39

**A guard that reads code or text needs a test on the reader, on edge cases, not
only on its rules.** On 26 Dec the number reader split `1e-9` into a 1 and a 9,
so a tolerance in a record comparison came back as three deciding numbers, and
the gate stopped the tree for three hours. Every rule test was green the whole
time: the rules were right, the reader was wrong. A reader that misreads says
"all clear" or "everything is lost", and both are worse than no guard.

The reader is tested by `python3 tool/number_guard.py --selftest`: six cases,
each one a line of Dart that broke it or would have. The gate's own reader of
the catalog is tested the same way, in `python3 tool/capability_gate.py
--selftest`: an entry with no builder, an entry whose builder `lib/` does not
declare, a title with an apostrophe in it (read whole, and paired with its own
id), and the catalog file not being there at all (it stops, it does not pass).

| case | what it holds |
| --- | --- |
| `(a - b).abs() > 1e-9` | a tolerance is one number, and it decides nothing |
| `// 6-31-a carries the note` above a limit | a clause number in the comment is a source |
| a note written over two lines | its text is text, not eight numbers |
| `capped < 50 ? 50 : capped` | a bare limit that decides is still found |
| `for (var r = 0; r < 6; r++)` | a loop bound is the shape of the code |
| `SizedBox(width: 12.0)` | a widget gap is not engineering |

It runs in `preflight.sh` and in both workflows, beside the gate's own selftest.
Apply the same rule to any guard added later that parses code, text, TSV or YAML.

## The floor is the count, not a round number

`tool/capability-floor.txt` carries `literals=227` and the ledger carries 227
rows whose source is `bare`. They are equal on purpose: a floor above the count
is slack, a floor below it is a gate that is already red. Equality means the very
next bare number fails the build. Check it in one line each:

    grep -c 'bare$' tool/engineering-literals.tsv
    grep -o 'literals=[0-9]*' tool/capability-floor.txt

## A number leaves the register for one of three reasons, and they are not the same

Every number the reader finds is either registered with a source or it is not.
When a registered number stops being registered, the row says which of three
things happened, because they mean different things to whoever reads it later:

- **fixed**: the code stopped holding a bare number. `3.141592653589793` in a
  screen became `math.pi`, and the number is gone because the code now names the
  constant. Nothing is owed and nothing is hidden.
- **exempted**: the number is still there and still a number, and a line with a
  reason says no decision turns on it. The reason is part of the exemption.
- **removed**: the number is not in the file any more because the line that held
  it is not there any more. This is the only one that can hide work, so a commit
  that removes a number says what it removed and why.

A row that does not say which of the three happened is a row nobody can act on.
