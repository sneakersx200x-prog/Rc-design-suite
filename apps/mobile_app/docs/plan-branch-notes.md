# The plan branch, and why it collides with `train`

`train` does not contain a second implementation of the plan editor. It contains
cherry-picked copies of this branch's own commits, so the same patch exists under
two hashes, and every merge between the two raises the same add/add conflicts on
`plan_editor.dart` and its neighbours.

## The four copied commits

| On `train` | Here | Stable patch-id |
|---|---|---|
| `fbb2d6a` | `870fab0` | `75fb4f852908` |
| `4447f9a` | `b14f5bc` | `35fdca8ced4e` |
| `a5f1340` | `4f39dd2` | `868ae1c295ef` |
| `ef0f5ab` | `ea02bb2` | `033a33079727` |

The author timestamps are identical to the second in each pair, and the committer
timestamps on `train` are about a minute later - which is what a cherry-pick
looks like. Check it, do not take it on trust:

    git show ef0f5ab | git patch-id --stable     # 033a33079727
    git show ea02bb2 | git patch-id --stable     # 033a33079727

## What that means for a merge

- The four shared files (`plan_editor.dart`, `plan_draw_section.dart`,
  `plan_screen.dart`, `test/plan_editor_test.dart`) should be taken from this
  branch. Nothing on `train` is lost: every line it has that this branch does not
  is a line this branch replaced on purpose (215 insertions and 13 deletions on
  `plan_editor.dart`, 353 and 3 on `plan_draw_section.dart`, 5 and 0 on
  `plan_screen.dart`, 56 and 3 on the test).
- The files that exist only here are added as they are: `plan_topology.dart`,
  `plan_columns.dart`, `columns_store.dart`, `beams_store.dart`,
  `member_graph.dart`, and the four tests `plan_columns_test`,
  `plan_column_judge_test`, `plan_beam_judge_test`, `walls_two_writers_test`.

## The one line to not take from `train`

`plan_draw_section.dart` here writes a wall with `saveWallRow(...)`, not with
`saveWalls([...walls, row])`. The old form is the two-writer data loss fixed in
`af451ba`: the walls screen holds the whole list and writes it back, so a wall
drawn while that screen is open is written away. If a merge brings the old line
back, `walls_two_writers_test` fails - and that failure is the alarm, not a test
that needs adjusting.
