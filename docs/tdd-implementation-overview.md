# Trench Shift — TDD Implementation Overview

> Spec source: Project GDD `trench-conveyor-gdd.md` (No Rival AI, No Brittle Coral).  
> Engine: Godot 4.x + GUT. Core rules stay Node-free for headless tests.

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
| Run unit tests (headless) | **Yes** — Godot 4.x binary (CLI / headless is enough) |
| Play / greybox in editor | **Yes** — Godot 4.x editor |
| Read this plan / edit docs | No |
| CI on GitHub Actions | Godot installed by the workflow (you still download locally for day-to-day) |

Download: [Godot 4.3+ Standard](https://godotengine.org/download) (or Steam). No separate compiler. Optional: export templates later for Web/Android builds (Week 4).

## Repo layout

```text
trench-shift/
├── project.godot
├── src/core/          # Pure GDScript — TDD here first
├── src/ui/            # Scenes, input, juice — after core is green
├── tests/unit/        # GUT scripts (test_*.gd)
├── addons/gut/        # Vendor GUT after first local install
└── docs/              # This plan + GDD snapshot
```

## Test pyramid for this game

1. **Unit (90% of effort Weeks 1–2):** conveyor math, movement clamps, O2 drain, currents, collapse, gadgets, shop costs.  
2. **Integration:** one full dive extract / blackout / intermission via `TurnResolver` only (still no UI).  
3. **Manual / playtest:** portrait tap flow, juice, balance (Weeks 3–4) — not a substitute for unit tests.

## Vertical slice order (maps to GDD §6)

### Wave A — Conveyor & oxygen math (Week 1 start)

| Order | Behavior under test | First assertion idea |
| :---: | :--- | :--- |
| A1 | Default conveyor order at dive start | Slots = `[Tow, Rebreather, Salvage, Sonar, Propellers]` |
| A2 | Play Slot `k` → card to Slot 1; left cards shift +1 | After play Slot 5 Propellers, Slot 1 is Propellers |
| A3 | Recycle Slot 2–5 → +1 ⚡, no effect; illegal Slot 1 / Depth 0 | Battery 0→1; Depth 0 recycle rejected |
| A4 | `S = SlotIndex + BatteriesSpent` (cap spend 2, max S 7) | Slot 5 + 2⚡ → S=7 |
| A5 | `TurnO2Drain = 1 + Σ o2_penalty`; Phase 4 applies drain | Carry Tier2+Tier3 → drain 4 |
| A6 | Extract at Depth 0 before Phase 4 drain | Arrive with 1 O2 carrying drain 5 → safe extract |
| A7 | Rebreather anti-stall: net O2 per cycle ≤ 0 | Documented proof as parameterized tests |

### Wave B — Movement & environment (Week 1–2)

| Order | Behavior under test | First assertion idea |
| :---: | :--- | :--- |
| B1 | Propellers L1 `MoveSpaces = max(0, S - W)` | S=5, W=2 → 3 tiles |
| B2 | Tow Cable ignores weight; ascend `ceil(S/2)` | S=5, W=4 → 3 up |
| B3 | TrenchEnd clamp; no negative depth | Cannot step past last open tile |
| B4 | Ocean Current: +1/+2, ignore weight, once/turn, stop at TrenchEnd | Land on ↑1 → depth -1 free |
| B5 | Thermal Vent +2 O2, +1 TempWeight next turn, then dormant | Second land same dive does nothing |
| B6 | Mini-Fork: choose lane; independent collapse | Empty Sand vanishes; shortcut / prune rules |
| B7 | Zero-move Propellers still legal (conveyor shifts) | MoveSpaces 0 → card still to Slot 1 |

### Wave C — Economy & 3-dive loop (Week 2)

| Order | Behavior under test | Notes |
| :---: | :--- | :--- |
| C1 | Salvage / Drop Dot Tier limits by S | Table from GDD §2 |
| C2 | Blackout → face-up Abyssal Ruin Stack | Banked points safe |
| C3 | Intermission upgrade costs 8 / 12 / 16; max 3 L2 cards | Cap enforced |
| C4 | Passive gear pool (5 items) | Effects match GDD table |
| C5 | Quota win/lose after Dive 3 | 45 / 65 / 85 tiers |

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
