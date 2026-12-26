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
