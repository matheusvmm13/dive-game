# Specification: traceable requirements

This file turns each rule of [GDD.md](GDD.md) into one traceable row. Each row has the rule, its test or evidence, a status and a milestone.
Authority: locked rules, then docs/DECISIONS, then GDD, then SPEC, then ROADMAP. When two files disagree, the file higher in this list wins.
Testing policy: [decision 0009](DECISIONS/0009-testing-policy.md). Tests are welcome for core logic. There is no TDD requirement.
Traceability rule: the REQ IDs in the table and the REQ IDs in GDD.md must be the same set. `scripts/check_docs.sh` checks this. It also checks that every `exists` or `change` row names a test file that is on disk.
Status `exists`: an existing test proves the rule. The test may use old names (ADR 0006) until M1 renames them.
Status `change`: an existing test asserts the old rule. Update or replace that test, or delete it with the UI it tests.
Status `new`: no existing test proves the rule. The code may or may not exist.
Status `manual`: only a human can check the rule. The proof is an evidence file under docs/evidence/.
Milestone: when the row must be met. An `exists` row is M0: its test must stay green.

## Requirements

Milestones: M0 tooling and a green suite. M1 rule amendments in src/core. M2 run structure (strata, Archive Picks, Codex, saves). M3 data layer and the 1280x720 shell with 8 screens. M4 art foundation. M5 UI migration. M6 balance and content. M7 polish.

| ID | Rule | Test or evidence | Status | Milestone |
| :--- | :--- | :--- | :--- | :-: |
| REQ-LOOP-001 | A turn has five steps in order: drain, boost or tool, action or flush, belt shift, tile trigger. Drain runs every turn, even when the play does not move the diver. | NEW: tests/unit/core/test_turn_machine.gd::test_req_loop_001_turn_runs_five_steps_in_order | new | M1 |
| REQ-LOOP-002 | Step 1 drains 1 O2 plus 1 per carried relic. A relic made drain-free by Ballast Balloon counts 0. | `tests/unit/core/test_dive_turns.gd::test_each_turn_costs_one_oxygen_plus_one_per_treasure_carried` (partial); NEW: tests/unit/core/test_dive_turns.gd::test_req_loop_002_lost_loot_relics_count_for_drain | exists | M0 |
| REQ-LOOP-003 | When O2 reaches 0 at any step, the dive ends at once as a blackout. O2 never goes below 0. | `tests/unit/core/test_dive_turns.gd::test_reaching_zero_oxygen_is_an_immediate_blackout` | exists | M0 |
| REQ-LOOP-004 | A move to Depth 0 with O2 above 0 is a safe surface. The dive ends at once. Steps 4 and 5 do not run. | `tests/unit/core/test_turn_machine.gd::test_surfacing_with_oxygen_ends_the_dive_without_another_drain` | exists | M0 |
| REQ-LOOP-005 | Each dive starts at Depth 0 with full Max O2 (25 plus upgrades), an empty 3-slot backpack and the default belt. | `tests/unit/core/test_dive_turns.gd::test_a_dive_starts_at_the_submarine_with_full_oxygen` (partial); NEW: tests/unit/core/test_dive_turns.gd::test_req_loop_005_dive_two_starts_with_defaults | exists | M0 |
| REQ-LOOP-006 | Any legal play is allowed at Depth 0. There is no submarine lock. | NEW: tests/unit/core/test_turn_machine.gd::test_req_loop_006_any_legal_play_at_depth_zero | new | M1 |
| REQ-LOOP-007 | A refused action or tool changes no state. | `tests/unit/ui/test_game_session.gd::test_a_refused_play_announces_a_denied_cue_and_changes_nothing` | exists | M0 |
| REQ-LOOP-008 | On a blackout every carried relic drops into Lost Loot. The Sorting Bench does not open. | `tests/unit/core/test_run_loop.gd::test_a_blackout_banks_nothing_and_skips_the_workbench` | exists | M0 |
| REQ-LOOP-009 | A trench has at most one Lost Loot, on the bottom tile (below a hazard or a fork). New blackout drops join it. | `tests/unit/core/test_trench_graph.gd::test_a_second_blackout_joins_the_same_stack_and_a_mystery_on_the_bottom_tile_is_absorbed` (partial); NEW: tests/unit/core/test_trench_graph.gd::test_req_loop_009_lost_loot_four_placement_cases | exists | M0 |
| REQ-LOOP-010 | A safe surface with an empty backpack skips the Sorting Bench. | `tests/unit/core/test_run_loop.gd::test_surfacing_empty_handed_skips_the_workbench` | exists | M0 |
| REQ-LOOP-011 | Between dives every Empty Sand tile vanishes and deeper tiles slide up. Other tiles stay. | `tests/unit/core/test_trench_graph.gd::test_collapse_removes_empty_sand_and_pulls_deeper_tiles_up` | exists | M0 |
| REQ-LOOP-012 | The trench persists between the dives of one stratum. A new stratum builds a new trench. Lost Loot does not carry over. | NEW: tests/unit/core/test_run_loop.gd::test_req_loop_012_new_stratum_has_no_lost_loot | new | M2 |
| REQ-LOOP-013 | After a dive ends, the next dive starts when the stratum has dives left and the quota is not met. | `tests/unit/core/test_run_loop.gd::test_points_accumulate_across_dives_toward_the_quota` (partial); NEW: tests/unit/core/test_run_loop.gd::test_req_loop_013_three_dive_stratum_runs_in_order | exists | M0 |
| REQ-LOOP-014 | Early win: a Bench Confirm that takes stratum AP to the quota or above wins the stratum at once. | `tests/unit/core/test_run_loop.gd::test_reaching_the_quota_wins_the_level_even_with_dives_to_spare` | exists | M0 |
| REQ-LOOP-015 | When the last dive ends below quota (blackout or low Confirm), the stratum is lost and the run ends. | `tests/unit/core/test_run_loop.gd::test_running_out_of_dives_below_the_quota_loses_the_level`; NEW: tests/unit/core/test_run_loop.gd::test_req_loop_015_lost_last_dive_ends_the_run | change | M2 |
| REQ-BELT-001 | The belt size is the constant BELT_SIZE, value 5. No code uses a literal 5 for the belt. | NEW: tests/unit/core/test_conveyor_state.gd::test_req_belt_001_belt_size_constant_is_five | new | M1 |
| REQ-BELT-002 | A card's strength X is its slot number plus the Power Cells spent on it this turn. | `tests/unit/core/test_conveyor_state.gd::test_strength_is_the_slot_number_plus_batteries_spent` | exists | M0 |
| REQ-BELT-003 | Each dive starts with this belt order: Tow Cable, Rebreather, Salvage, Sonar, Propellers. | `tests/unit/core/test_conveyor_state.gd::test_default_belt_order` | exists | M0 |
| REQ-BELT-004 | Belt shift: the played or flushed card goes to Slot 1. Cards to its left move one slot right. Others stay. | `tests/unit/core/test_conveyor_state.gd::test_playing_a_card_slides_it_to_slot_one_and_shifts_the_cards_to_its_left_right` | exists | M0 |
| REQ-BELT-005 | Flush: Slot 3, 4 or 5 goes to Slot 1 without its effect. Slots 1 and 2 cannot flush. A flush spends no Power Cell. | `tests/unit/core/test_conveyor_state.gd::test_only_slots_three_to_five_can_flush` | exists | M0 |
| REQ-BELT-006 | Only a Slot 5 flush earns +1 Power Cell. At the cap the belt still shifts and the Power Cell is lost. | `tests/unit/core/test_conveyor_state.gd::test_flushing_slot_five_gains_a_battery_and_a_cycle_does_not_even_at_the_cap` | exists | M0 |
| REQ-BELT-007 | The Power Cell cap is 3. Each +1 Power Cell Slot upgrade raises it by 1. | `tests/unit/core/test_conveyor_state.gd::test_extra_battery_slots_raise_the_cap` | exists | M0 |
| REQ-BELT-008 | Power Cells are spent only in step 2. Each gives +1 strength to the card played in step 3. | `tests/unit/core/test_turn_machine.gd::test_batteries_add_strength_and_are_spent` | exists | M0 |
| REQ-BELT-009 | Power Cells carry between dives of one stratum. A new stratum and a new run start with 0. | NEW: tests/unit/core/test_run_loop.gd::test_req_belt_009_power_cells_reset_at_new_stratum (test_run_loop.gd already proves Power Cells carry between dives; the new test adds the stratum reset) | new | M2 |
| REQ-BELT-010 | At the balance milestone the sweep also runs with BELT_SIZE 4 and reports a table for 5 slots and one for 4. | NEW: tests/unit/core/test_balance_sweep.gd::test_req_belt_010_sweep_reports_both_belt_sizes | new | M6 |
| REQ-BELT-011 | A shorter belt (lessons) flushes only the slots it has. A 3-card or 4-card belt earns no Power Cell. | `tests/unit/core/test_conveyor_state.gd::test_a_shorter_belt_only_flushes_the_slots_it_has` | exists | M0 |
| REQ-CARD-001 | Propellers I: move up to X minus weight tiles (minimum 1 when X is above 0). Weight is relics plus vent penalty. | `tests/unit/core/test_cards_move.gd::test_level_one_propellers_move_strength_minus_treasures_carried` | exists | M0 |
| REQ-CARD-002 | Propellers II: ignore weight. Move up to X tiles up or down. | `tests/unit/core/test_cards_move.gd::test_level_two_propellers_ignore_weight_entirely` | exists | M0 |
| REQ-CARD-003 | Salvage I pick-up: take the relic on this tile when its dots are X or less and a Backpack Slot is free. | `tests/unit/core/test_cards_salvage_sonar.gd::test_salvage_picks_up_treasure_up_to_the_strength_in_dots`; NEW: tests/unit/core/test_cards_salvage_sonar.gd::test_req_card_003_salvage_takes_relic_within_strength | change | M1 |
| REQ-CARD-004 | Salvage on a hidden relic with X below its dots reveals the tier, keeps the tile and spends the turn. | NEW: tests/unit/core/test_cards_salvage_sonar.gd::test_req_card_004_failed_salvage_reveals_tier_spends_turn | new | M1 |
| REQ-CARD-005 | Salvage is refused with a message and no turn when a revealed relic is too heavy or the backpack is full. | `tests/unit/core/test_cards_salvage_sonar.gd::test_salvage_picks_up_treasure_up_to_the_strength_in_dots`; NEW: tests/unit/core/test_cards_salvage_sonar.gd::test_req_card_005_salvage_refusal_cases_spend_no_turn | change | M1 |
| REQ-CARD-006 | Salvage I drop: put 1 carried relic on Empty Sand for +X O2 (up to Max O2). The tile shows the relic tier. | `tests/unit/core/test_cards_salvage_sonar.gd::test_dropping_a_treasure_on_empty_sand_restores_strength_oxygen` | exists | M0 |
| REQ-CARD-007 | Salvage II: pick up at dots X+2 or less. A pick-up of 4 or 5 dots draws 1 tool. A drop gives X+2 O2. | `tests/unit/core/test_cards_salvage_sonar.gd::test_a_level_two_pickup_of_a_four_or_five_dot_treasure_draws_a_gadget` | exists | M0 |
| REQ-CARD-008 | Rebreather I: +X O2, up to Max O2. | `tests/unit/core/test_cards_move.gd::test_rebreather_restores_strength_oxygen_up_to_the_maximum` | exists | M0 |
| REQ-CARD-009 | Rebreather II: +X O2, and next turn ignores the relic part of the drain. Base drain 1 stays. | `tests/unit/core/test_cards_move.gd::test_level_two_rebreather_also_waives_treasure_drain_for_the_next_turn` | exists | M0 |
| REQ-CARD-010 | Sonar I: reveal tier, identity and exact points of the X nearest hidden relic tiles ahead. | NEW: tests/unit/core/test_cards_salvage_sonar.gd::test_req_card_010_sonar_reveals_tier_identity_and_points | new | M1 |
| REQ-CARD-011 | Sonar II: reveal X+2 tiles. Revealing a 4-dot or 5-dot tile gives +1 Power Cell. | `tests/unit/core/test_cards_salvage_sonar.gd::test_level_two_sonar_awards_a_battery_for_a_four_or_five_dot_reveal` | exists | M0 |
| REQ-CARD-012 | Tow Cable I: pull up to X tiles up, ignoring weight, for 1 O2 per tile moved. A coral smash costs no O2. | `tests/unit/core/test_cards_move.gd::test_tow_pays_the_extra_pull_to_smash_coral_but_oxygen_per_tile_moved` | exists | M0 |
| REQ-CARD-013 | Tow Cable II: pull up to X+2 tiles up for 1 O2 per 2 tiles moved, rounded up. | `tests/unit/core/test_cards_move.gd::test_level_two_tow_pulls_two_extra_tiles_for_one_oxygen_per_two_tiles` | exists | M0 |
| REQ-CARD-014 | A Tow Cable pull may never take the last O2. A pull that costs the current O2 or more is refused. | `tests/unit/core/test_cards_move.gd::test_tow_may_not_spend_the_last_oxygen` | exists | M0 |
| REQ-CARD-015 | Level II is the only card upgrade, one step, no branches. A Level II card shows ' II' and its Level II text. | `tests/unit/core/test_melt_tray.gd::test_level_two_flips_are_only_offered_for_cards_still_at_one` (partial); NEW: tests/unit/ui/test_display_names.gd::test_req_card_015_level_two_name_has_suffix | exists | M0 |
| REQ-TILE-001 | All unopened relic tiles look the same: one badge, no dots. | `tests/unit/ui/test_trench_layout.gd::test_a_face_down_mystery_shows_only_its_dots`; NEW: tests/unit/ui/test_trench_layout.gd::test_req_tile_001_hidden_relics_share_one_badge | change | M1 |
| REQ-TILE-002 | The generator rolls each relic tile's tier from the zone odds table with the trench seed. Same seed, same tiers. | NEW: tests/unit/core/test_chunk_assembler.gd::test_req_tile_002_tier_rolls_follow_zone_odds | new | M1 |
| REQ-TILE-003 | Empty Sand costs 1 movement to cross. It vanishes between dives. | `tests/unit/core/test_movement.gd::test_every_tile_costs_one_movement_and_the_walk_stops_at_the_bottom` | exists | M0 |
| REQ-TILE-004 | Ocean Current: a turn that ends on it pushes the diver exactly 1 tile. The push stops at blockers and never chains. | `tests/unit/core/test_movement.gd::test_a_strength_two_current_pushes_two_tiles`; NEW: tests/unit/core/test_movement.gd::test_req_tile_004_current_pushes_exactly_one_tile | change | M1 |
| REQ-TILE-005 | Brittle Coral blocks movement. 1 extra movement point smashes it into Empty Sand. A push does not smash it. | `tests/unit/core/test_movement.gd::test_brittle_coral_costs_one_extra_movement_and_becomes_empty_sand` | exists | M0 |
| REQ-TILE-006 | Thermal Vent: entering it gives +2 O2 (up to Max O2) and +1 weight next turn. Standing still does not retrigger it. | `tests/unit/core/test_movement.gd::test_a_vent_restores_two_oxygen_when_crossed_or_stopped_on` | exists | M0 |
| REQ-TILE-007 | Lost Loot takes 1 Backpack Slot. Pick-up needs strength of its top dots. It counts every relic for drain and weight. | `tests/unit/core/test_cards_salvage_sonar.gd::test_a_ruin_stack_needs_strength_for_its_highest_dot` | exists | M0 |
| REQ-TILE-008 | Sealed Case: Salvage with X of 2 or more opens it for +1 Power Cell, then it is Empty Sand. No slot, no drain. | NEW: tests/unit/core/test_trench_tile.gd::test_req_tile_008_sealed_case_opens_at_strength_two | new | M1 |
| REQ-TILE-009 | Silt Cloud (Streets): Sonar cannot read a relic tile inside it. That tile counts toward X but stays hidden. | NEW: tests/unit/core/test_trench_tile.gd::test_req_tile_009_silt_cloud_blocks_sonar_reading | new | M1 |
| REQ-TILE-010 | Cable Snag (Tunnels): entering costs 1 extra movement every time. Only Charge Pick removes it. | NEW: tests/unit/core/test_movement.gd::test_req_tile_010_cable_snag_costs_extra_movement | new | M1 |
| REQ-TILE-011 | Toxic Pocket (Foundations): entering it costs 2 O2, once per entry. The loss can cause a blackout. | NEW: tests/unit/core/test_movement.gd::test_req_tile_011_toxic_pocket_costs_two_oxygen | new | M1 |
| REQ-TILE-012 | A fork is two parallel lanes for a few rows. The diver walks one route. Depth counts along the route. | `tests/unit/core/test_trench_fork.gd::test_sonar_and_walking_only_see_the_route` | exists | M0 |
| REQ-TILE-013 | The player picks a lane by moving into it from above. The lane is locked inside the fork. An empty lane cannot be picked. | `tests/unit/core/test_dive_forks.gd::test_a_lane_can_be_chosen_until_the_diver_is_inside_the_fork` | exists | M0 |
| REQ-TILE-014 | Between dives each lane's Empty Sand vanishes on its own. A fork with one empty lane unwraps. Two empty lanes vanish. | `tests/unit/core/test_trench_fork.gd::test_a_fork_whose_lane_empties_unwraps_into_the_other_lane` | exists | M0 |
| REQ-TILE-015 | The generator stitches hand-authored chunks of 2 to 4 tiles by seed. The same seed gives the same trench. | `tests/unit/core/test_chunk_assembler.gd::test_the_same_seed_builds_the_identical_trench_loot_included` | exists | M0 |
| REQ-TILE-016 | Every generated trench has exactly one fork, in Zone B (depth 5 to 10), with two lanes of equal length. | `tests/unit/core/test_chunk_assembler.gd::test_a_fork_appears_in_the_mid_trench_with_equal_lanes_that_merge_back` | exists | M0 |
| REQ-TILE-017 | Trench depth is 10, 14 or 18 tiles. For one seed the first 10 tiles are the same at every depth. | `tests/unit/core/test_depth_ramp.gd::test_the_same_seed_keeps_its_top_of_the_trench_whatever_the_depth` | exists | M0 |
| REQ-TILE-018 | Each signature hazard appears in its own stratum and in the Vault only, at set counts per trench. | NEW: tests/unit/core/test_chunk_assembler.gd::test_req_tile_018_signature_hazard_counts_per_stratum | new | M2 |
| REQ-RELIC-001 | The game has 15 relics, 3 per tier. Each is data: name, tier, flavor line, sprite, tool affinity. | NEW: tests/unit/core/test_relic_data.gd::test_req_relic_001_fifteen_relics_three_per_tier | new | M3 |
| REQ-RELIC-002 | Points per tier: 1-dot 2-3, 2-dot 4-6, 3-dot 7-10, 4-dot 12-15, 5-dot 18-24. The generator rolls them by seed. | `tests/unit/core/test_chunk_assembler.gd::test_mystery_points_are_rolled_inside_their_tier_for_every_seed` | exists | M0 |
| REQ-RELIC-003 | Every carried relic costs -1 movement (Propellers I) and -1 O2 per turn. The Dive HUD shows the matching -N O2/TURN. | `tests/unit/core/test_treasure.gd::test_every_carried_treasure_costs_one_move_and_one_oxygen_whatever_its_dots` (partial); NEW: tests/unit/ui/test_hud_model.gd::test_req_relic_003_hud_shows_drain_per_turn | exists | M0 |
| REQ-RELIC-004 | The generator picks a relic identity at random among the 3 relics of its tier, by seed. | NEW: tests/unit/core/test_chunk_assembler.gd::test_req_relic_004_identity_is_picked_within_the_tier | new | M1 |
| REQ-RELIC-005 | Sonar shows tier, identity and points. Ping and Loaded Dice show tier and identity only. A pick-up shows the tier. | `tests/unit/core/test_treasure_known.gd::test_a_sonar_revealed_pickup_is_known`; NEW: tests/unit/core/test_treasure_known.gd::test_req_relic_005_reveal_flags_per_source | change | M1 |
| REQ-RELIC-006 | In the Vault, the relic tiles of the Zone D jackpot chunk are all 5-dot. | NEW: tests/unit/core/test_chunk_assembler.gd::test_req_relic_006_vault_jackpot_is_five_dot | new | M2 |
| REQ-BENCH-001 | The Sorting Bench opens after a safe surface with 1 or more relics. It never opens after a blackout. | `tests/unit/core/test_run_loop.gd::test_surfacing_with_relics_opens_the_salvage_press_and_banks_nothing_yet` | exists | M0 |
| REQ-BENCH-002 | Each relic gets one row. A carried Lost Loot gives one row per relic inside it. | NEW: tests/unit/core/test_workbench.gd::test_req_bench_002_lost_loot_one_row_per_relic | new | M1 |
| REQ-BENCH-003 | Each relic is Archived (points count as AP) or Scrapped (no score, one pick from a tray of 3). Choice can change before Confirm. | `tests/unit/core/test_workbench.gd::test_a_mixed_bench_banks_only_the_banked_relics` | exists | M0 |
| REQ-BENCH-004 | The tray of a 1-2 dot relic offers up to 3 distinct unlocked Common tools. Option 1 is the relic's affinity tool. | `tests/unit/core/test_workbench.gd::test_a_melted_one_or_two_dot_relic_offers_three_commons`; NEW: tests/unit/core/test_workbench.gd::test_req_bench_004_low_tier_tray_uses_unlocked_commons | change | M1 |
| REQ-BENCH-005 | The tray of a 3-5 dot relic offers up to 3 distinct options: a tool, +3 Max O2, +1 Power Cell Slot or a Level II upgrade. | `tests/unit/core/test_workbench.gd::test_a_melted_three_to_five_dot_relic_offers_three_better_options`; NEW: tests/unit/core/test_melt_tray.gd::test_req_bench_005_high_tier_tray_has_no_modules | change | M1 |
| REQ-BENCH-006 | Tools and boosts can repeat across trays of one bench. A Level II upgrade for one card cannot be picked twice. | `tests/unit/core/test_workbench.gd::test_the_same_lasting_option_cannot_be_picked_for_two_relics`; NEW: tests/unit/core/test_workbench.gd::test_req_bench_006_only_level_two_pick_is_unique | change | M1 |
| REQ-BENCH-007 | The tray draws tools only from unlocked tools. | NEW: tests/unit/core/test_melt_tray.gd::test_req_bench_007_tray_draws_only_unlocked_tools | new | M1 |
| REQ-BENCH-008 | The tool option of a 3-5 dot tray is the affinity tool if unlocked, else a random Rare, else a random Common, else none. | NEW: tests/unit/core/test_melt_tray.gd::test_req_bench_008_tool_option_fallback_order | new | M1 |
| REQ-BENCH-009 | A tray with fewer than 3 options shows fewer. A tray with 0 options disables Scrap for that relic. | NEW: tests/unit/core/test_melt_tray.gd::test_req_bench_009_short_tray_and_empty_tray | new | M1 |
| REQ-BENCH-010 | The game builds a relic's tray once. Switching between Archive and Scrap does not reroll it. | `tests/unit/core/test_workbench.gd::test_the_tray_is_stable_when_a_relic_is_re_melted` | exists | M0 |
| REQ-BENCH-011 | Confirm is enabled only when every relic is assigned and every scrapped relic has a pick. | `tests/unit/core/test_workbench.gd::test_every_relic_starts_undecided_and_blocks_confirm` | exists | M0 |
| REQ-BENCH-012 | An Archive All button archives every relic that has no choice yet. | `tests/unit/ui/test_game_session.gd::test_bank_all_banks_only_the_undecided_relics` | exists | M0 |
| REQ-BENCH-013 | A tool pick with a full hand of 3 is a keep-one offer: swap for a tool in hand or decline. | `tests/unit/core/test_gadget_hand.gd::test_a_full_hand_must_discard_to_keep_more` | exists | M0 |
| REQ-TOOL-001 | The game has 12 tools as data: type, tier (6 Common, 6 Rare), effect and one number. | `tests/unit/core/test_gadget_hand.gd::test_there_are_eight_distinct_gadgets`; NEW: tests/unit/core/test_gadget_hand.gd::test_req_tool_001_twelve_tools_six_common_six_rare | change | M1 |
| REQ-TOOL-002 | A tool is single use and free. It does not shift the belt. It is played in step 2. At most 1 tool per turn. | `tests/unit/core/test_gadgets.gd::test_only_one_gadget_per_turn_until_the_next_turn_begins` | exists | M0 |
| REQ-TOOL-003 | The tool hand holds at most 3. It is empty at run start and cleared at stratum end. Tools stay between dives. | NEW: tests/unit/core/test_gadget_hand.gd::test_req_tool_003_hand_clears_at_stratum_end | new | M2 |
| REQ-TOOL-004 | A tool never changes the turn order or the drain formula and never gives AP. | NEW: tests/unit/core/test_gadgets.gd::test_req_tool_004_tools_never_change_turn_rules | new | M1 |
| REQ-TOOL-005 | A tool that costs O2 must leave at least 1 O2. A refused tool is not spent. | `tests/unit/core/test_gadgets.gd::test_overclock_needs_at_least_three_oxygen_so_one_remains` | exists | M0 |
| REQ-TOOL-006 | Tools come from the Bench tray and from the Salvage II draw (a keep-one offer of 1 random unlocked tool). | `tests/unit/core/test_gadget_hand.gd::test_a_level_two_salvage_pickup_feeds_the_hand_through_the_deck` (partial); NEW: tests/unit/core/test_gadget_hand.gd::test_req_tool_006_salvage_draw_offers_unlocked_tool | exists | M0 |
| REQ-TOOL-007 | Spare Tank: +5 O2 up to Max O2. At 6 O2 or less before use, also +1 Power Cell. | `tests/unit/core/test_gadgets.gd::test_spare_canister_clutch_bonus_gives_a_battery_at_six_oxygen_or_less` | exists | M0 |
| REQ-TOOL-008 | Thermal Siphon: +4 O2 (up to Max O2) when on or next to a Thermal Vent. Otherwise refused. | `tests/unit/core/test_gadgets.gd::test_thermal_siphon_needs_a_vent_within_one_tile` | exists | M0 |
| REQ-TOOL-009 | Reverse Gear: swap the cards in the first and last belt slots. | `tests/unit/core/test_gadgets.gd::test_reverse_gear_swaps_slots_one_and_five` | exists | M0 |
| REQ-TOOL-010 | Emergency Overclock: -2 O2 and +2 Power Cells (capped). It needs more than 2 O2. | `tests/unit/core/test_gadgets.gd::test_overclock_trades_two_oxygen_for_two_batteries` | exists | M0 |
| REQ-TOOL-011 | Conveyor Clutch: move one card 2 slots right (clamped). Passed cards move one slot left. The last slot cannot move. | `tests/unit/core/test_gadgets.gd::test_clutch_slides_a_card_two_slots_right_shifting_the_others_left` | exists | M0 |
| REQ-TOOL-012 | Ping: reveal tier and identity of the nearest hidden relic tile ahead. Never exact points. Silt Cloud does not block it. | NEW: tests/unit/core/test_gadgets.gd::test_req_tool_012_ping_reveals_tier_and_identity_only | new | M1 |
| REQ-TOOL-013 | Loaded Dice: re-roll the tier of a hidden relic tile within 3 tiles, then reveal tier and identity. Points stay hidden. | NEW: tests/unit/core/test_gadgets.gd::test_req_tool_013_loaded_dice_rerolls_and_reveals | new | M1 |
| REQ-TOOL-014 | Ballast Balloon: one carried relic is weightless and adds no O2 drain for the rest of this dive. | `tests/unit/core/test_gadgets.gd::test_ballast_balloon_zeroes_weight_and_oxygen_drain_for_the_dive_but_keeps_the_points` | exists | M0 |
| REQ-TOOL-015 | Magnetic Grapple: pick up a relic within 2 tiles, any tier. Needs a free slot. Not for Lost Loot or Sealed Case. | `tests/unit/core/test_gadgets.gd::test_grapple_pulls_any_dot_level_from_a_tile_within_two_tiles` | exists | M0 |
| REQ-TOOL-016 | Lift Bag: +1 Backpack Slot for this dive. | NEW: tests/unit/core/test_gadgets.gd::test_req_tool_016_lift_bag_adds_one_slot | new | M1 |
| REQ-TOOL-017 | Hydro Anchor: flip an Ocean Current within 4 tiles. The push stays 1 tile. | `tests/unit/core/test_gadgets.gd::test_hydro_anchor_flips_a_current_within_four_tiles` | exists | M0 |
| REQ-TOOL-018 | Charge Pick: smash Brittle Coral or clear a Cable Snag within 1 tile, at no movement cost. | NEW: tests/unit/core/test_gadgets.gd::test_req_tool_018_charge_pick_clears_coral_and_snag | new | M1 |
| REQ-RUN-001 | A run is 5 strata in order: Shallows, Streets, Tunnels, Foundations, Vault. Depth and dives per stratum are data. | NEW: tests/unit/core/test_run_state.gd::test_req_run_001_five_strata_in_order | new | M2 |
| REQ-RUN-002 | Each stratum has a quota in AP, set as data by the balance sweep. Only AP archived in that stratum count toward it. | `tests/unit/core/test_run_state.gd::test_the_quota_is_twelve_per_dive_minus_four`; NEW: tests/unit/core/test_run_state.gd::test_req_run_002_quota_is_stratum_data_and_ap_resets | change | M2 |
| REQ-RUN-003 | Lasting upgrades (+3 Max O2, +1 Power Cell Slot, Level II) carry to the next stratum. Tools and Power Cells do not. | NEW: tests/unit/core/test_run_loop.gd::test_req_run_003_lasting_upgrades_carry_to_next_stratum | new | M2 |
| REQ-RUN-004 | A lost stratum ends the run. There is no retry of a stratum. | `tests/unit/ui/test_result_model.gd::test_a_lost_free_level_offers_retry_and_new_level`; NEW: tests/unit/ui/test_result_model.gd::test_req_run_004_lost_stratum_ends_run_without_retry | change | M2 |
| REQ-RUN-005 | A new run gets a random seed, or one the player types. Each stratum seed comes from the run seed and the stratum number. | NEW: tests/unit/core/test_run_state.gd::test_req_run_005_run_seed_gives_same_five_trenches | new | M2 |
| REQ-RUN-006 | Winning stratum 5 wins and ends the run. | NEW: tests/unit/core/test_run_loop.gd::test_req_run_006_winning_stratum_five_wins_the_run | new | M2 |
| REQ-RUN-007 | Training lesson 1 runs on first launch only. Lessons 2-4 start from Title > Training. Any lesson can be skipped. | `tests/unit/ui/test_launch_options.gd::test_completed_progress_with_no_flags_starts_a_normal_level`; NEW: tests/unit/ui/test_launch_options.gd::test_req_run_007_first_launch_opens_lesson_one_then_title | change | M2 |
| REQ-RUN-008 | Training finds do not unlock Codex entries and do not count toward Archive Picks. | NEW: tests/unit/ui/test_tutorial_progress.gd::test_req_run_008_training_does_not_touch_the_codex | new | M2 |
| REQ-CODEX-001 | Codex data holds lore only: 15 relic entries and 5 stratum entries. It has no rule effect. | NEW: tests/unit/core/test_codex.gd::test_req_codex_001_codex_has_twenty_lore_entries | new | M2 |
| REQ-CODEX-002 | A relic entry unlocks when that relic type first reaches the Sorting Bench in a run. It is marked NEW. | NEW: tests/unit/core/test_codex.gd::test_req_codex_002_relic_entry_unlocks_on_first_bench | new | M2 |
| REQ-CODEX-003 | A stratum entry unlocks when the player starts the first dive of that stratum. | NEW: tests/unit/core/test_codex.gd::test_req_codex_003_stratum_entry_unlocks_on_first_dive | new | M2 |
| REQ-CODEX-004 | The Codex persists across runs in the profile save. | NEW: tests/unit/core/test_codex.gd::test_req_codex_004_codex_persists_across_runs | new | M2 |
| REQ-CODEX-005 | When all three 5-dot relic types are found, winning the Vault shows a wordless sequence of three climate records. | NEW: tests/unit/ui/test_run_end.gd::test_req_codex_005_vault_win_plays_climate_sequence | new | M2 |
| REQ-CODEX-006 | Archive Picks: 1 per 2 new relic types (max 7), plus 1 for the first clear of stratum 3, plus 1 for stratum 5. 9 in all. | NEW: tests/unit/core/test_archive_picks.gd::test_req_codex_006_archive_picks_from_types_clears | new | M2 |
| REQ-CODEX-007 | The player spends each Archive Pick at the Run End screen to unlock one locked tool. No AP are spent. | NEW: tests/unit/core/test_archive_picks.gd::test_req_codex_007_pick_unlocks_tool_next_run | new | M2 |
| REQ-CODEX-008 | Three Common tools start unlocked: Spare Tank, Reverse Gear, Emergency Overclock. The other 9 start locked. | NEW: tests/unit/core/test_tool_unlocks.gd::test_req_codex_008_fresh_profile_unlocks_three_starter_tools | new | M2 |
| REQ-SAVE-001 | The run autosaves at dive start, Bench open, Bench Confirm, stratum end and quit, in user://. | NEW: tests/unit/core/test_run_save.gd::test_req_save_001_autosave_at_each_save_point | new | M2 |
| REQ-SAVE-002 | Title > Continue loads the run save. A quit mid-dive restores the dive start: same trench, seed and RNG state. | NEW: tests/unit/core/test_run_save.gd::test_req_save_002_continue_restores_dive_start | new | M2 |
| REQ-SAVE-003 | The run save is deleted when the Run End screen opens. | NEW: tests/unit/core/test_run_save.gd::test_req_save_003_run_save_deleted_at_run_end | new | M2 |
| REQ-SAVE-004 | A separate profile save holds Codex, unlocked tools, unspent picks, carry-over count, first-clear flags, Training flag, settings. | NEW: tests/unit/core/test_profile_save.gd::test_req_save_004_profile_survives_restart_roundtrip | new | M2 |
| REQ-SAVE-005 | Each save has a version number. An unreadable save is not loaded. The Title shows an error line and Continue is disabled. | NEW: tests/unit/core/test_profile_save.gd::test_req_save_005_broken_save_shows_error_state | new | M2 |
| REQ-UI-001 | The game has exactly 8 screens: Title, Dive, Sorting Bench, Stratum Result, Run End, Codex, Settings, Pause. | `tests/unit/ui/test_scenes_smoke.gd::test_every_screen_draws_without_errors`; NEW: tests/unit/ui/test_scenes_smoke.gd::test_req_ui_001_all_eight_screens_open; evidence: MCP runtime screenshot of each of the 8 screens | change | M3 |
| REQ-UI-002 | All screens live in one 16:9 shell of 1280x720: backdrop, play column, side meters, conveyor strip. | `tests/unit/ui/test_ui_metrics.gd::test_the_regions_stack_to_fill_the_portrait_canvas`; NEW: tests/unit/ui/test_shell_layout.gd::test_req_ui_002_shell_has_four_areas_at_1280x720; evidence: MCP runtime screenshot at 1280x720 | change | M3 |
| REQ-UI-003 | A card preview uses the real turn simulation. Only the reachable ledge lip glows: `current` (6 or more O2 left), `amber` (1-5), or `amber` stripes on `oxblood` plus an X glyph (blackout). No ghost character. | `tests/unit/ui/test_preview_highlights.gd::test_amber_between_one_and_five_oxygen` (partial); NEW: tests/unit/ui/test_turn_planner.gd::test_req_ui_003_preview_equals_real_turn_over_seeds; evidence: MCP runtime screenshot of the three signals | exists | M0 |
| REQ-UI-004 | Propellers and Tow Cable commit in two steps: select previews, a second select or CONFIRM commits. Esc or other click cancels. | `tests/unit/ui/test_tap_router.gd::test_tapping_a_highlighted_row_previews_it_and_a_second_tap_moves_there`; evidence: MCP runtime run of preview, cancel and commit | exists | M0 |
| REQ-UI-005 | Each belt cartridge shows its slot plate (strength), 48 px card art and Power Cell pips. The tooltip holds name, effect and numbers. Hatches under Slots 3 to 5 flush. The Slot 5 hatch lamp shows +1 Power Cell. | `tests/unit/ui/test_flush_labels.gd::test_slot_five_is_labelled_for_the_battery_and_three_and_four_for_cycling`; NEW: tests/unit/ui/test_flush_labels.gd::test_req_ui_005_hatches_under_slots_three_to_five_and_slot_five_lamp; evidence: MCP runtime screenshot of the default belt and one tooltip | change | M5 |
| REQ-UI-006 | Each tile type has a unique ledge silhouette and a 16 px glyph. All hidden relics share one ledge sprite. A revealed relic shows tier shape, numeral and pips. | `tests/unit/ui/test_tile_badges.gd::test_no_two_tile_kinds_share_both_a_silhouette_and_a_colour`; NEW: tests/unit/ui/test_tile_badges.gd::test_req_ui_006_hidden_relics_share_one_ledge_sprite; evidence: MCP runtime screenshot of all tile types | change | M1 |
| REQ-UI-007 | The Dive HUD shows ledger gauge, stratum name, depth, O2 gauge, backpack, next drain, Power Cells and tool hand. | `tests/unit/ui/test_hud_model.gd::test_the_hud_reads_the_dive_and_run`; NEW: tests/unit/ui/test_hud_model.gd::test_req_ui_007_dive_hud_shows_every_element; evidence: MCP runtime screenshot of the Dive HUD | change | M5 |
| REQ-UI-008 | The Brass Ledger Gauge shows Archived AP, a ghost of carried relics (exact or tier range with ?), pace ticks and dive bells. | `tests/unit/ui/test_ledger_model.gd::test_a_mixed_pack_adds_exact_points_to_the_range_of_the_rest`; evidence: MCP runtime screenshots of the three gauge cases | exists | M0 |
| REQ-UI-009 | A Bench Confirm that archives AP slams the gold to the new total. A Confirm that meets the quota shows QUOTA MET. | `tests/unit/ui/test_ledger_snap.gd::test_the_stamp_lands_after_the_slam_only_when_the_quota_was_crossed`; evidence: MCP runtime run and owner demo of slam and stamp | exists | M0 |
| REQ-UI-010 | With a relic carried and half Max O2 gone the HUD shows LOW O2 - HEAD HOME. Next drain to 0 shows BLACKOUT NEXT TURN. | `tests/unit/ui/test_turnaround_warning.gd::test_half_oxygen_or_less_with_a_relic_says_head_home`; evidence: MCP runtime screenshots of both banners | exists | M0 |
| REQ-UI-011 | A blackout with dives left shows a panel with dropped relics and points, gold-only gauge, dive bells and CONTINUE >>. | NEW: tests/unit/ui/test_result_model.gd::test_req_ui_011_blackout_panel_shows_dropped_relics; evidence: MCP runtime screenshot of the blackout panel | new | M5 |
| REQ-UI-012 | Every key in the keyboard map is an InputMap action. Players can remap each in Settings. The map is saved in the profile. | NEW: tests/unit/ui/test_input_map.gd::test_req_ui_012_remapped_key_survives_restart; evidence: MCP runtime run of a key remap and restart | new | M3 |
| REQ-UI-013 | Every in-world name (tile, card, tool, Power Cell, AP, Lost Loot, Bench, Archive Pick) has a plain tooltip. | NEW: tests/unit/ui/test_display_names.gd::test_req_ui_013_every_glossary_name_has_a_tooltip; evidence: owner demo and one MCP runtime screenshot of a tooltip | new | M5 |
| REQ-UI-014 | Every text and background pair is in one list and meets WCAG AA 4.5:1. Tier colours meet 3:1 against numeral ink. | `tests/unit/ui/test_ui_kit.gd::test_every_text_and_number_colour_pair_the_brass_ui_uses_reads_at_wcag_aa`; NEW: tests/unit/ui/test_ui_kit.gd::test_req_ui_014_one_pair_list_meets_wcag_aa | change | M4 |
| REQ-UI-015 | Settings has a screen-shake toggle and a motion toggle. With motion off, ambient motion and slam effects do not play. | NEW: tests/unit/ui/test_settings.gd::test_req_ui_015_motion_and_shake_toggles_stop_effects; evidence: MCP runtime run with each toggle off | new | M7 |
| REQ-UI-016 | A refused play shows its reason as plain text near the belt. | `tests/unit/ui/test_hint_text.gd::test_a_refused_card_says_why` | exists | M0 |
| REQ-UI-017 | Each screen shows the empty and error states listed in section 7.3. | NEW: tests/unit/ui/test_scenes_smoke.gd::test_req_ui_017_empty_and_error_states_show_text; evidence: MCP runtime screenshot of each listed state | new | M5 |
| REQ-ART-001 | Every sprite has its native size from section 8.1 and draws at scale 1: character frame 32x38, ledge 64, cartridge 80, card and tool art 48, relic 64. | NEW: tests/unit/ui/test_art_assets.gd::test_req_art_001_sprite_native_size_and_scale; evidence: sprite sheet screenshot and MCP runtime screenshot | new | M4 |
| REQ-ART-002 | Every pixel is one of the 16 palette colours or alpha 0. The palette-lock step fails on one off-palette pixel and on partial alpha. | NEW: tests/unit/ui/test_art_assets.gd::test_req_art_002_palette_lock_rejects_off_palette_pixel_and_partial_alpha; evidence: palette-lock step output | new | M4 |
| REQ-ART-003 | Each stratum has its own ramp, one backdrop silhouette and 3 props. Ledges, cartridges and UI parts are shared. | NEW: tests/unit/ui/test_art_assets.gd::test_req_art_003_each_stratum_has_ramp_backdrop_props; evidence: MCP runtime screenshot of each stratum | new | M4 |
| REQ-ART-004 | Pack art first. Sprite Fusion only for the `SF` gaps of ASSET_REGISTRY. Each sprite names a source. Each Sprite Fusion sprite has a ledger row. | NEW: tests/unit/ui/test_art_assets.gd::test_req_art_004_every_sprite_has_source_ledger; evidence: asset list sources and ledger rows | new | M4 |
| REQ-ART-005 | The hidden relic has one 64 px sprite for all tiers and one 32 px orb in the dive. Each of the 15 relics has its own 64 px sprite. | NEW: tests/unit/ui/test_art_assets.gd::test_req_art_005_hidden_and_fifteen_relic_sprites; evidence: sprite sheet screenshot | new | M4 |
| REQ-ART-006 | Icons are drawn shapes. The UI uses no emoji and no font star glyphs. | `tests/unit/ui/test_ui_text_is_font_safe.gd::test_ui_code_uses_only_ascii_outside_comments` | exists | M0 |
| REQ-ART-007 | Each of the 12 tile types has its own 64x64 ledge sprite with a unique silhouette and a 16 px glyph. Ledges are drawn staggered from the run seed (offset -56 to +56 px, row pitch 96 to 128 px). The same seed gives the same layout. | NEW: tests/unit/ui/test_trench_layout.gd::test_req_art_007_layout_same_for_seed_and_within_ranges; evidence: MCP runtime screenshot of all 12 ledges in one dive | new | M5 |
| REQ-ART-008 | The character stands on the ledge top face, faces the camera and plays the state map of ART_BIBLE 5.2 (hop, land, dive, tool, hurt, drown, collect treasure). The move is scripted. | evidence: MCP runtime run of each state; owner demo | new | M5 |
| REQ-ART-009 | The belt is a deck conveyor of 5 square cartridges. A played cartridge arcs to the character, bursts bubbles and drops on Slot 1; the others slide right. The hatch under Slot 3, 4 or 5 flushes it. | evidence: MCP runtime run that plays and flushes each slot; owner demo | new | M5 |
| REQ-ART-010 | Each HUD element is an object in the world (ART_BIBLE 10). | evidence: MCP runtime screenshot of the Dive screen with the O2 pipe, ledger plaque, satchel, depth marks and Power Cell rack | new | M5 |
| REQ-ART-011 | Each event of the juice table (ART_BIBLE 12) plays its motion and particles. The motion and shake toggles turn them off. M7 tunes the values. | evidence: MCP runtime run of each event with the toggles on and off; owner demo | new | M5 |
| REQ-ART-012 | Each stratum dims with depth in 3 dither steps, and a dither frame grows in from the screen edge as O2 falls (ART_BIBLE 4.6). Both are PNG overlays with no partial alpha. | evidence: MCP runtime screenshots at 3 depths and at O2 above half, at half and at 5 or less; palette lock on the overlays | new | M5 |
| REQ-ART-013 | A Sonar or Ping scan sweeps a ring from the character. Reached orbs flare and show their tier badge. An orb in a Silt Cloud flickers and stays hidden. A revealed relic tooltip shows its 64 px sprite, name and points. | evidence: MCP runtime run of a scan, a blocked scan and a revealed tooltip; owner demo | new | M5 |
| REQ-AUDIO-001 | Every event in the SFX bank list plays its sound. | `tests/unit/ui/test_sfx_bank.gd::test_every_feedback_cue_has_a_sound`; NEW: tests/unit/ui/test_sfx_bank.gd::test_req_audio_001_every_sfx_event_plays; evidence: owner demo (the owner hears each event) | change | M7 |
| REQ-AUDIO-002 | Each stratum plays its own ambient loop. | NEW: tests/unit/ui/test_sfx_bank.gd::test_req_audio_002_each_stratum_plays_its_ambient_loop; evidence: owner demo (the owner hears each ambient loop) | new | M7 |
| REQ-AUDIO-003 | The game runs with music files missing. With them present, Settings > Credits shows the credit line. | NEW: tests/unit/ui/test_scenes_smoke.gd::test_req_audio_003_runs_without_music_and_shows_credits; evidence: MCP runtime run with no music files, and a Credits screenshot | new | M7 |
| REQ-AUDIO-004 | The game has no voice lines. | NEW: tests/unit/ui/test_art_assets.gd::test_req_audio_004_asset_list_has_no_voice_files; evidence: asset list has no voice files | new | M7 |
| REQ-AUDIO-005 | Settings has master, music and SFX volume, saved in the profile. | NEW: tests/unit/ui/test_settings.gd::test_req_audio_005_volumes_persist_in_profile | new | M7 |
| REQ-RUN-009 | Per stratum, the careful-bot win rate over 300 seeds (fresh profile) is inside the accepted band. | `tests/unit/ui/test_level_balance.gd::test_the_bot_wins_the_first_ramp_levels_most_of_the_time_and_the_full_depth_ones_sometimes`; NEW: tests/unit/ui/test_level_balance.gd::test_req_run_009_careful_bot_win_rate_inside_band | change | M6 |
| REQ-RUN-010 | No stratum is won on dive 1. The best first-dive AP of the careful and reckless bots is below the quota. | `tests/unit/ui/test_level_balance.gd::test_no_level_is_ever_won_on_its_first_dive`; NEW: tests/unit/ui/test_level_balance.gd::test_req_run_010_no_stratum_won_on_dive_one | change | M6 |
| REQ-UI-018 | A full 5-stratum run completes with no error and no warning from game code. | NEW: tests/unit/ui/test_full_run.gd::test_req_ui_018_scripted_five_strata_run_clean | new | M7 |
| REQ-UI-019 | The WCAG AA pair test and the tier 3:1 test pass in the final G2 run. | NEW: tests/unit/ui/test_ui_kit.gd::test_req_ui_019_contrast_tests_pass_in_final_gate | new | M7 |
| REQ-UI-020 | Every screen has a keyboard path. Each listed action works with keys only. | NEW: tests/unit/ui/test_scenes_smoke.gd::test_req_ui_020_every_screen_works_with_keys_only; evidence: MCP runtime run, listed in keyboard-paths.md | new | M7 |
| REQ-UI-021 | The Web export builds with scripts/export_web.sh, opens in a browser, starts a run and saves. | MANUAL: evidence docs/evidence/ui-021-web-export.md (a human opens the build and records the result) | manual | M7 |
| REQ-UI-022 | Evidence screenshots exist: one per screen at 1280x720, linked from the demo file. | MANUAL: evidence docs/evidence/ui-022-screenshots.md (a human or the capture script lists the 8 screenshots) | manual | M7 |

## Suggested test names for core logic

A `NEW:` entry in the table is a suggestion. It is not a requirement. Write the test when it helps.

- Core areas (LOOP, BELT, CARD, TILE, RELIC, BENCH, TOOL, RUN, SAVE): a test is recommended. A missing test is a warning in `scripts/gates.sh`, not a failure.
- A good name contains `req_<area>_<nnn>` in lowercase. Example: `test_req_belt_001_belt_size_constant_is_five`. Then a grep finds it.
- CODEX: the rules are data and profile logic. Tests are welcome. The script does not check them.
- UI, ART and AUDIO: the proof is evidence, not a test. Evidence is an MCP runtime screenshot plus the owner demo (see [GATES.md](GATES.md)). A row also keeps a `NEW:` test suggestion, which is optional. Cheap tests that already exist stay green.
- A `manual` row needs an evidence file under `docs/evidence/`.

## Summary

Computed by script from the table above (159 rows).

| Status | Rows |
| :--- | :-: |
| exists | 66 |
| change | 22 |
| new | 69 |
| manual | 2 |
| total | 159 |

| Milestone | Rows |
| :--- | :-: |
| M0 | 66 |
| M1 | 30 |
| M2 | 27 |
| M3 | 4 |
| M4 | 6 |
| M5 | 12 |
| M6 | 3 |
| M7 | 11 |
| total | 159 |

Status by milestone:

| Status | M0 | M1 | M2 | M3 | M4 | M5 | M6 | M7 |
| :--- | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: |
| exists | 66 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| change | 0 | 10 | 4 | 2 | 1 | 2 | 2 | 1 |
| new | 0 | 20 | 23 | 2 | 5 | 10 | 1 | 8 |
| manual | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 2 |
