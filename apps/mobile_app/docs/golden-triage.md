# Golden triage

Every master in the tree that a run of the golden suite reported red, with the class
that decides what happens to it. A row without a class is not a finding yet.

How this was measured, and the rule that decides where the time goes:

- The classification is measured, not eyeballed. A master older than the last
  change to what draws it is `stale-master`; a master newer than that change and
  still red is a real defect, because nothing about the screen moved since it
  was recorded. The freshness comparison here is `git log -1` on the master
  against `git log -1` on `lib/`: a master committed after the newest lib change
  cannot be stale.
- **The name decides between `refusal-master` and `setup-gap`, not the picture.**
  `x_footings_refusal` is named for a refusal, so its refusal is the screen.
  `x_combined_design` is named for a design and photographs "No combined
  footing is designed: 3 missing", so the test never entered the three inputs
  and has never photographed a design.

Classes:

- `setup-gap` - the test never enters what the screen needs, so it photographed a refusal
  or a leftover project. The test is fixed, not the master. This is the first class to clear.
- `number-moved` - a figure changed. Never recorded: it goes to the owner of that number.
- `refusal-master` - the refusal is the intended screen. Recorded after the chrome, with the
  reason written beside it.
- `size-changed` - a different viewport. A different picture, not a pixel difference.
- `master-without-chrome` - the master is the bare screen; the render is the screen inside the
  app. Recorded once, by provenance, for the whole family.
- `stale-master` - the master predates a named change: a feature, a palette, a chrome commit.
  Recorded with the commit named.
- `unclassified` - not looked at yet.

Measured 26 December 2026: 217 masters red out of the tree's 417.

| master | diff | class | why |
| --- | --- | --- | --- |
| `punch_exact.png` | 100.00% | `setup-gap` | zz_punch_render_test.dart never enters f_cu: master has the full table, render says "Not computed: f_cu is not set". Green only on a leftover project. |
| `punch_grade_360.png` | 100.00% | `setup-gap` | zz_punch_render_test.dart never enters f_cu: master has the full table, render says "Not computed: f_cu is not set". Green only on a leftover project. |
| `punch_no_grade_360.png` | 100.00% | `setup-gap` | zz_punch_render_test.dart never enters f_cu: master has the full table, render says "Not computed: f_cu is not set". Green only on a leftover project. |
| `punch_shear.png` | 100.00% | `setup-gap` | zz_punch_render_test.dart never enters f_cu: master has the full table, render says "Not computed: f_cu is not set". Green only on a leftover project. |
| `column_card.png` | 100.00% | `number-moved` | column_card: demand 1440.1 to 1444.2 kN, bending 0.351 to 0.354, axial 0.567 to 0.568, "Least dimension" to "Maximum length". Belongs to the column chain owner. |
| `column_cycle_card.png` | 100.00% | `number-moved` | column_card: demand 1440.1 to 1444.2 kN, bending 0.351 to 0.354, axial 0.567 to 0.568, "Least dimension" to "Maximum length". Belongs to the column chain owner. |
| `column_tab_detail.png` | 100.00% | `number-moved` | column_card: demand 1440.1 to 1444.2 kN, bending 0.351 to 0.354, axial 0.567 to 0.568, "Least dimension" to "Maximum length". Belongs to the column chain owner. |
| `column_tab_groups.png` | 100.00% | `number-moved` | column_card: demand 1440.1 to 1444.2 kN, bending 0.351 to 0.354, axial 0.567 to 0.568, "Least dimension" to "Maximum length". Belongs to the column chain owner. |
| `column_grade_360.png` | 99.63% | `number-moved` | column_card: demand 1440.1 to 1444.2 kN, bending 0.351 to 0.354, axial 0.567 to 0.568, "Least dimension" to "Maximum length". Belongs to the column chain owner. |
| `column_no_grade_360.png` | 99.63% | `number-moved` | column_card: demand 1440.1 to 1444.2 kN, bending 0.351 to 0.354, axial 0.567 to 0.568, "Least dimension" to "Maximum length". Belongs to the column chain owner. |
| `column_fire_block.png` | 99.56% | `number-moved` | column_card: demand 1440.1 to 1444.2 kN, bending 0.351 to 0.354, axial 0.567 to 0.568, "Least dimension" to "Maximum length". Belongs to the column chain owner. |
| `column_tie_block_en_dark.png` | 18.51% | `number-moved` | column_card: demand 1440.1 to 1444.2 kN, bending 0.351 to 0.354, axial 0.567 to 0.568, "Least dimension" to "Maximum length". Belongs to the column chain owner. |
| `x_footings_refusal.png` | 100.00% | `refusal-master` | the refusal is the screen: same panel in both, chrome added and NOT VERIFIED became a bordered banner. |
| `geotech_empty_2.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_empty_4.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_empty_5.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_empty_6.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_empty_7.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_filled_1.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_filled_2.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_filled_3.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_filled_4.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_filled_7.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_light_1.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_light_2.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_light_3.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_lists_1.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_lists_2.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_lists_3.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_lists_4.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_lists_5.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_sample_360.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_short_1.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_short_2.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_short_3.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_short_4.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_short_5.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_short_7.png` | 100.00% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_empty_1.png` | 99.99% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_short_6.png` | 99.99% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_empty_3.png` | 99.97% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_lists_7.png` | 99.93% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_filled_6.png` | 99.91% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_lists_6.png` | 99.85% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `geotech_filled_5.png` | 99.72% | `master-without-chrome` | master taken from the bare screen; render has the app shell (header icons, bottom bar). Numbers identical in the sample checked. |
| `combined_no_values_360.png` | 100.00% | `stale-master` | the footing diagram, the shared-footing guide and the seismic warning banner, plus the shell: numbers identical in combined_values_360. |
| `combined_values_360.png` | 100.00% | `stale-master` | the footing diagram, the shared-footing guide and the seismic warning banner, plus the shell: numbers identical in combined_values_360. |
| `model_after_transfer.png` | 100.00% | `stale-master` | the plan sheet with DRAW THE PLAN (fb1327b7) and the shell: numbers identical. |
| `model_after_transfer_L_table.png` | 100.00% | `stale-master` | the plan sheet with DRAW THE PLAN (fb1327b7) and the shell: numbers identical. |
| `combined_inputs_360.png` | 99.89% | `stale-master` | the footing diagram, the shared-footing guide and the seismic warning banner, plus the shell: numbers identical in combined_values_360. |
| `model_after_transfer_triangle.png` | 96.32% | `stale-master` | the plan sheet with DRAW THE PLAN (fb1327b7) and the shell: numbers identical. |
| `model_after_transfer_L.png` | 90.45% | `stale-master` | the plan sheet with DRAW THE PLAN (fb1327b7) and the shell: numbers identical. |
| `layout_arabic.png` | 4.05% | `stale-master` | recorded 79974e60: the flag and ? in every sheet (c108d5c8) and the assistant door beside every field (7979b06b). |
| `layout_plan_inputs.png` | 0.91% | `stale-master` | recorded 79974e60: the flag and ? in every sheet (c108d5c8) and the assistant door beside every field (7979b06b). |
| `layout_plot_from_project.png` | 0.91% | `stale-master` | recorded 79974e60: the flag and ? in every sheet (c108d5c8) and the assistant door beside every field (7979b06b). |
| `layout_empty_12x18_slope1.png` | 0.80% | `stale-master` | recorded 79974e60: the flag and ? in every sheet (c108d5c8) and the assistant door beside every field (7979b06b). |
| `layout_empty_12x18_slope3_ll5.png` | 0.80% | `stale-master` | recorded 79974e60: the flag and ? in every sheet (c108d5c8) and the assistant door beside every field (7979b06b). |
| `layout_plan_grid.png` | 0.80% | `stale-master` | recorded 79974e60: the flag and ? in every sheet (c108d5c8) and the assistant door beside every field (7979b06b). |
| `layout_plan_selected.png` | 0.80% | `stale-master` | recorded 79974e60: the flag and ? in every sheet (c108d5c8) and the assistant door beside every field (7979b06b). |
| `layout_plot_from_project_grid.png` | 0.80% | `stale-master` | recorded 79974e60: the flag and ? in every sheet (c108d5c8) and the assistant door beside every field (7979b06b). |
| `layout_plan_L.png` | 0.78% | `stale-master` | recorded 79974e60: the flag and ? in every sheet (c108d5c8) and the assistant door beside every field (7979b06b). |
| `layout_columns.png` | 0.70% | `stale-master` | recorded 79974e60: the flag and ? in every sheet (c108d5c8) and the assistant door beside every field (7979b06b). |
| `layout_empty_12x18_columns.png` | 0.70% | `stale-master` | recorded 79974e60: the flag and ? in every sheet (c108d5c8) and the assistant door beside every field (7979b06b). |
| `layout_why.png` | 0.70% | `stale-master` | recorded 79974e60: the flag and ? in every sheet (c108d5c8) and the assistant door beside every field (7979b06b). |
| `layout_why_fy400.png` | 0.70% | `stale-master` | recorded 79974e60: the flag and ? in every sheet (c108d5c8) and the assistant door beside every field (7979b06b). |
| `layout_why_fy420.png` | 0.70% | `stale-master` | recorded 79974e60: the flag and ? in every sheet (c108d5c8) and the assistant door beside every field (7979b06b). |
| `layout_why_span_limit.png` | 0.70% | `stale-master` | recorded 79974e60: the flag and ? in every sheet (c108d5c8) and the assistant door beside every field (7979b06b). |
| `beam_deflection_full.png` | 100.00% | `unclassified` |  |
| `footings_open.png` | 100.00% | `unclassified` |  |
| `geo_layers_360.png` | 100.00% | `unclassified` |  |
| `geo_no_founding_360.png` | 100.00% | `unclassified` |  |
| `geo_no_founding_field_360.png` | 100.00% | `unclassified` |  |
| `influence_building_frame.png` | 100.00% | `unclassified` |  |
| `influence_building_frame_y.png` | 100.00% | `unclassified` |  |
| `ld_grade_360.png` | 100.00% | `unclassified` |  |
| `ld_no_grade_360.png` | 100.00% | `unclassified` |  |
| `pile_cap_phone.png` | 100.00% | `unclassified` |  |
| `pilecap_grade_360.png` | 100.00% | `unclassified` |  |
| `pilecap_no_grade_360.png` | 100.00% | `unclassified` |  |
| `plan_dark.png` | 100.00% | `stale-master` | the plan sheet with DRAW THE PLAN (fb1327b7) and the shell: numbers identical (5/5/5, 6/6, 15.00x12.00, 12 columns). |
| `plan_light.png` | 100.00% | `stale-master` | as plan_dark: the plan sheet (fb1327b7) and the shell. |
| `portal_no_grade.png` | 100.00% | `unclassified` |  |
| `projects_empty.png` | 100.00% | `unclassified` |  |
| `refusal_footings_360.png` | 100.00% | `unclassified` |  |
| `slab_tab_geometry.png` | 100.00% | `unclassified` |  |
| `v1110-loads.png` | 100.00% | `unclassified` |  |
| `v1110-model.png` | 100.00% | `unclassified` |  |
| `walls_detail.png` | 100.00% | `unclassified` |  |
| `x_combined_design.png` | 100.00% | `setup-gap` | both sides are the refusal 'No combined footing is designed: 3 missing' (bearing pressure, f_cu, f_y): the test is named for a design and has always photographed a refusal. |
| `zz_add_project_reopened.png` | 100.00% | `unclassified` |  |
| `zz_columns_ar_light.png` | 100.00% | `unclassified` |  |
| `zz_columns_en_dark.png` | 100.00% | `unclassified` |  |
| `zz_columns_en_light.png` | 100.00% | `unclassified` |  |
| `home_dark.png` | 99.99% | `unclassified` |  |
| `shot_wall.png` | 99.99% | `unclassified` |  |
| `diag-home-dark.png` | 99.98% | `unclassified` |  |
| `portal_with_grade.png` | 99.96% | `unclassified` |  |
| `footing_sizing_table.png` | 99.95% | `unclassified` |  |
| `x_combined_inputs.png` | 99.90% | `unclassified` |  |
| `zz_walls_walls_ar_light.png` | 99.50% | `unclassified` |  |
| `panel_dark.png` | 95.02% | `unclassified` |  |
| `v1112-reports.png` | 94.28% | `unclassified` |  |
| `zz_add_project_list.png` | 93.71% | `unclassified` |  |
| `zz_analysis.png` | 89.28% | `unclassified` |  |
| `all_dark_usage_guide.png` | 82.68% | `unclassified` |  |
| `all_light_usage_guide.png` | 82.66% | `unclassified` |  |
| `zz_add_project_form.png` | 77.28% | `unclassified` |  |
| `v1110-home.png` | 76.18% | `unclassified` |  |
| `zz_walls_guide-empty_ar_light.png` | 73.60% | `unclassified` |  |
| `zz_walls_guide_ar_light.png` | 72.77% | `unclassified` |  |
| `home_light.png` | 71.54% | `unclassified` |  |
| `guide_loads.png` | 66.87% | `unclassified` |  |
| `panel_light.png` | 49.04% | `unclassified` |  |
| `all_dark_geotech.png` | 48.23% | `unclassified` |  |
| `tools_wind.png` | 47.31% | `unclassified` |  |
| `pv-walls-undesigned.png` | 46.57% | `unclassified` |  |
| `tools_dark.png` | 43.71% | `unclassified` |  |
| `tools_ar.png` | 43.34% | `unclassified` |  |
| `tools_light.png` | 43.16% | `unclassified` |  |
| `modules_light.png` | 42.24% | `unclassified` |  |
| `modules_dark.png` | 42.21% | `unclassified` |  |
| `modules_ar.png` | 42.14% | `unclassified` |  |
| `all_dark_influence.png` | 41.43% | `unclassified` |  |
| `drawerbar_long_dark.png` | 41.43% | `unclassified` |  |
| `all_light_influence.png` | 41.14% | `unclassified` |  |
| `drawerbar_long_light.png` | 41.14% | `unclassified` |  |
| `levels_survey.png` | 38.04% | `unclassified` |  |
| `pv-bar-schedule-refused.png` | 36.82% | `unclassified` |  |
| `pv-bar-schedule-rows.png` | 35.53% | `unclassified` |  |
| `all_light_geotech.png` | 34.05% | `unclassified` |  |
| `footing_screen_phone.png` | 31.01% | `setup-gap` | fresh and red: recorded this morning from a run whose store still held the previous project. |
| `all_dark_settings.png` | 29.53% | `unclassified` |  |
| `all_light_settings.png` | 29.53% | `unclassified` |  |
| `levels_section.png` | 27.85% | `unclassified` |  |
| `tools_punching.png` | 27.77% | `unclassified` |  |
| `building_screen.png` | 26.92% | `setup-gap` | fresh and red. The master draws the footing pads under the columns; the render has none, because the project the test pumps carries no footings. Recorded while a leftover project still had them. |
| `levels_list.png` | 26.38% | `unclassified` |  |
| `all_dark_frame_actions.png` | 24.02% | `unclassified` |  |
| `all_dark_frame_loads.png` | 23.93% | `unclassified` |  |
| `all_light_frame_actions.png` | 23.62% | `unclassified` |  |
| `all_dark_load_chain.png` | 23.60% | `unclassified` |  |
| `all_light_frame_loads.png` | 23.53% | `unclassified` |  |
| `all_dark_aggregate.png` | 23.20% | `unclassified` |  |
| `all_light_load_chain.png` | 23.18% | `unclassified` |  |
| `all_light_aggregate.png` | 22.95% | `unclassified` |  |
| `home_premium.png` | 22.03% | `setup-gap` | fresh and red. The master says 'CURRENT PROJECT design' with Open; the render says 'No project yet', because the test never creates the project it photographs. |
| `all_dark_analysis.png` | 19.33% | `unclassified` |  |
| `agg_empty_top.png` | 18.58% | `unclassified` |  |
| `all_light_analysis.png` | 18.42% | `unclassified` |  |
| `agg_empty_bot.png` | 18.05% | `unclassified` |  |
| `all_dark_ownership.png` | 16.36% | `unclassified` |  |
| `all_light_charts.png` | 16.12% | `unclassified` |  |
| `all_light_panel.png` | 15.65% | `unclassified` |  |
| `tools_analysis.png` | 15.59% | `unclassified` |  |
| `tie_detail_drawing.png` | 15.54% | `unclassified` |  |
| `all_dark_panel.png` | 15.46% | `unclassified` |  |
| `all_light_ownership.png` | 15.38% | `unclassified` |  |
| `agg_empty_mid.png` | 15.29% | `unclassified` |  |
| `all_light_wall_guide.png` | 14.47% | `unclassified` |  |
| `agg_filled_top.png` | 14.35% | `unclassified` |  |
| `agg_light.png` | 14.22% | `unclassified` |  |
| `x_bidi_compare.png` | 13.07% | `unclassified` |  |
| `all_light_inputs.png` | 12.95% | `unclassified` |  |
| `all_dark_inputs.png` | 12.76% | `unclassified` |  |
| `modules_project_ar.png` | 11.94% | `unclassified` |  |
| `modules_project_en.png` | 11.91% | `unclassified` |  |
| `agg_filled_mid.png` | 11.71% | `unclassified` |  |
| `guide_modules.png` | 11.16% | `unclassified` |  |
| `modules_drawer_dark.png` | 11.14% | `unclassified` |  |
| `modules_drawer_light.png` | 11.14% | `unclassified` |  |
| `tie_spacing_drawing.png` | 10.58% | `unclassified` |  |
| `guide_waffle.png` | 10.31% | `unclassified` |  |
| `all_dark_charts.png` | 10.22% | `unclassified` |  |
| `all_dark_wall_guide.png` | 9.01% | `unclassified` |  |
| `bar_light.png` | 8.94% | `unclassified` |  |
| `tools_charts.png` | 8.06% | `unclassified` |  |
| `guide_slabs.png` | 6.09% | `unclassified` |  |
| `drawerbar_fields_dark.png` | 5.21% | `unclassified` |  |
| `drawerbar_fields_light.png` | 5.17% | `unclassified` |  |
| `x_cap_guide_top.png` | 4.16% | `unclassified` |  |
| `guide_panelled_ar.png` | 4.05% | `unclassified` |  |
| `agg_chooser.png` | 3.97% | `unclassified` |  |
| `home_final_light_ar.png` | 3.71% | `unclassified` |  |
| `home_final_dark_ar.png` | 3.69% | `unclassified` |  |
| `drawer_dark.png` | 3.44% | `unclassified` |  |
| `drawer_light.png` | 3.44% | `unclassified` |  |
| `guide_panelled.png` | 3.32% | `unclassified` |  |
| `all_light_building.png` | 3.01% | `unclassified` |  |
| `bar_dark.png` | 2.99% | `unclassified` |  |
| `all_dark_building.png` | 2.81% | `unclassified` |  |
| `all_dark_beam_line.png` | 2.78% | `unclassified` |  |
| `all_light_beam_line.png` | 2.78% | `unclassified` |  |
| `guide_hollow_block.png` | 2.05% | `unclassified` |  |
| `x_footing_guide_top.png` | 1.98% | `unclassified` |  |
| `wind_ar_top.png` | 1.90% | `unclassified` |  |
| `wind_ar_site.png` | 1.66% | `unclassified` |  |
| `agg_filled_bot.png` | 1.62% | `unclassified` |  |
| `agg_column.png` | 1.61% | `unclassified` |  |
| `x_footing_guide_moves.png` | 1.59% | `unclassified` |  |
| `x_footing_guide_gaps.png` | 1.51% | `unclassified` |  |
| `all_dark_bar_schedules.png` | 1.46% | `unclassified` |  |
| `all_light_bar_schedules.png` | 1.46% | `unclassified` |  |
| `guide_walls.png` | 1.25% | `unclassified` |  |
| `all_dark_reports.png` | 1.15% | `unclassified` |  |
| `all_light_reports.png` | 1.15% | `unclassified` |  |
| `influence_truss_free.png` | 0.76% | `unclassified` |  |
| `influence_truss_free_mechanism.png` | 0.72% | `unclassified` |  |
| `site_plan_setback.png` | 0.69% | `unclassified` |  |
| `plan_tab_grid.png` | 0.67% | `unclassified` |  |
| `plan_tab_top.png` | 0.67% | `unclassified` |  |
| `site_grid_on_buildable.png` | 0.62% | `unclassified` |  |
| `x_eq_two_level.png` | 0.35% | `unclassified` |  |
| `x_eq_three_level.png` | 0.30% | `unclassified` |  |
| `home_final_dark_en.png` | 0.23% | `unclassified` |  |
| `home_final_light_en.png` | 0.23% | `unclassified` |  |
| `projects_tab_list.png` | 0.15% | `unclassified` |  |
| `guide_chooser.png` | 0.05% | `unclassified` |  |
