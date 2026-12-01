# Trench Shift — TDD Implementation Overview

> Spec source: **`core-rules-mvp-constraints.md`** (locked 2026-11-30); `trench-conveyor-gdd.md` restates it and lists the calls the rules left open.  
> Engine: **Godot 4.7.2** + **GUT 9.7.1**. Core rules stay Node-free for headless tests.

## How we build (Iron Law)

```text
NO PRODUCTION CODE WITHOUT A FAILING TEST FIRST
```

1. **RED** — Write one failing GUT test that names the behavior from the GDD.  
2. Confirm it fails for the right reason (missing type / assertion fail).  
3. **GREEN** — Write the smallest GDScript that makes that test pass.  
4. **REFACTOR** — Clean names/duplication; keep the suite green.  
5. Commit. Next test.

UI scenes (`src/ui/`) only wrap already-tested `src/core/` APIs. Preview highlights call the same `TurnMachine.simulate()` the real turn uses.

## What you need installed

| Goal | Need Godot? |
| :--- | :--- |
| Run unit tests (headless) | **Yes** — Godot **4.7.2** binary (CLI / headless is enough) |
| Play / greybox in editor | **Yes** — Godot **4.7.2** editor |
| Read this plan / edit docs | No |
| CI on GitHub Actions | Godot 4.7.2 installed by the workflow |

Download: [Godot 4.7.2 Standard](https://godotengine.org/download) (or Steam). No separate compiler. Optional: export templates later for Web/Android builds (Week 4).

## Repo layout

```text
trench-shift/
├── project.godot
├── src/core/          # Pure GDScript — TDD here first
├── src/ui/            # Scenes, input, juice — after core is green
├── tests/unit/        # GUT scripts (test_*.gd)
├── tests/support/     # test-only builders (not collected)
├── scripts/           # run_tests.sh (strict headless runner)
├── addons/gut/        # Vendor GUT after first local install
└── docs/              # This plan + GDD snapshot
```

## Test pyramid for this game

1. **Unit (most of the effort):** conveyor and flush, drain, backpack, card formulas, coral / vent / current movement, collapse, gadgets, the Salvage Press (Bank / Melt, melt trays).  
2. **Integration:** a scripted level (surface, Salvage Press, blackout, Ruin Stack recovery, win) through `TurnMachine`, and the demo bot playing whole levels through the UI session.  
3. **Manual / playtest:** portrait tap flow, juice, balance (Weeks 3–4) — not a substitute for unit tests.

## Realignment to the locked rules (current)

The earlier waves A-E were built against a GDD that has since been replaced. The repo was realigned in one pass, rebuilt test-first: new tests were written and seen **red** (GUT reports the ignored scripts) before each production file existed, and the key rules were mutation-checked afterwards (drain, flush slot, Salvage L2 reach, Tow rounding, Propellers minimum, stack slot count, draft band edge, coral cost, battery cap, collapse): every mutation failed at least one test.

| Step | What | Tests |
| :---: | :--- | :--- |
| 1 | **Data layer:** `Treasure` (1-5 dots, locked point ranges), `TrenchTile` (mystery, sand, current, coral, vent, Ruin Stack), flat `TrenchGraph` (collapse, bottom-tile stack), `ConveyorState` (flush, 3-battery cap), `LevelConfig` (X dives + quota), `RunState` (Research Points, upgrades, suit stats), `SuitModules` | `test_treasure`, `test_trench_tile`, `test_trench_graph`, `test_conveyor_state`, `test_run_state` |
| 2 | **Dive engine:** `TurnResolver` (drain at turn start, blackout at 0, backpack of 3 with the stack as one slot, walking with coral smash and vent entry, end-of-turn current), `WalkPlan` (pure planning shared by previews and real walks) | `test_dive_turns`, `test_movement` |
| 3 | **Five cards L1 / L2:** `PropellersCard`, `TowCableCard`, `SalvageCard`, `RebreatherCard`, `SonarCard` | `test_cards_move`, `test_cards_salvage_sonar` |
| 4 | **Turn machine:** `TurnAction`, `TurnReport`, `TurnMachine.simulate / execute` (gadget, batteries, card or flush, belt shift, tile trigger, next drain), `DiveClone`, adapted `Gadgets` / `GadgetHand` / `GadgetDeck` | `test_turn_machine`, `test_gadgets`, `test_gadget_hand`, `test_clone` |
| 5 | **Economy and loop:** `RewardDraft` / `RewardCard` (bands 1-7 / 8-15 / 16+), `RunLoop` (dives, quota, early win, blackout without draft), seeded `TrenchGenerator` | `test_reward_draft`, `test_run_loop`, `test_trench_generator` |
| 6 | **UI on the new rules:** single-column `TrenchLayout`, `TurnPlanner` (flush, batteries up to held, coral smash destinations, Salvage pick-up / drop), `GameSession` (diving / intermission / result), `RewardModel`, `HudModel` with a 3-slot backpack, new `UiMetrics`, painters and screens, `DemoBot` | `tests/unit/ui/*` including scene smoke tests and the ASCII guard |

Rules removed from the old build: forks and lanes, Gadget Cache, Shop and gold, passive gear prices, quota tiers, Quick Hook, Reach Claw / Salvage extras, Submarine Lock, per-turn battery cap, tier-based weight and oxygen penalties, dormant vents.

## First-level tutorial (current)

Built test-first on top of the realigned rules: a core step (data and rules, no UI), then a scene-free presenter step, then thin scenes. Mutation-checked on the low-air threshold, the flush guard, clearing the starting belt, input gating, the collapse fade and the spotlight geometry.

| Step | What | Tests |
| :---: | :--- | :--- |
| 1 | **Core:** `ConveyorState.TUTORIAL_ORDER` / `FLUSH_SLOT` and `reset_to_dive_default(order)`; `RunState.starting_belt` (empty for normal play, cleared by `RunLoop` when dive 1 ends); `TrenchGraph.collapse()` returns a `CollapsePlan` that `RunLoop.last_collapse` keeps; `TurnMachine` refuses a flush when there is no Slot 5; `TutorialLevel` (scripted trench, 3 dives, quota 8) | `test_tutorial_level` (including a scripted win), additions to `test_conveyor_state`, `test_turn_machine`, `test_run_state`, `test_trench_graph`, `test_run_loop` |
| 2 | **Presenters:** `TutorialCoach` (the five-step state machine and input gating), `TutorialProgress` (the saved flag), `SpotlightMask` (dim rectangles around the holes), `CollapseAnimation` (fade, then slide); `GameSession.start_tutorial()` and `TapRouter` gating; `TurnPlanner` ignores slots a short belt lacks | `test_tutorial_coach`, `test_tutorial_progress`, `test_spotlight_mask`, `test_collapse_animation`, additions to `test_tap_router`, `test_game_session`, `test_turn_planner`, `test_ui_metrics`, `test_hud_model` |
| 3 | **Scenes:** `TutorialPainter` (dim, pulse, prompt panel with SKIP), `TrenchPainter` draws collapse frames, `ConveyorPainter` draws short belts, `GameScreen` runs the animation (paused while a gadget offer is open), `Main` flags, `src/dev/TutorialDriver.gd` | scene smoke tests (real taps through every step, animation, short belt) |

The coach never touches the rules: it reads the dive, is told about committed turns and screen changes, and exposes `prompt()` plus `permits_*` checks the tap router consults.

## Teaching campaign: lessons 2-4 (current)

Same order as the first lesson: core data and rules first, then scene-free presenters, then thin scenes. Mutation-checked on the lane lock, current strength, display-row gaps, fork unwrapping, the once-only gadget lesson, lesson saving, lane tap columns and the coral-tooltip card check; one surviving mutant (the once-only guard) got its own test.

| Step | What | Tests |
| :---: | :--- | :--- |
| 1 | **Core:** `TrenchGraph` gains mini-forks (route plus lanes, `choose_lane`, `placements`, display `row_of`, per-lane collapse with unwrapping); `TrenchTile.current_strength` and a multi-tile push in `TurnResolver.resolve_tiles`; `TurnResolver.choose_lane`, `TurnAction.choosing_lane` and the machine step for it; `ConveyorState.TUTORIAL_ORDER_SONAR`; `TutorialCampaign` (levels 1-4: trench, config, first belt) | `test_trench_fork`, `test_dive_forks`, `test_tutorial_campaign`, additions to `test_movement` |
| 2 | **Presenters:** `TutorialCoach` learns SONAR, FORK and GADGET lessons per level and remembers taught lessons across the campaign; `TutorialProgress` saves lessons won; `GameSession` runs the campaign (`start_tutorial(level)`, next / retry / normal, `choose_offer` hook for the first gadget); `HazardTooltips`; lane-aware `TrenchLayout`, `UiMetrics` columns, `TurnPlanner` destinations (lane switching, smashed coral, rows), `TapRouter` columns | `test_teaching_campaign`, `test_hazard_tooltips`, `test_tutorial_progress`, additions to `test_trench_layout`, `test_ui_metrics`, `test_turn_planner`, `test_tap_router`, `test_tutorial_coach` |
| 3 | **Scenes:** `TrenchPainter` draws lanes and dims the lane not taken, `TutorialPainter` (tile, tray and fork spotlights), `TooltipPainter`, Sonar click-in slide, diver row follows display rows, result screen lesson caption and button; `src/dev/ShotDriver` base with `TutorialDriver` and `LessonsDriver`; `Main` picks the lesson from saved progress | scene smoke tests with real clicks on every new lesson |

## UI polish and playtest UX pass (branch `polish/playtest-ux`)

Presentation work on the finished rules: no new mechanics, levels or economy. Presenter behavior was written test-first; the painters are thin and checked by scene smoke tests plus screenshots and a real-window recording (`media/polish/`). Mutation-checked: the half-O2 and blackout thresholds, preview-then-commit routing, focus clearing, the four-chip cap, floaters on surfacing, tile captions and the collapse-on-every-dive rule (two surviving mutants, the chip cap and the surfacing floater, each got a test).

| Area | Change | Tests |
| :--- | :--- | :--- |
| Preview vs commit | `TurnPlanner.focus`: the first tap on a reachable tile previews it, a second tap or CONFIRM commits; changing the selection, batteries or gadget drops it. Cancel (`X`) beside CONFIRM; both moved onto the conveyor rail so they no longer hide the bottom trench rows. `PreviewSummary` chips (depth, O2, relic, battery, reveal, current, gadget draw) | `test_turn_planner`, `test_tap_router`, `test_preview_summary`, `test_ui_metrics`, `test_hint_text` |
| Belt feedback | `TurnPlanner.shift_preview` (`3>4` growth on the cards that slide right); card art, name and big power number; a rail that drifts; eased slide-in when a card unlocks | `test_turn_planner`, scene smoke |
| Air readability | `TurnaroundWarning` (low O2 at half with a relic, blackout next turn), HUD gauge as one cell per breath, drain readout, pulsing submarine; `TurnFloaters` (`O2 -1`, `+1 RELIC`; Rebreather floats `O2 +X` and the drain `O2 -D` apart, with `BREATHE +X` / `DRAIN -D` preview chips, from `TurnReport.o2_restored`) | `test_turnaround_warning`, `test_turn_floaters`, `test_hud_model` |
| Tile readability | `TileLabels` captions, gem-per-dot relics, coral, vent, flowing current chevrons, Ruin Stack chest | `test_tile_labels`, `test_trench_layout` |
| Look | (superseded by the brass pass below) Silkscreen / Press Start 2P (OFL) drawn unsmoothed on the 8 px grid via `UiKit` (snap, wrap, width); `AtmospherePainter` (gradient, shafts, parallax rock and kelp, snow, surface); intermission, result and offer screens restyled with the same backdrop | `test_ui_kit`, `test_ui_text_is_font_safe` |
| Collapse | Every dive after the first opens with the collapse animation (it was tutorial-only) | scene smoke |
| Copy vs locked rules | Level II cards named `X II` with the locked effect text; Sonar lesson no longer claims gadgets; "O2" wording throughout | `test_display_names`, `test_teaching_campaign` |

## Soft-cycle flush and seeded chunk generation (branch `feat/flush-chunk-gen`)

Design and plan: `docs/2026-11-30-flush-battery-chunk-gen-design.md` and `-plan.md` (store). Written test-first (red seen as ignored scripts); mutation-checked on the flush bounds, the battery slot, the pool and adjacency rule, fork order, lane equality, point rolls and the `CYCLE` label (two redundant-rule mutants were simplified away, one untested mutant got a test).

| Task | What | Tests |
| :---: | :--- | :--- |
| 1 | `ConveyorState.can_flush / flush(slot) / earns_battery`: Slots 3-5 flush to Slot 1, only Slot 5 gains a battery (lost at the cap), Slots 1-2 refused, short belts flush the slots they have; `TurnMachine` uses it so previews match commits | `test_conveyor_state`, `test_turn_machine` |
| 2 | UI: flush tabs over Slots 3-5 (`CYCLE` / `+1 BAT`, struck through when the battery would be wasted), `FlushLabels`, `TurnPlanner.tap_flush(slot)`, `TapRouter`, CONFIRM / cancel moved over Slots 1-2 of the rail, `CYCLE` / `BATTERIES FULL` preview chips, battery cue only for Slot 5, tray hint | `test_flush_labels`, `test_ui_metrics`, `test_turn_planner`, `test_tap_router`, `test_preview_summary`, `test_feedback_cues`, scene smoke |
| 3 | `ChunkTemplate`, `ChunkLibrary` (10 chunks), `ChunkAssembler` (four zones, 18 tiles, one fork + one obstacle in B, two different risks in C, a guarded jackpot in D), `TrenchGenerator` facade; depth palette retuned for 18 tiles | `test_chunk_template`, `test_chunk_library`, `test_chunk_assembler`, `test_trench_generator`, `test_depth_palette` |
| 4 | Locked rules (flush line and Battery Tokens), GDD sections 1, 6, 6b, README | n/a |

Chunk pool authored: A `Sandy Steps` `.1.2`, `Kelp Drift` `1.2.`; B forks `The Greedy Fork` (`...` / `232`), `Coral Split` (`.1.` / `2c3`); B obstacles `Coral Gate` `2c2`, `Rip Current` `2>3`; C `Vent Stack` `3v4`, `Boiler Shelf` `v34`; D `Guarded Hoard` `<5`, `Undertow Cache` `<4`.

## Dive count and quota balance pass (branch `balance/dive-quota`)

Formula: quota = `12 x dives - 4` (20 / 32 / 44); dive count by level index, cycling 3, 4, 2 (`LevelConfig.for_level`); `GameSession.level_index` (reset by `restart(seed)`, +1 by `new_run()`, 0 after the lessons). Numbers validated, not just modeled: `scripts/balance_sweep.gd` (the demo bot over 400 seeds) gave win rates of 55 / 67 / 61% for the careful bot and 30 / 24 / 22% for the reckless one; the best first dive stays below the smallest quota. Full table and reasoning in the GDD section 6c. Prior analysis: `internal/balance-pass-dive-quota-analysis.md`.

| Change | Tests |
| :--- | :--- |
| `LevelConfig`: quota formula with clamping, `DIVE_CYCLE`, `for_level`, `for_seed` removed | `test_run_state` |
| `GameSession.level_index`, new-run stepping, seed picks only the trench | `test_game_session` |
| Exact quota edges (win at the quota, lose one short, last dive) | `test_run_loop` |
| Bot sample sweep: no dive-1 win, win rate neither 0 nor 100% per dive count | `test_level_balance` |
| `DemoBot` knobs (`depth_cap_base/step`, margin, rows): default is now the careful player (it was the reckless one) | `test_demo_bot` |

Mutation-checked: the 12, the -4, the cycle order, the clamp, `>=` vs `>` on the quota, the index increments and resets, and the lesson-to-free handover; the `posmod` mutant is equivalent (GDScript indexes negative positions from the end) and the bot-cap mutant is covered by a defaults test.

## Early depth ramp (branch `feat/early-depth-ramp`, tracker NOI-20)

Spec: `docs/2026-11-30-early-depth-ramp.md` (store). Free levels are 10 / 14 / 18 tiles by `level_index` (full A-D from the third level); lessons stay scripted. Details and the sweep table: GDD section 6d.

| Change | Tests |
| :--- | :--- |
| `LevelConfig.depth`, `DEPTH_RAMP`, `depth_for_level`; `GameSession.start_free_level(seed, index)` passes the depth to `TrenchGenerator.generate(seed, length)` | `test_run_state`, `test_game_session` |
| `ChunkAssembler.assemble / plan(seed, length)`: the same seven picks per seed, then A,B,B (10), A,B,B + trimmed C (14), A,B,B,C,C,D (18); no padding; off-ramp lengths snap down | `test_depth_ramp`, `test_trench_generator` |
| Two four-tall `C_LITE` chunks (`TAG_RISK_LITE`), pool now 12 | `test_chunk_library` |
| Sweep finding: `DEPTH_QUOTA_CAP` (27 / 44 / 74) so no seed is unwinnable; the only quota change is 32 to 27 on the ten-tile level | `test_run_state`, `test_depth_ramp` (every seed holds more loot than its quota; the 27 structural floor) |
| Per-level bot sweep: no dive-1 win, opener gentlest, later levels neither 0 nor 100% | `test_level_balance` |
| Lessons untouched | `test_game_session`, `test_trench_generator` |

Mutation-checked (ramp values, index clamp, cap value and cap use, the 14 and 18 snap boundaries, the trimmed pick, the depth wiring in the session); one boundary mutant (17 vs 18) got its own test, and swapping two tiles inside `C_LITE_01` is not a rule change so it is not pinned.

## Brass HUD and tile badges (branch `polish/brass-hud-tiles`)

Presentation only; no rule or mechanic changed. GDD section 5 (Tiles name themselves, HUD, Look).

| Change | Tests |
| :--- | :--- |
| `TileBadges` (scene-free): each tile maps to a `Badge` (shape, colour, numeral, pips, chevrons, count); no two kinds share shape and colour, tiers I-V are circle / diamond / triangle / square / star, terrain has no numeral, a strong current has two chevrons, a stack shows its highest dot, revealing a tile does not change its badge | `test_tile_badges` |
| `UiKit`: brass and parchment palette, `contrast()` (WCAG), `TEXT_PAIRS` (every drawn text and background pair at >= 4.5:1), card header bands carry cream text, tabular sans number face (`number`, `number_in`, `number_width`), `brass_frame`, `well`, `plate`, `parchment`, `rivet` | `test_ui_kit` |
| `BadgePainter` draws the silhouettes; `TilePainter` is the badge well, numeral cartouche, pips and caption; HUD, tray, conveyor, preview strip, tutorial and hazard panels, intermission, result and offer screens use the same helpers (no second visual system) | scene smoke and the full-run tests render every painter; stills in the store `media/brass-polish/` |
| Font: Atkinson Hyperlegible Bold (OFL) in `assets/fonts/` | `test_ui_kit` |

Mutation-checked: the strong-current threshold and chevron count, the roman range, the numeral and pip wiring, the tier shape table, current direction, the stack count, the contrast formula and its luminance weights, tabular digits, and the ink colour.

## Salvage Press and blackout end screens (branch `feat/salvage-press`)

Plan: `docs/2026-11-30-salvage-press-plan.md` (store). Replaces the Reward Draft; GDD sections 1, 4, 5 and 6 and the locked rules were amended. Quotas, dive counts and the depth ramp are unchanged; only how Research Points arrive changed (Bank only).

| Change | Tests |
| :--- | :--- |
| `Workbench`: Bank or Melt per relic, picks, live point preview, complete / confirm once, changeable until confirm, one tray per relic (no reroll), no duplicate lasting pick across relics | `test_workbench` |
| `MeltTray` (from `RewardDraft`, now removed): 1-2 dots offer three Commons; 3-5 dots offer three better options with at least one lasting boost; no owned or already-picked flip or module; Level II flips only for cards at I; seeded | `test_melt_tray` |
| `RunLoop`: `Phase.WORKBENCH` replaces `DRAFT`; an empty backpack skips it, a blackout never opens it; `confirm_workbench` banks and applies | `test_run_loop`, `test_full_run` |
| `GameSession`: `SCREEN_WORKBENCH`, bank / melt / pick / confirm / Bank All, next dive after confirm, `retry_level`, level totals | `test_game_session` |
| `WorkbenchModel` (rows, tray, RP preview, status, 14-row cap) and `ResultModel` (QUOTA MET / QUOTA FAILED / BLACKOUT, haul lines, RETRY LEVEL + NEW LEVEL after a loss; a lesson keeps one button) | `test_workbench_model`, `test_result_model` |
| `UiMetrics` press and result-button geometry; `TapRouter.workbench_tap / result_tap` | `test_ui_metrics`, `test_tap_router` |
| `WorkbenchScreen`, `QuotaBar`, reworked `IntermissionScreen` (blackout / empty-handed CONTINUE) and `ResultScreen`, all thin over the presenters | `test_scenes_smoke` |
| Tutorial: one `Step.WORKBENCH` prompt (Bank scores, Melt trades) the first time lesson 1 reaches the press | `test_tutorial_coach`, `test_teaching_campaign` |
| `DemoBot`: banks the biggest relics until on pace for the dive (all of the quota on the last), melts the surplus for the best option | `test_demo_bot`, `test_level_balance` |

Balance smoke (careful bot, 120 seeds, bank-all so the haul bands are unchanged): level 0 100%, level 1 61%, level 2 49%, level 3 56% (the depth-ramp report had 100 / 66 / 52 / 68). The drop is the removed draft upgrades; not adjusted, per the plan. Two measurement bugs the press exposed were fixed: the sweep and `test_level_balance` now read Research Points after the press is confirmed, not at surfacing.

Mutation-checked (27 mutants: tray band and size, the lasting-pick guarantee, owned / picked exclusion, the O2 boost, the Level II filter, what Bank counts, the melt-pick completeness, confirm gating, banked vs total points, the duplicate-pick refusal, tray reroll, clearing a pick, empty-backpack skip, blackout vs surface branch, focus clearing, level melt totals, retry-button rule, blackout kind, quota-reached edge, row cap, the bot's pace and ordering, tap routing and the lesson once-only). Two survivors got tests (the quota-reached edge, an invisible tray taking picks); the others died on the first run.

## Brass Ledger Gauge (branch `feat/brass-ledger-gauge`)

Design and plan: `docs/2026-11-30-brass-ledger-gauge-design.md` and `-plan.md` (store). Presentation only: no rule or quota changed. Snap timing A (ghost becomes gold only when the Salvage Press Confirm banks it).

| Change | Tests |
| :--- | :--- |
| `Treasure.known`: set when lifted from a Sonar-revealed or face-up tile or out of a Ruin Stack; survives clones | `test_treasure_known` |
| `LedgerModel` (scene-free): gold, ghost known / min / max, `?` unknown count, label (`6+21/27`, `6+5/?/27`), pace ticks per dive, dive pips, last-dive warning, QUOTA MET stamp; factories for the dive HUD, the press (exact pending Banks, melts excluded) and the level screens | `test_ledger_model` |
| `LedgerSnap`: the Confirm slam as a pure function of age (gold rises old to new, flash, shake, stamp only when the quota was crossed, idle frames never override the gold); `GameSession.confirm_workbench` starts it only when points were banked | `test_ledger_snap` |
| `LevelBrief`: the order slip (DEPTH, DIVES, QUOTA), tap or about 1 s dismiss, slide, off for demos and tours; the session opens it for every free level and lesson, not for later dives | `test_level_brief` |
| `LedgerPainter` + `UiKit.tube_frame / number_outlined`: tube, gold, hatched ghost, `?`, pace ticks, outlined figures, amber pulse, stamp, dive bells; `QuotaBar` removed. Dive HUD row one now holds the tube (the `N/M RP` text is gone) and the oxygen gauge slimmed to fit | `test_ledger_painter` (geometry, hatch bounds, WCAG), `test_ui_metrics`, scene smoke |
| `BriefOverlay` (thin) and the screens' snap clocks (dive HUD, result shake); `--ledger-shots` tour | `test_scenes_smoke` |

Mutation-checked (27 mutants: range ends, the known split, pace rounding and start, the last-dive edges, press ghost vs total, stamp gating, the slam gates and shake, brief timing and enable, `known` at pickup, hatch bounds and coverage, the question-mark placement, bell order, tube size). Two survivors got tests (the last-dive warning edge, hatching to the end of its span); two more are equivalent (`crossed or won` and `before <= quota`: crossing the quota always ends the level, so a level can never confirm from at or above it). An idle snap overriding the gold was found by looking at the stills, then pinned by `test_an_idle_snap_never_overrides_the_banked_gold`.

## Where things live

| Rule | Code |
| :--- | :--- |
| Turn order | `TurnMachine` (steps 2-5) + `TurnResolver.begin_turn` (step 1) |
| Card formulas | `src/core/cards/*Card.gd` |
| Movement, coral, vents | `WalkPlan` + `TurnResolver.walk / resolve_tiles` |
| Backpack | `TurnResolver.backpack_slots_used / backpack_has_room` |
| Salvage Press (Bank / Melt), melt trays | `Workbench`, `MeltTray`, `RunLoop.confirm_workbench` |
| Ledger gauge, slam, level brief | `LedgerModel`, `LedgerSnap`, `LevelBrief` (presenters), `LedgerPainter`, `BriefOverlay` |
| Press and end screens | `WorkbenchModel`, `ResultModel`, `GameSession.bank_relic / melt_relic / pick_melt / confirm_workbench / retry_level` |
| Level win / loss | `RunLoop._phase_after_dive` |
| Preview focus, cancel, chips, floaters, air warning | `TurnPlanner`, `PreviewSummary`, `TurnFloaters`, `TurnaroundWarning` |
| Depth ramp, quota cap | `LevelConfig`, `ChunkAssembler` |
| Tile silhouettes, numerals, pips | `TileBadges` (presenter), `BadgePainter` / `TilePainter` (draw) |
| Brass, parchment, number face, contrast pairs | `UiKit` |
| Flush slots, chunk generation | `ConveyorState`, `ChunkTemplate` / `ChunkLibrary` / `ChunkAssembler` |
| Mini-forks, lane choice, display rows | `TrenchGraph` (+ `TurnResolver.choose_lane`, `TurnMachine`) |
| Tutorial belt, level and flag | `TutorialLevel`, `RunState.starting_belt`, `TutorialCoach`, `TutorialProgress` |
| Calls the rules left open | `docs/trench-conveyor-gdd.md` section 6 |

## Intentional gaps

- Special treasures that award a Battery (named in the rules, none defined).
- Multi-level campaign sequencing (a finished level starts a new level on the next seed).
- Quota and dive count are set by the balance pass (below) but remain tunable constants. The chunk pool is twelve of the 12-15 planned; trench mutators are deferred.
- Gadget catalogue, rarity split, hand limit of 3, one gadget per turn, and the three Suit Module effects are carried over, not specified by the locked rules.
- Web export and demo screenshots were not regenerated as part of the realignment.
- Tutorial: four scripted lessons; the numbers (trench, quota, 3 dives) are placeholders, and input locking on steps 1 and 3 is a choice beyond the brief.
