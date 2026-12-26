# Screens whose harness enters less than the screen needs

A screen that designs needs the survey, the covers, the loads and the
footing inputs. A harness that enters some of them draws a refusal, or
worse a screen of zeros, and a golden of that is a picture of the test's
own gap. This is the scan, taken over the 29 golden-bearing files that
pump a design screen: what each one already enters, and what it does not.

Two kinds sit in this list and they are not the same:

- **Deliberate**: the file exists to photograph the refusal
  (`zz_refusal_shots_test`), the chrome (`zz_sheet_header_shot_test`,
  `zz_drawer_everywhere_test`), or a theme sweep where any content will
  do (`zzz_theme_sweep_test`, `zzz_theme_toggle_test`). Nothing to fix.
- **A gap**: the file asserts numbers or records a screen it expects to
  be designed, and the inputs it does not enter are why the picture is a
  refusal or a zero. These are the ones to repair.

| file | screens | enters | does not enter |
| --- | --- | --- | --- |
| `building_frame_golden_test.dart` | InfluenceScreen | none | enterSurvey, enterCover, enterLoads, enterFootingInputs |
| `column_card_render_test.dart` | ColumnScreen | enterCover, enterLoads | enterSurvey, enterFootingInputs |
| `column_fire_golden_test.dart` | ColumnScreen | enterCover, enterLoads | enterSurvey, enterFootingInputs |
| `column_grade_render_test.dart` | ColumnScreen | enterCover, enterLoads | enterSurvey, enterFootingInputs |
| `combined_footing_wiring_render_test.dart` | CombinedFootingScreen | none | enterSurvey, enterCover, enterLoads, enterFootingInputs |
| `footing_haunch_render_test.dart` | FootingScreen | none | enterSurvey, enterCover, enterLoads, enterFootingInputs |
| `footings_family_render_test.dart` | FootingScreen | none | enterSurvey, enterCover, enterLoads, enterFootingInputs |
| `goldens_test.dart` | SlabScreen, ColumnScreen | none | enterSurvey, enterCover, enterLoads, enterFootingInputs |
| `hall_frame_golden_test.dart` | InfluenceScreen | enterLoads | enterSurvey, enterCover, enterFootingInputs |
| `levels_load_chain_render_test.dart` | FootingScreen, LoadChainScreen, LevelsScreen | enterSurvey, enterLoads, enterFootingInputs | enterCover |
| `ribbed_screen_test.dart` | RibbedScreen | none | enterSurvey, enterCover, enterLoads, enterFootingInputs |
| `tie_render_test.dart` | ColumnScreen | none | enterSurvey, enterCover, enterLoads, enterFootingInputs |
| `tools_shots_test.dart` | InfluenceScreen, PunchingScreen | enterSurvey, enterCover, enterLoads | enterFootingInputs |
| `truss_free_golden_test.dart` | InfluenceScreen | none | enterSurvey, enterCover, enterLoads, enterFootingInputs |
| `zz_all_screens_shot_test.dart` | LoadChainScreen, InfluenceScreen | none | enterSurvey, enterCover, enterLoads, enterFootingInputs |
| `zz_bar_schedule_render_test.dart` | ColumnScreen, CombinedFootingScreen | none | enterSurvey, enterCover, enterLoads, enterFootingInputs |
| `zz_c4_shot_test.dart` | ColumnScreen | enterCover, enterLoads | enterSurvey, enterFootingInputs |
| `zz_card_themes_test.dart` | ColumnScreen | enterCover, enterLoads | enterSurvey, enterFootingInputs |
| `zz_columns_ar_test.dart` | ColumnScreen | none | enterSurvey, enterCover, enterLoads, enterFootingInputs |
| `zz_combined_values_shots_test.dart` | CombinedFootingScreen | none | enterSurvey, enterCover, enterLoads, enterFootingInputs |
| `zz_cycle_render_test.dart` | ColumnScreen | none | enterSurvey, enterCover, enterLoads, enterFootingInputs |
| `zz_drawer_everywhere_test.dart` | InfluenceScreen | none | enterSurvey, enterCover, enterLoads, enterFootingInputs |
| `zz_punch_grade_shots_test.dart` | PunchingScreen | none | enterSurvey, enterCover, enterLoads, enterFootingInputs |
| `zz_punch_render_test.dart` | PunchingScreen | none | enterSurvey, enterCover, enterLoads, enterFootingInputs |
| `zz_refusal_shots_test.dart` | FootingScreen | none | enterSurvey, enterCover, enterLoads, enterFootingInputs |
| `zz_sheet_header_shot_test.dart` | InfluenceScreen | none | enterSurvey, enterCover, enterLoads, enterFootingInputs |
| `zz_shots_test.dart` | InfluenceScreen | none | enterSurvey, enterCover, enterLoads, enterFootingInputs |
| `zzz_theme_sweep_test.dart` | FootingScreen, SlabScreen, ColumnScreen, CombinedFootingScreen | none | enterSurvey, enterCover, enterLoads, enterFootingInputs |
| `zzz_theme_toggle_test.dart` | FootingScreen, SlabScreen, ColumnScreen, CombinedFootingScreen | none | enterSurvey, enterCover, enterLoads, enterFootingInputs |

Fixed in this round: `levels_load_chain_render_test` (loads and footing
inputs), `hall_frame_golden_test` (loads, grades).
