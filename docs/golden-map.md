# The golden map: which test file owns which picture

Read from the runner, not guessed from names. A comparator was wrapped in
`test/flutter_test_config.dart` for the length of one run so every
comparison logged the golden it compared and the line that asked for it,
and all 107 files that mention `matchesGoldenFile` were run on this tree.
The pixel-failure logs of the earlier full run were merged in, so a frame
that fails before its comparison is still attributed.

477 masters. 386 compared and attributed to a file, 91 compared by nobody.

## Compared by nobody

23 of them are named in a Dart file and never reached - a test that is
skipped, or that fails above the comparison:

- `beam_diagrams.png` - named in `lib/beam_line_screen.dart`
- `beam_screen_full.png` - named in `test/goldens_test.dart`
- `column_screen_full.png` - named in `test/goldens_test.dart`
- `column_screen_phone.png` - named in `test/goldens_test.dart`
- `column_tie_block.png` - named in `test/tie_render_test.dart`
- `footing_screen_full.png` - named in `test/goldens_test.dart`
- `footing_screen_phone.png` - named in `test/goldens_test.dart`
- `footings_from_model.png` - named in `test/levels_load_chain_render_test.dart`
- `home_screen_default.png` - named in `test/goldens_test.dart`
- `home_screen_full.png` - named in `test/goldens_test.dart`
- `influence_hall_frame_monolithic.png` - named in `test/hall_frame_golden_test.dart`
- `influence_hall_frame_weak.png` - named in `test/hall_frame_golden_test.dart`
- `load_chain_columns.png` - named in `test/levels_load_chain_render_test.dart`
- `load_chain_panels.png` - named in `test/levels_load_chain_render_test.dart`
- `load_chain_totals.png` - named in `test/levels_load_chain_render_test.dart`
- `panel_table_full.png` - named in `test/goldens_test.dart`
- `pile_cap_full.png` - named in `test/goldens_test.dart`
- `pile_cap_phone.png` - named in `test/goldens_test.dart`
- `slab_screen_full.png` - named in `test/goldens_test.dart`
- `slabs.png` - named in `lib/aggregate_engine.dart`
- `zz_slab_ar.png` - named in `test/zz_slab_render_test.dart`
- `zz_slab_dark.png` - named in `test/zz_slab_render_test.dart`
- `zz_slab_light.png` - named in `test/zz_slab_render_test.dart`

And 68 are named nowhere at all in `lib/` or `test/`. They are pictures of
screens the repository no longer draws:

- `bar_schedule_refused.png`
- `beam_asset_results.png`
- `beam_build357_results.png`
- `beam_file_diagrams.png`
- `beam_file_results.png`
- `beam_tab_design.png`
- `beam_tab_diagrams.png`
- `beam_tab_geometry.png`
- `beam_tab_loads.png`
- `beam_tab_results.png`
- `column_file_detail.png`
- `combined_footing_file.png`
- `footing_banner_1to1.png`
- `footing_file_detail.png`
- `footing_tab_detail.png`
- `footing_tab_footings.png`
- `footing_table_1to1.png`
- `footing_wiring_b498.png`
- `footing_wiring_nofile.png`
- `geo_working_360.png`
- `geotech_override_360.png`
- `geotech_sample_button_360.png`
- `geotech_sample_card_360.png`
- `geotech_sample_cleared_360.png`
- `geotech_xy_gamma_360.png`
- `home_after2_dark_ar.png`
- `home_after2_dark_en.png`
- `home_after2_light_ar.png`
- `home_after2_light_en.png`
- `home_after3_dark_ar.png`
- `home_after3_dark_en.png`
- `home_after3_light_ar.png`
- `home_after3_light_en.png`
- `home_after4_light_ar.png`
- `home_after5_light_ar.png`
- `home_after6_light_en.png`
- `home_after_dark_ar.png`
- `home_after_dark_en.png`
- `home_after_light_ar.png`
- `home_after_light_en.png`
- `home_before_dark_ar.png`
- `home_before_dark_en.png`
- `home_before_light_ar.png`
- `home_before_light_en.png`
- `home_workbook_open.png`
- `loads_edited.png`
- `loads_file.png`
- `pilecap_file_checks.png`
- `pilecap_tab_cap.png`
- `pilecap_tab_checks.png`
- `pilecap_tab_reinforcement.png`
- `plan_3d.png`
- `plan_3d_two_floors.png`
- `plan_3d_under.png`
- `plan_elements.png`
- `plan_model.png`
- `plan_rectangle.png`
- `settings_report_language.png`
- `slab_file_results.png`
- `slab_results_360.png`
- `x_footings_detail.png`
- `x_footings_haunch.png`
- `x_footings_inputs.png`
- `x_footings_list.png`
- `x_pilecap_b498.png`
- `zz_building_dark.png`
- `zz_building_light.png`
- `zz_splash_dark.png`

## The map

### `test/aggregate_shots_test.dart` - 10

`agg_chooser.png`, `agg_column.png`, `agg_empty_bot.png`, `agg_empty_mid.png`, `agg_empty_top.png`, `agg_filled_bot.png`, `agg_filled_mid.png`, `agg_filled_results.png`, `agg_filled_top.png`, `agg_light.png`

### `test/bidi_compare_render_test.dart` - 1

`x_bidi_compare.png`

### `test/building_frame_golden_test.dart` - 2

`influence_building_frame.png`, `influence_building_frame_y.png`

### `test/column_card_render_test.dart` - 1

`column_card.png`

### `test/column_fire_golden_test.dart` - 1

`column_fire_block.png`

### `test/column_grade_render_test.dart` - 2

`column_grade_360.png`, `column_no_grade_360.png`

### `test/combined_footing_wiring_render_test.dart` - 2

`x_combined_design.png`, `x_combined_inputs.png`

### `test/design_system_golden_test.dart` - 2

`system_dark.png`, `system_light.png`

### `test/eq_render_demo_test.dart` - 3

`x_eq_report_page.png`, `x_eq_three_level.png`, `x_eq_two_level.png`

### `test/footing_haunch_render_test.dart` - 1

`x_footings_refusal.png`

### `test/footing_sizing_table_test.dart` - 1

`footing_sizing_table.png`

### `test/footings_family_render_test.dart` - 1

`footings_open.png`

### `test/force_line_screen_test.dart` - 2

`force_line_influence.png`, `force_line_screen.png`

### `test/geotech_sample_render_test.dart` - 1

`geotech_sample_360.png`

### `test/goldens_test.dart` - 13

`building_screen.png`, `column_tab_detail.png`, `column_tab_groups.png`, `home_premium.png`, `projects_empty.png`, `projects_tab_list.png`, `projects_tab_saved.png`, `slab_tab_geometry.png`, `slab_tab_materials.png`, `slab_tab_results.png`, `splash_premium.png`, `splash_vector_photo.png`, `splash_vector_pure.png`

### `test/guide_render_test.dart` - 4

`x_cap_guide_top.png`, `x_footing_guide_gaps.png`, `x_footing_guide_moves.png`, `x_footing_guide_top.png`

### `test/hall_frame_golden_test.dart` - 1

`influence_hall_frame.png`

### `test/inputs_screen_golden_test.dart` - 2

`inputs_covers.png`, `inputs_covers_defaults.png`

### `test/layout_screen_golden_test.dart` - 15

`layout_arabic.png`, `layout_columns.png`, `layout_empty_12x18_columns.png`, `layout_empty_12x18_slope1.png`, `layout_empty_12x18_slope3_ll5.png`, `layout_plan_L.png`, `layout_plan_grid.png`, `layout_plan_inputs.png`, `layout_plan_selected.png`, `layout_plot_from_project.png`, `layout_plot_from_project_grid.png`, `layout_why.png`, `layout_why_fy400.png`, `layout_why_fy420.png`, `layout_why_span_limit.png`

### `test/layout_transfer_test.dart` - 4

`model_after_transfer.png`, `model_after_transfer_L.png`, `model_after_transfer_L_table.png`, `model_after_transfer_triangle.png`

### `test/levels_load_chain_render_test.dart` - 3

`levels_list.png`, `levels_section.png`, `levels_survey.png`

### `test/materials_cards_shot_test.dart` - 1

`materials_cards.png`

### `test/model_3d_camera_test.dart` - 12

`model_3d_default.png`, `model_3d_default_unchanged.png`, `model_3d_footings_section.png`, `model_3d_front.png`, `model_3d_ground_off.png`, `model_3d_screen.png`, `model_3d_top.png`, `model_3d_turned.png`, `model_3d_under.png`, `model_3d_walls_footings.png`, `model_3d_walls_footings_plan.png`, `model_3d_walls_footings_under.png`

### `test/pi_extension_render_test.dart` - 2

`x_pi_after.png`, `x_pi_before.png`

### `test/pile_cap_wiring_render_test.dart` - 3

`x_pilecap_cap.png`, `x_pilecap_checks.png`, `x_pilecap_inputs.png`

### `test/plan_drawn_3d_shot_test.dart` - 1

`plan_drawn_3d.png`

### `test/plan_editor_golden_test.dart` - 5

`plan_editor_drawing.png`, `plan_editor_drawn.png`, `plan_editor_empty.png`, `plan_editor_members.png`, `plan_editor_rtl.png`

### `test/project_data_screen_test.dart` - 2

`project_data_360.png`, `project_data_light_360.png`

### `test/refusal_page_render_test.dart` - 1

`refusal_page.png`

### `test/report_page_test.dart` - 1

`report_slab.png`

### `test/ribbed_screen_test.dart` - 2

`x_ribbed_caveats_open.png`, `x_ribbed_design.png`

### `test/set_button_render_test.dart` - 1

`set_button.png`

### `test/shot_combined_footing_test.dart` - 1

`shot_combined_footing.png`

### `test/shot_drawings_test.dart` - 7

`shot_beam_cage.png`, `shot_beam_page_drawings.png`, `shot_beam_section.png`, `shot_building_3d.png`, `shot_building_wireframe.png`, `shot_column_section.png`, `shot_footing.png`

### `test/shot_painters_test.dart` - 2

`shot_painter_beam_section.png`, `shot_painter_column_section.png`

### `test/shot_pile_cap_section_test.dart` - 1

`shot_pile_cap_section.png`

### `test/shot_pile_cap_test.dart` - 1

`shot_pile_cap.png`

### `test/shot_single_footing_test.dart` - 1

`shot_single_footing.png`

### `test/shot_slab_plan_test.dart` - 1

`shot_slab_plan.png`

### `test/shot_stair_test.dart` - 1

`shot_stair_views.png`

### `test/shot_wall_test.dart` - 1

`shot_wall.png`

### `test/shots_project_values_test.dart` - 3

`pv-bar-schedule-refused.png`, `pv-bar-schedule-rows.png`, `pv-walls-undesigned.png`

### `test/site_grid_on_buildable_test.dart` - 1

`site_grid_on_buildable.png`

### `test/site_plan_setback_test.dart` - 1

`site_plan_setback.png`

### `test/site_plan_shot_test.dart` - 1

`site_6_vertices.png`

### `test/stairs_screen_render_test.dart` - 2

`stairs_dark.png`, `stairs_light.png`

### `test/start_screen_render_test.dart` - 2

`start_screen.png`, `start_screen_ar.png`

### `test/tie_render_test.dart` - 4

`column_tie_block_ar_light.png`, `column_tie_block_en_dark.png`, `tie_detail_drawing.png`, `tie_spacing_drawing.png`

### `test/tools_shots_test.dart` - 8

`tools_analysis.png`, `tools_ar.png`, `tools_charts.png`, `tools_dark.png`, `tools_influence.png`, `tools_light.png`, `tools_punching.png`, `tools_wind.png`

### `test/truss_free_golden_test.dart` - 2

`influence_truss_free.png`, `influence_truss_free_mechanism.png`

### `test/walls_detail_render_test.dart` - 1

`walls_detail.png`

### `test/wind_ar_shots_test.dart` - 2

`wind_ar_site.png`, `wind_ar_top.png`

### `test/zz_add_project_render_test.dart` - 3

`zz_add_project_form.png`, `zz_add_project_list.png`, `zz_add_project_reopened.png`

### `test/zz_all_screens_shot_test.dart` - 38

`all_dark_aggregate.png`, `all_dark_analysis.png`, `all_dark_bar_schedules.png`, `all_dark_beam_line.png`, `all_dark_building.png`, `all_dark_charts.png`, `all_dark_frame_actions.png`, `all_dark_frame_loads.png`, `all_dark_geotech.png`, `all_dark_influence.png`, `all_dark_inputs.png`, `all_dark_load_chain.png`, `all_dark_new_project.png`, `all_dark_ownership.png`, `all_dark_panel.png`, `all_dark_reports.png`, `all_dark_settings.png`, `all_dark_usage_guide.png`, `all_dark_wall_guide.png`, `all_light_aggregate.png`, `all_light_analysis.png`, `all_light_bar_schedules.png`, `all_light_beam_line.png`, `all_light_building.png`, `all_light_charts.png`, `all_light_frame_actions.png`, `all_light_frame_loads.png`, `all_light_geotech.png`, `all_light_influence.png`, `all_light_inputs.png`, `all_light_load_chain.png`, `all_light_new_project.png`, `all_light_ownership.png`, `all_light_panel.png`, `all_light_reports.png`, `all_light_settings.png`, `all_light_usage_guide.png`, `all_light_wall_guide.png`

### `test/zz_analysis_render_test.dart` - 1

`zz_analysis.png`

### `test/zz_bar_schedule_render_test.dart` - 9

`zz_beam_schedule.png`, `zz_column_schedule.png`, `zz_combined_footing_schedule.png`, `zz_footings_section.png`, `zz_pilecap_schedule.png`, `zz_schedules_page_ar.png`, `zz_schedules_page_bottom.png`, `zz_schedules_page_top.png`, `zz_stair_row.png`

### `test/zz_beam_ductility_shots_test.dart` - 2

`beam_ductility_adequate_360.png`, `beam_ductility_limited_360.png`

### `test/zz_beam_grade_shot_test.dart` - 3

`beam_grade_360.png`, `beam_no_grade_360.png`, `beams_no_grade_360.png`

### `test/zz_beam_themes_test.dart` - 2

`beam_dark.png`, `beam_light.png`

### `test/zz_c4_shot_test.dart` - 2

`c4_after.png`, `c4_before.png`

### `test/zz_card_themes_test.dart` - 2

`card_dark.png`, `card_light.png`

### `test/zz_clear_spacing_visual_test.dart` - 2

`zz_clear_spacing_slab_fail.png`, `zz_clear_spacing_slab_pass.png`

### `test/zz_columns_ar_test.dart` - 3

`zz_columns_ar_light.png`, `zz_columns_en_dark.png`, `zz_columns_en_light.png`

### `test/zz_combined_values_shots_test.dart` - 3

`combined_inputs_360.png`, `combined_no_values_360.png`, `combined_values_360.png`

### `test/zz_cycle_render_test.dart` - 1

`column_cycle_card.png`

### `test/zz_deflection_render_test.dart` - 1

`beam_deflection_full.png`

### `test/zz_diag_home_test.dart` - 1

`diag-home-dark.png`

### `test/zz_drawer_everywhere_test.dart` - 4

`drawerbar_fields_dark.png`, `drawerbar_fields_light.png`, `drawerbar_long_dark.png`, `drawerbar_long_light.png`

### `test/zz_drawer_shot_test.dart` - 2

`drawer_dark.png`, `drawer_light.png`

### `test/zz_geo_fix_shot_test.dart` - 1

`geo_layers_360.png`

### `test/zz_geo_founding_shot_test.dart` - 2

`geo_no_founding_360.png`, `geo_no_founding_field_360.png`

### `test/zz_geotech_render_test.dart` - 31

`geotech_empty_1.png`, `geotech_empty_2.png`, `geotech_empty_3.png`, `geotech_empty_4.png`, `geotech_empty_5.png`, `geotech_empty_6.png`, `geotech_empty_7.png`, `geotech_filled_1.png`, `geotech_filled_2.png`, `geotech_filled_3.png`, `geotech_filled_4.png`, `geotech_filled_5.png`, `geotech_filled_6.png`, `geotech_filled_7.png`, `geotech_light_1.png`, `geotech_light_2.png`, `geotech_light_3.png`, `geotech_lists_1.png`, `geotech_lists_2.png`, `geotech_lists_3.png`, `geotech_lists_4.png`, `geotech_lists_5.png`, `geotech_lists_6.png`, `geotech_lists_7.png`, `geotech_short_1.png`, `geotech_short_2.png`, `geotech_short_3.png`, `geotech_short_4.png`, `geotech_short_5.png`, `geotech_short_6.png`, `geotech_short_7.png`

### `test/zz_guide_shot_test.dart` - 9

`guide_chooser.png`, `guide_hollow_block.png`, `guide_loads.png`, `guide_modules.png`, `guide_panelled.png`, `guide_panelled_ar.png`, `guide_slabs.png`, `guide_waffle.png`, `guide_walls.png`

### `test/zz_home_shot_test.dart` - 4

`home_final_dark_ar.png`, `home_final_dark_en.png`, `home_final_light_ar.png`, `home_final_light_en.png`

### `test/zz_home_themes_test.dart` - 2

`home_dark.png`, `home_light.png`

### `test/zz_ld_grade_shot_test.dart` - 2

`ld_grade_360.png`, `ld_no_grade_360.png`

### `test/zz_modules_ar_test.dart` - 2

`drawer_ar.png`, `modules_ar.png`

### `test/zz_modules_header_shot_test.dart` - 2

`modules_project_ar.png`, `modules_project_en.png`

### `test/zz_modules_shot_test.dart` - 6

`bar_dark.png`, `bar_light.png`, `modules_dark.png`, `modules_drawer_dark.png`, `modules_drawer_light.png`, `modules_light.png`

### `test/zz_panel_themes_test.dart` - 2

`panel_dark.png`, `panel_light.png`

### `test/zz_pick_row_shot_test.dart` - 2

`pick_row_dark.png`, `pick_row_light.png`

### `test/zz_pilecap_grade_shots_test.dart` - 2

`pilecap_grade_360.png`, `pilecap_no_grade_360.png`

### `test/zz_plan_shot_test.dart` - 2

`plan_tab_grid.png`, `plan_tab_top.png`

### `test/zz_plan_themes_test.dart` - 2

`plan_dark.png`, `plan_light.png`

### `test/zz_portal_grade_shot_test.dart` - 2

`portal_no_grade.png`, `portal_with_grade.png`

### `test/zz_punch_grade_shots_test.dart` - 2

`punch_grade_360.png`, `punch_no_grade_360.png`

### `test/zz_punch_render_test.dart` - 2

`punch_exact.png`, `punch_shear.png`

### `test/zz_refusal_shots_test.dart` - 2

`refusal_footings_360.png`, `refusal_stairs_360.png`

### `test/zz_release_render_test.dart` - 3

`v1110-home.png`, `v1110-loads.png`, `v1110-model.png`

### `test/zz_render_walls_guide_test.dart` - 3

`zz_walls_guide-empty_ar_light.png`, `zz_walls_guide_ar_light.png`, `zz_walls_walls_ar_light.png`

### `test/zz_reports_render_test.dart` - 1

`v1112-reports.png`

### `test/zz_saw_tooth_shot_test.dart` - 1

`zz_saw_tooth_side.png`

### `test/zz_schedule_ld_render_test.dart` - 1

`schedule_ld.png`

### `test/zz_sheet_header_shot_test.dart` - 19

`sheet_about_360.png`, `sheet_aggregate_360.png`, `sheet_analysis_360.png`, `sheet_bar_schedules_360.png`, `sheet_building_360.png`, `sheet_charts_360.png`, `sheet_geotech_360.png`, `sheet_influence_360.png`, `sheet_influence_frame_360.png`, `sheet_inputs_360.png`, `sheet_light_analysis_360.png`, `sheet_light_bar_schedules_360.png`, `sheet_light_geotech_360.png`, `sheet_light_inputs_360.png`, `sheet_light_reports_360.png`, `sheet_light_settings_360.png`, `sheet_new_project_360.png`, `sheet_reports_360.png`, `sheet_settings_360.png`

### `test/zz_shots_test.dart` - 8

`zz_beam_ar.png`, `zz_beam_dark.png`, `zz_beam_light.png`, `zz_force_header.png`, `zz_frame_ar.png`, `zz_frame_en.png`, `zz_tools_frame_door.png`, `zz_trolley.png`

### `test/zz_steel_golden_test.dart` - 2

`zz_stairs_guide.png`, `zz_stairs_steel_250.png`

### `test/zz_theme_pairs_test.dart` - 12

`theme-analysis-dark.png`, `theme-analysis-light.png`, `theme-home-dark.png`, `theme-home-light.png`, `theme-loads-dark.png`, `theme-loads-light.png`, `theme-model-dark.png`, `theme-model-light.png`, `theme-projects-dark.png`, `theme-projects-light.png`, `theme-reports-dark.png`, `theme-reports-light.png`

### `test/zz_tools_shot_test.dart` - 3

`tools_dark_en.png`, `tools_light_ar.png`, `tools_shelf_360.png`

### `test/zz_usage_guide_shot_test.dart` - 1

`guide_usage_combined.png`

### `test/zz_wall_editor_render_test.dart` - 2

`wall_editor.png`, `walls_add_button.png`

### `test/zz_wall_guide_shot_test.dart` - 2

`wall_guide_dark.png`, `wall_guide_light.png`

### `test/zzz_model3d_theme_test.dart` - 2

`sweep_model3d_dark.png`, `sweep_model3d_light.png`

### `test/zzz_theme_sweep_test.dart` - 22

`sweep_beams_dark.png`, `sweep_beams_light.png`, `sweep_building_dark.png`, `sweep_building_light.png`, `sweep_cap_dark.png`, `sweep_cap_light.png`, `sweep_columns_dark.png`, `sweep_columns_light.png`, `sweep_combined_dark.png`, `sweep_combined_light.png`, `sweep_footings_dark.png`, `sweep_footings_light.png`, `sweep_home_dark.png`, `sweep_home_light.png`, `sweep_plan_dark.png`, `sweep_plan_light.png`, `sweep_projects_dark.png`, `sweep_projects_light.png`, `sweep_slabs_dark.png`, `sweep_slabs_light.png`, `sweep_walls_dark.png`, `sweep_walls_light.png`

## Deleted - no code draws these

Removed in `a4921ac1`. Not compared by any test, and named nowhere in `lib/`
or `test/`. They come back with `git show a4921ac1^:apps/mobile_app/test/goldens/<name>`.

- `bar_schedule_refused.png`
- `beam_asset_results.png`
- `beam_build357_results.png`
- `beam_file_diagrams.png`
- `beam_file_results.png`
- `beam_tab_design.png`
- `beam_tab_diagrams.png`
- `beam_tab_geometry.png`
- `beam_tab_loads.png`
- `beam_tab_results.png`
- `column_file_detail.png`
- `combined_footing_file.png`
- `footing_banner_1to1.png`
- `footing_file_detail.png`
- `footing_tab_detail.png`
- `footing_tab_footings.png`
- `footing_table_1to1.png`
- `footing_wiring_b498.png`
- `footing_wiring_nofile.png`
- `geo_working_360.png`
- `geotech_override_360.png`
- `geotech_sample_button_360.png`
- `geotech_sample_card_360.png`
- `geotech_sample_cleared_360.png`
- `geotech_xy_gamma_360.png`
- `home_after2_dark_ar.png`
- `home_after2_dark_en.png`
- `home_after2_light_ar.png`
- `home_after2_light_en.png`
- `home_after3_dark_ar.png`
- `home_after3_dark_en.png`
- `home_after3_light_ar.png`
- `home_after3_light_en.png`
- `home_after4_light_ar.png`
- `home_after5_light_ar.png`
- `home_after6_light_en.png`
- `home_after_dark_ar.png`
- `home_after_dark_en.png`
- `home_after_light_ar.png`
- `home_after_light_en.png`
- `home_before_dark_ar.png`
- `home_before_dark_en.png`
- `home_before_light_ar.png`
- `home_before_light_en.png`
- `home_workbook_open.png`
- `loads_edited.png`
- `loads_file.png`
- `pilecap_file_checks.png`
- `pilecap_tab_cap.png`
- `pilecap_tab_checks.png`
- `pilecap_tab_reinforcement.png`
- `plan_3d.png`
- `plan_3d_two_floors.png`
- `plan_3d_under.png`
- `plan_elements.png`
- `plan_model.png`
- `plan_rectangle.png`
- `settings_report_language.png`
- `slab_file_results.png`
- `slab_results_360.png`
- `x_footings_detail.png`
- `x_footings_haunch.png`
- `x_footings_inputs.png`
- `x_footings_list.png`
- `x_pilecap_b498.png`
- `zz_building_dark.png`
- `zz_building_light.png`
- `zz_splash_dark.png`

## The 23 named but never reached, and why

Run one by one on this tree, the reason each never reaches its comparison:

- **`test/goldens_test.dart` - 12 masters** (`home_screen_default`,
  `home_screen_full`, `column_screen_full`, `column_screen_phone`,
  `footing_screen_full`, `footing_screen_phone`, `slab_screen_full`,
  `panel_table_full`, `pile_cap_full`, `pile_cap_phone`, `beam_screen_full`,
  `column_tie_block`). Every test in the file opens with
  `tap(find.textContaining('Get started'))` and the home screen no longer has
  that text, so the tap throws before anything is drawn: *Found 0 widgets with
  text containing Get started*. The home opens on the project now
  (`81dba082`), so the button the tests reach for is gone.
- **`test/zz_slab_render_test.dart` - 3** (`zz_slab_light`, `zz_slab_dark`,
  `zz_slab_ar`). The same tap, the same message.
- **`test/hall_frame_golden_test.dart` - 2** (`influence_hall_frame_weak`,
  `influence_hall_frame_monolithic`). The first test fails on the pixel
  comparison of `influence_hall_frame.png` (29.12%), and the two that follow
  throw `Bad state: No element` - a finder that no longer matches - so the
  weak and monolithic frames are never drawn.
- **`test/levels_load_chain_render_test.dart` - 4** (`load_chain_columns`,
  `load_chain_panels`, `load_chain_totals`, `footings_from_model`). **First
  written down here as a path bug. That was wrong.** `_shots()` resolves to
  `test/goldens` whenever that folder exists and only falls back to a temp
  directory when it does not, so the comparisons do reach the masters. The
  tests stop earlier, on the screen's state: *Found 0 widgets with text
  "0.000"* and *Found 0 widgets with text "C1"*, both read off the engine and
  looked for on the screen. That is either a screen that stopped printing the
  chain or an engine that returned nothing - the next thing to look at, and
  not a golden question.
- **`beam_diagrams.png` and `slabs.png`** are named in `lib/`, not in a golden
  expectation - a coincidence of string, not coverage.
