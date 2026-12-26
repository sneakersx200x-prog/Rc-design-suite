# Screens whose harness enters less than the screen needs

Every test file that pumps a screen which designs, and what it enters before
it does. The suite's helpers live in `test/app_frame.dart`: `enterSurvey`,
`enterCover`, `enterLoads`, `enterFootingInputs`, and the combined
`enterDesignInputs` added to `goldens_test`.

A screen with no project, no loads and no cover does not design: it says
what is missing. A test that asserts a figure or records a picture of that
is measuring its own gap, which is how three slab masters and the hall
frame master turned out to be pictures of refusals.

- **GAP - pumps a design screen and enters nothing**: 44 files.
- **enters its own inputs** (through the helpers, or four or more direct
  touch calls): 22 files.
- **refusal by design** (the file's name says it is about a refusal):
  5 files.

| kind | file | screens | enters | direct touches | golden |
| --- | --- | --- | --- | --- | --- |
| GAP | `arabic_screens_test.dart` | ColumnScreen | none | 0 | - |
| GAP | `building_frame_golden_test.dart` | InfluenceScreen | none | 0 | yes |
| GAP | `chrome_actions_test.dart` | SlabScreen | none | 0 | - |
| GAP | `column_convergence_cycle_test.dart` | ColumnScreen | none | 0 | - |
| GAP | `column_notes_test.dart` | ColumnScreen | none | 0 | - |
| GAP | `column_screen_test.dart` | ColumnScreen | none | 0 | - |
| GAP | `column_seismic_state_test.dart` | ColumnScreen | none | 0 | - |
| GAP | `column_tie_screen_test.dart` | ColumnScreen | none | 0 | - |
| GAP | `combined_footing_result_first_test.dart` | CombinedFootingScreen | none | 0 | - |
| GAP | `combined_footing_wiring_render_test.dart` | CombinedFootingScreen | none | 0 | yes |
| GAP | `drawn_column_said_test.dart` | ColumnScreen | none | 0 | - |
| GAP | `footing_assumptions_test.dart` | FootingScreen | none | 0 | - |
| GAP | `footing_haunch_render_test.dart` | FootingScreen | none | 0 | yes |
| GAP | `footing_wiring_render_test.dart` | FootingScreen | none | 0 | - |
| GAP | `footings_family_render_test.dart` | FootingScreen | none | 0 | yes |
| GAP | `hidden_counter_test.dart` | BuildingScreen | none | 0 | - |
| GAP | `influence_load_drawing_test.dart` | InfluenceScreen | none | 0 | - |
| GAP | `pad_placement_test.dart` | BuildingScreen | none | 0 | - |
| GAP | `pick_and_floors_test.dart` | BuildingScreen | none | 0 | - |
| GAP | `ribbed_screen_test.dart` | RibbedScreen | none | 0 | yes |
| GAP | `screen_reachability_test.dart` | FootingScreen, SlabScreen, ColumnScreen, LoadChainScreen, LevelsScreen, InfluenceScreen, PunchingScreen, CombinedFootingScreen, RibbedScreen, BuildingScreen | none | 0 | - |
| GAP | `screens_360_scale_test.dart` | FootingScreen, SlabScreen, ColumnScreen, CombinedFootingScreen | none | 0 | - |
| GAP | `set_button_render_test.dart` | BuildingScreen | none | 0 | yes |
| GAP | `slab_thickness_cross_screen_test.dart` | SlabScreen | none | 2 | - |
| GAP | `slab_thickness_roundtrip_test.dart` | SlabScreen | none | 1 | - |
| GAP | `support_type_visible_test.dart` | InfluenceScreen | none | 0 | - |
| GAP | `theme_light_test.dart` | ColumnScreen | none | 0 | - |
| GAP | `thumb_sequence_test.dart` | ColumnScreen | none | 0 | - |
| GAP | `tie_render_test.dart` | ColumnScreen | none | 0 | yes |
| GAP | `trolley_position_test.dart` | InfluenceScreen | none | 0 | - |
| GAP | `truss_free_golden_test.dart` | InfluenceScreen | none | 0 | yes |
| GAP | `zz_all_screens_shot_test.dart` | LoadChainScreen, InfluenceScreen, BuildingScreen | none | 0 | yes |
| GAP | `zz_bar_schedule_render_test.dart` | ColumnScreen, CombinedFootingScreen | none | 1 | yes |
| GAP | `zz_columns_ar_test.dart` | ColumnScreen | none | 0 | yes |
| GAP | `zz_combined_values_shots_test.dart` | CombinedFootingScreen | none | 0 | yes |
| GAP | `zz_cycle_render_test.dart` | ColumnScreen | none | 0 | yes |
| GAP | `zz_drawer_everywhere_test.dart` | InfluenceScreen | none | 0 | yes |
| GAP | `zz_l10n_audit_test.dart` | FootingScreen, SlabScreen, ColumnScreen, PunchingScreen, CombinedFootingScreen, BuildingScreen | none | 0 | - |
| GAP | `zz_punch_grade_shots_test.dart` | PunchingScreen | none | 0 | yes |
| GAP | `zz_punch_render_test.dart` | PunchingScreen | none | 0 | yes |
| GAP | `zz_sheet_header_shot_test.dart` | InfluenceScreen, BuildingScreen | none | 0 | yes |
| GAP | `zz_shots_test.dart` | InfluenceScreen | none | 0 | yes |
| GAP | `zzz_theme_sweep_test.dart` | FootingScreen, SlabScreen, ColumnScreen, CombinedFootingScreen, BuildingScreen | none | 0 | yes |
| GAP | `zzz_theme_toggle_test.dart` | FootingScreen, SlabScreen, ColumnScreen, CombinedFootingScreen, BuildingScreen | none | 0 | yes |
| enters its own inputs | `column_card_render_test.dart` | ColumnScreen | enterCover, enterLoads | 0 | yes |
| enters its own inputs | `column_fire_golden_test.dart` | ColumnScreen | enterCover, enterLoads | 0 | yes |
| enters its own inputs | `column_grade_render_test.dart` | ColumnScreen | enterCover, enterLoads | 0 | yes |
| enters its own inputs | `cover_drift_screens_test.dart` | ColumnScreen | none | 7 | - |
| enters its own inputs | `drawing_design_values_test.dart` | SlabScreen, ColumnScreen | enterCover, enterLoads | 0 | - |
| enters its own inputs | `engine_screens_no_crash_test.dart` | FootingScreen, SlabScreen, ColumnScreen, LevelsScreen, PunchingScreen, CombinedFootingScreen, RibbedScreen, BuildingScreen | enterCover, enterLoads | 0 | - |
| enters its own inputs | `family_verdict_test.dart` | FootingScreen | enterCover | 0 | - |
| enters its own inputs | `footing_screen_test.dart` | FootingScreen | enterSurvey, enterCover, enterLoads, enterFootingInputs | 6 | - |
| enters its own inputs | `goldens_test.dart` | SlabScreen, ColumnScreen, BuildingScreen | enterSurvey, enterCover, enterLoads, enterFootingInputs, enterDesignInputs | 3 | yes |
| enters its own inputs | `hall_frame_golden_test.dart` | InfluenceScreen | enterLoads | 0 | yes |
| enters its own inputs | `levels_footing_tops_test.dart` | LevelsScreen | enterSurvey, enterLoads | 2 | - |
| enters its own inputs | `levels_load_chain_render_test.dart` | FootingScreen, LoadChainScreen, LevelsScreen | enterSurvey, enterLoads, enterFootingInputs | 9 | yes |
| enters its own inputs | `levels_test.dart` | LevelsScreen | enterSurvey, enterFootingInputs | 2 | - |
| enters its own inputs | `load_chain_add_footings_test.dart` | LoadChainScreen | enterSurvey, enterLoads | 0 | - |
| enters its own inputs | `openings_editor_test.dart` | LoadChainScreen, LevelsScreen | enterSurvey, enterLoads, enterFootingInputs | 4 | - |
| enters its own inputs | `screens_from_home_test.dart` | FootingScreen, SlabScreen, ColumnScreen, LoadChainScreen, LevelsScreen, InfluenceScreen, PunchingScreen, CombinedFootingScreen, RibbedScreen, BuildingScreen | enterSurvey, enterCover, enterLoads, enterFootingInputs | 2 | - |
| enters its own inputs | `slab_effective_span_test.dart` | SlabScreen | none | 4 | - |
| enters its own inputs | `slab_review_reason_test.dart` | SlabScreen | enterLoads | 0 | - |
| enters its own inputs | `slabs_screen_test.dart` | SlabScreen | enterSurvey, enterCover, enterLoads | 0 | - |
| enters its own inputs | `tools_shots_test.dart` | InfluenceScreen, PunchingScreen | enterSurvey, enterCover, enterLoads | 0 | yes |
| enters its own inputs | `zz_c4_shot_test.dart` | ColumnScreen | enterCover, enterLoads | 0 | yes |
| enters its own inputs | `zz_card_themes_test.dart` | ColumnScreen | enterCover, enterLoads | 0 | yes |
| refusal by design | `column_empty_project_test.dart` | ColumnScreen | none | 0 | - |
| refusal by design | `project_without_loads_test.dart` | FootingScreen, SlabScreen, ColumnScreen, LoadChainScreen, LevelsScreen, PunchingScreen, CombinedFootingScreen, RibbedScreen, BuildingScreen | none | 0 | - |
| refusal by design | `refusal_audit_test.dart` | CombinedFootingScreen | none | 0 | - |
| refusal by design | `slab_materials_no_default_test.dart` | SlabScreen | none | 7 | - |
| refusal by design | `zz_refusal_shots_test.dart` | FootingScreen | none | 0 | yes |
