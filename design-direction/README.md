# design-direction

**What is left here, and why.**

`renders/START_AFTER.png` and `renders/OPEN_AFTER.mp4` are the only surviving
artefacts of the visual direction. They answer one request from the user that
the reference deck does not cover, and that the app has not implemented:

> «صغير زي ما هو بس فيه ثانيه اللوجو ظهر فيها كبير بعدين صغر»

The start screen should open on the drawing at its final size, with no large
letter and no shrink: no `_Opening` (840 ms) and no `_SwitchingMark`
alternation (9200 ms) in `lib/design/start_screen.dart`.

They are **renders of that screen, not screenshots of the app**. Nothing in the
app looks like this today.

**Removed on 25 December, and why:**

- `home_black_v2.html`, `renders/HOME_BLACK.png` — the home direction. The
  user's own reference deck and Flutter zip are the base for the home now;
  a second home mock invites building from the wrong source.
- `assets/mark.png`, `assets/start_drawing.png` — byte copies of the app's own
  `apps/mobile_app/assets/brand/`. A second copy can drift from the real one.
- `assets/mark_a.svg` — a redrawing of the A. The user asked for his own file,
  not a redraw («عايز نفس اللوجو مش حاجه من اختراعك»).
- `assets/building.svg`, `assets/building_4x.svg` — superseded by the app's own
  `elevation_painter.dart` and `plan_painter.dart`.
- `fonts/` — only needed to render the mocks above, and IBM Plex Mono is a font
  the app decided not to carry (tabular figures on Manrope instead).
- `start_after.html` — the scaffold that produced the two renders.
