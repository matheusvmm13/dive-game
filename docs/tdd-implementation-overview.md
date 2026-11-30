# Trench Shift — TDD Implementation Overview

> Spec source: Project GDD `trench-conveyor-gdd.md` (No Rival AI, No Brittle Coral).  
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

UI scenes (`src/ui/`) only wrap already-tested `src/core/` APIs. Preview highlights call the same `TurnResolver.simulate_action()` the real turn uses.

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

1. **Unit (90% of effort Weeks 1–2):** conveyor math, movement clamps, O2 drain, currents, collapse, gadgets, shop costs.  
2. **Integration:** one full dive extract / blackout / intermission via `TurnResolver` only (still no UI).  
3. **Manual / playtest:** portrait tap flow, juice, balance (Weeks 3–4) — not a substitute for unit tests.

## Vertical slice order (maps to GDD §6)

### Wave A — Conveyor & oxygen math (Week 1 start) ✅

| Order | Behavior under test | Status |
| :---: | :--- | :--- |
| A1 | Default conveyor order at dive start | ✅ |
| A2 | Play Slot `k` → card to Slot 1; left cards shift +1 | ✅ (+ mid-slot 3) |
| A3 | Recycle Slot 2–5 → +1 ⚡; illegal Slot 1 / Depth 0 | ✅ |
| A4 | `S = SlotIndex + BatteriesSpent` (cap spend 2, max S 7) | ✅ |
| A5 | `TurnO2Drain = 1 + Σ o2_penalty`; Phase 4 applies drain | ✅ |
| A6 | Extract at Depth 0 before Phase 4 drain | ✅ |
| A7 | Rebreather anti-stall: net O2 per cycle ≤ 0 | ✅ |

**Impl:** `src/core/ConveyorState.gd`, `src/core/TurnResolver.gd`. **Runner:** Godot **4.7.2** + GUT **9.7.1**.

### Wave B — Movement & environment (Week 1–2) ✅

| Order | Behavior under test | Status |
| :---: | :--- | :--- |
| B1 | Propellers L1 `MoveSpaces = max(0, S - W)` (GDD table, via resolver too) | ✅ |
| B2 | Tow Cable ignores weight; ascend `ceil(S/2)` | ✅ |
| B3 | TrenchEnd clamp; no negative depth; reaching Depth 0 extracts | ✅ |
| B4 | Ocean Current: 1–2 tiles, ignores weight, no chaining, stops at TrenchEnd, extracts at sub | ✅ |
| B5 | Thermal Vent +2 O2 (cap 25), +1 TempWeight next turn only, then dormant; reactivates next dive | ✅ |
| B6 | Mini-Fork: lane choice (locked once inside), independent lane collapse, shortcut, unwrap/prune | ✅ |
| B7 | Zero-move Propellers legal, conveyor still shifts | ✅ (passed on first run: locks existing behavior) |

**Impl:** `ActionCards`, `Direction`, `TrenchTile`, `ForkBlock`, `TrenchGraph`, and movement/Phase 3/lane methods on `TurnResolver`. **Tooling:** `scripts/run_tests.sh` fails on parse errors and ignored scripts (GUT exits 0 on both).

**Rules settled while building Wave B** (GDD was silent or ambiguous):
- Depth is the 1-based index along the route the player takes, so a collapsed shortcut lane is genuinely shorter.
- A lane can only be chosen while the player is above the fork's first row; that keeps depth stable above the player.
- Collapse removes only plain Empty Sand. Tiles carrying a vent (GDD) or a current (interpretation: it is terrain, not Empty Sand) stay.
- Phase 3 applies the feature of the tile the action ended on; a current push that lands on a vent does not trigger it.
- Level II card variants are not built yet (they arrive with the Wave C upgrades).

### Wave C — Economy & 3-dive loop (Week 2) ✅

| Order | Behavior under test | Status |
| :---: | :--- | :--- |
| C0 | `Treasure` type (tier weight / O2 penalty, point ranges) replaces untyped dictionaries | ✅ |
| C1 | Salvage grab / drop, Dot Tier limits `min(4, S)` | ✅ |
| C2 | Extract banks points; blackout feeds the face-up Ruin Stack (max 3 per tile, overflow adjacent); collapse after dives 1–2 only | ✅ |
| C3 | Shop: upgrade costs 8 / 12 / 16, max 3 cards, open only between dives | ✅ |
| C3b | Level II: Twin Turbines, Power Winch (+ Quick-Hook), Hydraulic Claw (+ Hot-Swap) | ✅ |
| C4 | Passive Gear (5): prices, 3 seeded offers, all five effects | ✅ |
| C5 | Quota tiers 45 / 65 / 85 and a scripted 3-dive run through real plays | ✅ |

**Impl:** `Treasure`, `RunState`, `RunLoop`, `Shop`, `PassiveGear`, `Quota`; `ActionCards` gained level parameters; `TurnResolver` gained Salvage, Level II behavior and gear effects. `RunLoop` owns the dive lifecycle so `TurnResolver` stays per-dive.

**Rules settled while building Wave C** (GDD silent or ambiguous):
- Ruin Stack tiles are appended *below* the last row (TrenchEnd), so a stack never shares a tile with a mystery treasure. A second blackout merges into the existing stack and re-sorts it.
- Hot-Swap is a one-for-one exchange on the current tile; it drops first so a swap on a one-treasure stack keeps it a stack.
- A tile accepts a drop when it holds no treasure, or when it is a Ruin Stack with room (cap 3).
- Current Cut (Propellers II, S >= 4) ignores any push; Power Winch ignores only down-currents. Both last until the next Phase 3.
- Quick-Hook requires Level II and S >= 4; choosing Grab with nothing underfoot is illegal.
- Gear: Titanium Fins reduce weight for Propellers only; Capacitor Harness tops batteries up to 2 (never reduces); Salvage Magnet frees the first grab per dive (Salvage and Quick-Hook count).
- The shop is open after dives 1 and 2, closed mid-dive and after dive 3. Gear offers take the RNG from the caller so runs can be seeded.

**Not built yet** (flagged, not forgotten):
- Salvage extras: Reach Claw, the S >= 5 bonuses (second item / +1 battery / ignore drain).
- Rebreather and Sonar card plays (only the Rebreather cycle math exists). Upgrading them flips the level but has no effect yet.
- Trench generator (24 rows, 21 treasures, zones, vent/current placement): no wave in this plan covers it yet.

### Wave C2 — Gap closure before gadgets ✅

| Order | Behavior under test | Status |
| :---: | :--- | :--- |
| C2.1 | Refactor: Propellers / Tow Cable / Salvage plays extracted to `src/core/cards/`; `TurnResolver` keeps facades (suite unchanged) | ✅ |
| C2.2 | Rebreather L1 + L2: O2 = S capped at MaxO2, overcharge to batteries (cap 1 / 2), Scrubber (one turn, min drain 1), Vent Purge; GDD net-O2 table end to end | ✅ |
| C2.3 | Sonar L1 + L2: scan counts, range, default and tap-selected targets, persistent reveal, `tiles_revealed` and `gadgets_drawn` signals, +1 battery at S >= 5, Conveyor Nudge | ✅ |
| C2.4 | Seeded trench generator: 24 rows, 4 zones, 21 treasures (6/6/5/4), 7 currents, 3 vents, 2 forks, risky-lane loot / cache / down-current | ✅ |

**Impl:** `src/core/cards/{Propellers,TowCable,Salvage,Rebreather,Sonar}Card.gd`, `TrenchGenerator.gd`; `ActionCards` gained Rebreather and Sonar math; `TrenchGraph.all_tiles()`, `TrenchTile.revealed` / `has_gadget_cache`, `ConveyorState.swap_adjacent`. Each card class is a static `play(dive, ...)`; `TurnResolver` exposes a small service surface to them (`card_strength`, `commit_card`, `move`, `pick_up`, ...).

**Rules settled while building Wave C2** (GDD silent or ambiguous):
- Generator: the left (Safe) lane is the main-route row itself; the right (Risky) lane is extra tiles, so risky loot sits on top of the 21 base treasures. Every risky tile holds a zone-tier treasure and 1–2 of them are upgraded by one tier.
- Each tier's treasures go on distinct rows of its band (so tiers 3 and 4 leave 1 and 2 rows bare). Single-file hazards avoid depth 1 and 24; zone 2's vent is single-file, zone 3's vent is in fork 2's safe lane, zone 4 holds a vent, a ↓2 and a ↑2 on distinct rows. One terrain feature per tile; a feature may overlay a treasure.
- The Gadget Cache is a tile flag only; picking it up belongs to the gadget wave. A cache tile does not collapse away.
- Rebreather overcharge measures overflow against MaxO2 (29 with the Aux O2 Tank), not a literal 25. The Scrubber reduction lasts for one drain.
- Sonar range: a tile is in range when its depth is <= player depth + 2S (Level I). Default targets are the nearest unrevealed treasure tiles below the player; tap-selected targets may be anywhere in range. Scanning fewer than S tiles, even none, is legal. Tiles in the lane you did not choose are scannable, at the depth they would have along their own lane.
- Gadget draws are only announced (`gadgets_drawn(draw, keep)`); the keep choice and the 3-gadget hand limit belong to Wave D. `nudge_slot = n` swaps slots n and n + 1 after the shift.

**Still open** (flagged):
- Salvage Reach Claw and the S >= 5 / S >= 6 bonuses are deferred. The GDD's MVP list says "all 5 Action Cards (Level I & II)", which arguably includes them, so a small follow-up wave should close this before the slice ships.
- Phase 0 "Submarine Lock" (at Depth 0 the player must play Propellers) is not enforced anywhere, so Rebreather or Sonar can be played at the submarine. It needs the full turn state machine.

### Wave D — Gadgets & preview parity (Week 3) ✅

| Order | Behavior under test | Status |
| :---: | :--- | :--- |
| D0 | Salvage finished: Reach Claw (adjacent row / parallel fork tile), second item, S5 and S6–7 bonuses, drain exemption | ✅ |
| D1a | Gadget hand: limit 3, draw offers, keep up to K, discard on overflow; seeded `GadgetDeck` fed by Sonar and caches | ✅ |
| D1b | All 8 gadgets with exact one-shot effects; max 1 per turn; O2-cost rule; burned on use | ✅ |
| D1c | Gadget Cache pickup in Phase 3 (draw 1, keep 1, once) | ✅ |
| D2 | Turn state machine Phases 0–5 (`TurnAction` → `TurnMachine` → `TurnReport`) with the Submarine Lock; atomic turns | ✅ |
| D3 | `simulate_action()` == `execute_turn()` (range, current, O2, draws, state); previews never mutate or consume RNG | ✅ |

**Impl:** `Gadgets`, `GadgetTarget`, `GadgetHand`, `GadgetDeck`, `TurnAction`, `TurnReport`, `TurnMachine`; `clone()` on the dive and everything it holds; `TrenchGraph.flat_tiles()` / `adjacent_tiles()` / `depth_of()`; per-dive treasure effects are flags on `Treasure`. `SalvageCard` now takes a Reach Claw source and a second-item source.

**How parity is guaranteed:** `simulate_action(action)` runs the turn machine on a full clone of the dive; `execute_turn(action)` first proves the action on a clone (so a refused turn, including its gadget, leaves the real dive untouched) and then runs the same machine on the real dive. Actions name targets by index (tiles via `flat_tiles()`, treasures by position in `carried`) so one action works on either. Tests: scripted scenarios, a no-RNG-consumed check, and a seeded fuzz of random turns on generated trenches.

**Rules settled while building Wave D** (GDD silent or ambiguous):
- Adjacent = one row above or below along the route, plus the parallel tile of the other lane inside a fork; the submarine touches row 1. Depth ranges (Hydro-Anchor 4, Grapple 2, Sonar) use each tile's depth along its own lane.
- Salvage bonuses apply only when something was grabbed. Level I's second item (exactly S5) must come from the Ruin Stack underfoot and replaces the battery; Level II (S5+) may take the second item from the current or an adjacent tile and always gets the battery. Hot-Swap through Reach Claw exchanges on the tile grabbed from, and cannot combine with a second item. The S6–7 drain exemption lasts for the turn the loot was taken.
- Submarine Lock: at Depth 0 the only legal turn is Propellers down at least one row (a gadget may precede it); nothing else, including recycle, is allowed. The lock belongs to `execute_turn`; the low-level `play_*` calls stay unrestricted.
- A turn is one optional gadget plus one required card play or recycle. An extraction (by card or current) or a blackout skips the remaining phases; Phase 5 only runs when the dive continues.
- Conveyor Clutch refuses slot 5 (nothing to slide). Ballast Balloon and Hydro-Anchor effects last until the next dive starts. Thermal Siphon neither wakes the vent nor adds TempWeight. Magnetic Grapple can take the top treasure of a Ruin Stack and counts as a Salvage Magnet grab. Emergency Overclock needs more than 2 O2 left.
- A Gadget Cache is collected when a turn ends on it, once. Draws become queued offers; keeping fewer than K (even none) is allowed, and a full hand must discard to keep more. The deck draws with replacement from the eight gadgets, seeded per run.

**Open after Wave D:** nothing from the GDD's core loop. Events that "occasionally bundle" gadgets do not exist in the MVP. Wave E (UI) is next.

### Wave E — UI / art (Week 4) ✅

| Order | What | Status |
| :---: | :--- | :--- |
| E0 | Refactor: `DiveClone.of()` and `TurnMachine.simulate()/execute()` replace the clone and turn methods on `TurnResolver` | ✅ |
| E1 | Scene-free presenters under `src/ui/presenters/`, all unit-tested: `DepthPalette`, `PreviewHighlights`, `O2BarModel`, `OxygenAlert`, `TrenchLayout`, `TurnPlanner`, `GameSession`, `HudModel`, `ShopModel`, `FeedbackCues`, `DisplayNames`, `HintText`, `OfferModel`, `TapRouter` (+ `UiMetrics` geometry) | ✅ |
| E2 | Thin scenes: `Main`, `GameScreen`, `ShopScreen`, `ResultScreen`, `OfferOverlay`, `Feedback`, plus small painters (`HudPainter`, `TrenchPainter`, `TrayPainter`, `ConveyorPainter`, `UiKit`) and synthesised SFX (`SfxBank`) | ✅ |
| E3 | End-to-end: scene smoke tests that drive the real nodes, and `DemoBot` completing three dives on every tested seed through the same tap-level API | ✅ |
| E4 | Run in the editor: real-window screenshots, real mouse clicks via `xdotool`, a 62 s recording of a full run | ✅ |
| E5 | Web export (single-threaded, Compatibility renderer) played to the result screen in Chrome | ✅ |

**Architecture.** `src/core` knows nothing about the screen. `TurnPlanner` models Tap-to-Preview / Tap-to-Confirm: every highlight and the oxygen preview is `TurnMachine.simulate()`, every commit is `TurnMachine.execute()`, so the screen cannot disagree with the rules. `TapRouter` decides what each tap means; scenes only find out *where* a tap landed (via `UiMetrics`) and draw what the models return. Evidence: the diving screen shows cyan/amber/red tile highlights, a ghost arrow for current pushes, the split oxygen bar (`25 -> 24 O2`), the lifted card with its strength badge, shift chevrons, recycle tabs, a CONFIRM banner, and a depth-shifted palette (GDD §5).

**Bugs found only by running it** (each now has a regression test):
- A preview went stale when something other than a tap changed the planner. `TurnPlanner` now emits `changed`, and persists across restarts via `bind()`.
- Screens built in code had size (0, 0), so real clicks never landed (scene tests had called `_gui_input` directly). Fixed with `set_anchors_and_offsets_preset`; tests assert every screen fills the canvas and that the topmost input control for each tap target is the intended screen.
- Tweening an array element by property path is invalid in Godot; replaced with `tween_method`.
- Star, bolt and arrow glyphs rendered as boxes in the Web build (no system fonts). UI code is ASCII-only, icons are drawn shapes, and a guard test enforces it.

**Rules settled while building Wave E** (GDD silent or ambiguous):
- Propellers and Tow Cable are "targeted": tap a highlighted tile. Other cards confirm by tapping the card again or the CONFIRM banner; tapping a targeted card again, or empty water, cancels.
- Fork lanes: tap a tile in the lane you want (the other lane's tile at that depth is a separate target). Once the diver is inside a fork the other lane is no longer offered.
- Salvage exposes Grab and Drop 1-3 (dirtiest loot first) on the mode button; Tow Cable's Quick-Hook cycles on the same button.
- An armed gadget's target is a tapped conveyor slot, trench tile or loot bubble; the conveyor shows the post-gadget order while it is armed. Battery spend buttons are +1/+2 toggles clamped to 0-2 regardless of the wallet, so batteries a gadget grants can be spent the same turn.
- The oxygen preview for a targeted card is the hovered destination, else the nearest one. The view keeps the diver in the upper third and shows 16 rows.
- Palette blends smoothly between zone centres (depth 3, 9, 15, 21). Juice follows the GDD timings (conveyor 180 ms cubic ease-out, 110 ms per tile, 40 ms grab hitstop, 350 ms blackout dim); haptics use `Input.vibrate_handheld` with a per-cue length table.
- Placeholder audio is synthesised in code. The ambient chiptune bed and its low-pass filter are not built (no music assets); the heartbeat does loop while oxygen is critical.
- A new launch uses a time-based seed (`--seed=N` overrides); "NEW RUN" moves to the next seed.

**Not in the UI yet** (core supports them, flagged): Salvage Hot-Swap, Reach Claw and the second item; manual Sonar tile selection and Conveyor Nudge; wallet-aware dimming of the battery buttons; a "too far" message when a tap cannot reach the submarine; real sprite art; testing on an actual phone (only desktop Chrome and a desktop window were exercised).

**Observation for balance:** the demo bot, playing cautiously, extracts on most dives but rarely reaches Bronze (the quota counts points left after purchases), so a human is expected to dive deeper than the bot's cap of 6/10/14 rows; worth a playtest pass against the GDD's 56-68 point target.

## Example first RED test (GUT)

```gdscript
# tests/unit/test_conveyor_state.gd
extends GutTest

func test_default_dive_start_order():
    var c = ConveyorState.new()
    c.reset_to_dive_default()
    assert_eq(c.slot_names(), [
        "TowCable", "Rebreather", "Salvage", "Sonar", "Propellers"
    ])
```

Run headless → fails (class missing) → implement `ConveyorState.gd` → green → commit → next test.

## Explicit non-goals (locked preferences)

- No Rival AI / leapfrog / Decoy Buoy (ever).  
- No Brittle Coral tiles, smash costs, or coral gadgets/gear.

## Suggested commit cadence

One commit per green behavior (`test: …` then `feat: …`, or a single commit that includes the test + minimal code). Never push production logic without its test in the same change set.
