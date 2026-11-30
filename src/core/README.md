# Core (pure GDScript)

Zero `Node` dependencies. Game rules live here so GUT can unit-test them headlessly.

**Rule:** no production logic in `src/ui/` without a failing test in `tests/unit/` first.

## Present (Waves A–D)

| File | Responsibility |
| :--- | :--- |
| `ConveyorState.gd` | 5-slot conveyor, play/recycle shifts, battery tokens |
| `TurnResolver.gd` | One dive: state, O2 drain, extraction, Phase 3 environment, lane choice, gear effects; card-play facades and the services `cards/` use |
| `ActionCards.gd` | Stateless card math with Level I / II (Propellers, Tow, Salvage, Rebreather, Sonar) |
| `cards/*Card.gd` | One class per card play (`static play(dive, ...)`): Propellers, TowCable, Salvage, Rebreather, Sonar |
| `TrenchGenerator.gd` | Seeded Dive 1 trench: 24 rows, 21 treasures, hazards, 2 forks |
| `TrenchGraph.gd` | Segments (rows + forks), route by lane choice, TrenchEnd, collapse, Ruin Stack deposit |
| `TrenchTile.gd` | One row: current, vent, treasures, Ruin Stack, Empty Sand |
| `ForkBlock.gd` | Two parallel lanes (left/right) |
| `Treasure.gd` | Tier-derived weight and O2 penalty, point ranges |
| `RunState.gd` | Per-run data: banked points, dive counter, card levels, gear |
| `RunLoop.gd` | 3-dive lifecycle: bank / drop loot, collapse between dives, final tier |
| `Shop.gd` | Intermission rules: card upgrades, gear purchase and offers |
| `PassiveGear.gd` | Gear ids, prices, constants |
| `Quota.gd` | 45 / 65 / 85 tiers |
| `Gadgets.gd`, `GadgetTarget.gd` | The 8 gadget effects and what they act on |
| `GadgetHand.gd`, `GadgetDeck.gd` | 3-gadget hand with draw offers; seeded deck fed by Sonar and caches |
| `TurnAction.gd`, `TurnMachine.gd`, `TurnReport.gd` | One turn as data, the Phase 0-5 machine (Submarine Lock) with `simulate` / `execute`, and its result |
| `DiveClone.gd` | Independent copy of a dive, used to preview turns |
| `Direction.gd` | `DOWN = 1`, `UP = -1` |

## Planned

Nothing in the core. Next is `src/ui/` (Wave E), which only calls `TurnMachine.simulate()` / `execute()` and reads `TurnReport`.
