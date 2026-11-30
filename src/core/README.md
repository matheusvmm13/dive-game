# Core (pure GDScript)

Zero `Node` dependencies. Game rules live here so GUT can unit-test them headlessly.

**Rule:** no production logic in `src/ui/` without a failing test in `tests/unit/` first.

## Present (Wave A)

| File | Responsibility |
| :--- | :--- |
| `ConveyorState.gd` | 5-slot conveyor, play/recycle shifts, battery tokens |
| `TurnResolver.gd` | Dive O2 drain, extract-before-drain, Rebreather cycle math |

## Planned (later waves)

| File | Responsibility |
| :--- | :--- |
| `TrenchGraph.gd` | Depth rows, Mini-Forks, collapse, pathfinding clamps |
| `ActionCards.gd` | Propellers / Salvage / Rebreather / Sonar / Tow Cable L1–L2 |
| `Gadgets.gd` | 8 one-shot gadgets |
| `Economy.gd` | Treasures, quotas, submarine shop / passive gear |
