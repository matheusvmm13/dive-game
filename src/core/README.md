# Core (pure GDScript)

Zero `Node` dependencies. Game rules live here so GUT can unit-test them headlessly. The rules are the locked ones in `docs/core-rules-mvp-constraints.md`.

**Rule:** tests are welcome for core logic. There is no TDD requirement, and existing tests stay green (see [GATES.md](../../docs/GATES.md)).

| File | Responsibility |
| :--- | :--- |
| `Treasure.gd` | 1-5 dot treasure, locked point ranges, per-dive weightless / oxygen-free flags |
| `TrenchTile.gd` | One tile: mystery, empty sand, current, brittle coral, vent, Abyssal Ruin Stack |
| `TrenchGraph.gd` | The trench: plain tiles plus optional two-lane mini-forks (teaching levels only), the walking route, lane choice, display rows, collapse with fork unwrapping, bottom-tile Ruin Stack deposit |
| `ChunkTemplate.gd`, `ChunkLibrary.gd`, `ChunkAssembler.gd` | Hand-authored chunk data, the twelve-chunk pool, and the seeded stitch: 10 tiles (A+B), 14 (A+B+trimmed C) or the full 18 (A 4 + B 6 + C 6 + D 2) |
| `TrenchGenerator.gd` | Thin facade: `generate(seed, length)` calls the chunk assembler |
| `ConveyorState.gd` | 5-slot conveyor, play shifts, soft-cycle flush of Slots 3-5 (only Slot 5 earns a power_cell), power_cell tokens (max 3) |
| `TurnResolver.gd` | One dive: drain at turn start, blackout, backpack, walking, tile triggers, gadget use |
| `WalkPlan.gd` | Pure walk planning (coral smash cost, vents entered, surfacing) shared by previews and real walks |
| `cards/*Card.gd` | One class per card (`check` / `play`): Propellers, TowCable, Salvage, Rebreather, Sonar |
| `TurnAction.gd`, `TurnMachine.gd`, `TurnReport.gd` | One turn as data, the step 2-5 machine with `simulate` / `execute`, and its result |
| `DiveClone.gd` | Independent copy of a dive, used to preview turns |
| `Gadgets.gd`, `GadgetTarget.gd` | The 8 gadget effects (Common / Rare lists) and what they act on |
| `GadgetHand.gd`, `GadgetDeck.gd` | 3-gadget hand with keep offers; seeded gadget luck and melt-tray sampling |
| `LevelConfig.gd` | X dives (2-4, cycling 3, 4, 2 by level index), trench depth (10, 14, then 18) and the quota (`12 x dives - 4`, capped by depth) |
| `RunState.gd`, `SuitModules.gd` | Archive Points, card levels, suit stats, passive modules |
| `RewardCard.gd`, `MeltTray.gd` | The options a melted relic offers (3 Commons for 1-2 dots, 3 better for 3-5) and applying a pick |
| `Workbench.gd` | The Salvage Press: Bank or Melt for every surfaced relic, live point preview, confirm |
| `RunLoop.gd` | One level: dives, the workbench phase after a safe surface, collapse, blackout stack, win / loss |
| `TutorialCampaign.gd` | The four scripted teaching levels: trench, config, first belt |
| `TutorialLevel.gd` | The scripted first level: trench, 3 dives, quota, three-card first belt |
| `CollapsePlan.gd` | Where each tile went when the trench collapsed (for animation) |
| `Direction.gd` | `DOWN = 1`, `UP = -1` |

## Used by

`src/ui` only calls `TurnMachine.simulate()` / `execute()` and reads `TurnReport`; see `src/ui/presenters`.
