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

### Wave D — Gadgets & preview parity (Week 3)

| Order | Behavior under test | Notes |
| :---: | :--- | :--- |
| D1 | Each of 8 gadgets: exact one-shot effect | One test class per gadget |
| D2 | Max 1 gadget/turn; hand limit 3 | Excess discarded on draw |
| D3 | `simulate_action()` == real resolve for range + current + O2 | Preview never desyncs |

### Wave E — UI / art (Week 4)

No unit tests for pixels. Exit criteria: playable 9:16 export; core suite still green on every commit.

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
