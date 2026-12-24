# design-direction

**Empty on purpose.** Nothing here is a direction any more: the user's own
reference deck and Flutter zip (`ASTRUCT-dashboard-design.pdf`,
`ASTRUCT-flutter-dashboard.zip`) are the base for the interface, and the app
agent implements from those. This folder keeps one file: this record.

## What was removed, and why

**25 December — the home and the entry line.**

| File | Why it went |
|---|---|
| `home_black_v2.html`, `renders/HOME_BLACK.png` | The home direction. The user's own reference is the home now; a second mock invites building from the wrong source. |
| `assets/mark.png`, `assets/start_drawing.png` | Byte copies of `apps/mobile_app/assets/brand/`. A second copy drifts from the real one. |
| `assets/mark_a.svg` | A redrawing of the letter A. The user asked for his own file: «عايز نفس اللوجو مش حاجه من اختراعك». |
| `assets/building.svg`, `assets/building_4x.svg` | Superseded by the app's own `elevation_painter.dart` and `plan_painter.dart`. |
| `fonts/` (37 files) | Only needed to render the mocks above, and IBM Plex Mono is a font the app decided not to carry. |
| `start_after.html` | The scaffold that produced the two renders. |

**25 December, second pass — the start screen is closed.**

| File | Why it went |
|---|---|
| `renders/START_AFTER.png`, `renders/OPEN_AFTER.mp4` | They showed the start screen with a still drawing and no motion. The user chose otherwise: he sent the mark himself and said «حط اللوجو دا مع لوجو التطبيق بدل الشبكة دي واظبط حجمه وخليه متحرك زي ما هو», and after it shipped he said «تمام حلو». The small moving mark is the decision; a still drawing is a rejected alternative. |
| `spec/00_start.md`, `spec/00_intro_motion.md` | They specified the large-A intro and the 9200 ms alternation, which the user asked to remove. A file that describes the opposite of the decision makes the next reader build the wrong thing. |
| `spec/WIDGET-SPEC-black.md` | Superseded by the user's reference for the home and the shell. |

## What is left

Nothing to build from. `spec/` keeps the painter and element-screen specs that
the reference does not cover, and `spec/REFERENCE-AUDIT.md` records where the
user's reference conflicts with the app's rules and tokens.
