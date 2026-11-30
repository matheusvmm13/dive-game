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

1. **Unit (most of the effort):** conveyor and flush, drain, backpack, card formulas, coral / vent / current movement, collapse, gadgets, Reward Draft.  
2. **Integration:** a scripted level (surface, draft, blackout, Ruin Stack recovery, win) through `TurnMachine`, and the demo bot playing whole levels through the UI session.  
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

## Where things live

| Rule | Code |
| :--- | :--- |
| Turn order | `TurnMachine` (steps 2-5) + `TurnResolver.begin_turn` (step 1) |
| Card formulas | `src/core/cards/*Card.gd` |
| Movement, coral, vents | `WalkPlan` + `TurnResolver.walk / resolve_tiles` |
| Backpack | `TurnResolver.backpack_slots_used / backpack_has_room` |
| Reward Draft | `RewardDraft` (bands), `RunLoop.choose_reward` |
| Level win / loss | `RunLoop._phase_after_dive` |
| Tutorial belt, level and flag | `TutorialLevel`, `RunState.starting_belt`, `TutorialCoach`, `TutorialProgress` |
| Calls the rules left open | `docs/trench-conveyor-gdd.md` section 6 |

## Intentional gaps

- Special treasures that award a Battery (named in the rules, none defined).
- Multi-level campaign sequencing (a finished level starts a new level on the next seed).
- Quota, dive count, generator size and counts are placeholders.
- Gadget catalogue, rarity split, hand limit of 3, one gadget per turn, and the three Suit Module effects are carried over, not specified by the locked rules.
- Web export and demo screenshots were not regenerated as part of the realignment.
- Tutorial: one scripted level only; the numbers (trench, quota, 3 dives) are placeholders, and input locking on steps 1 and 3 is a choice beyond the brief.
