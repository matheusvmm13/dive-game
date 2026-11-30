# Core (pure GDScript)

Zero `Node` dependencies. Game rules live here so GUT can unit-test them headlessly.

**Rule:** no production logic in `src/ui/` without a failing test in `tests/unit/` first.

## Present (Waves A–B)

| File | Responsibility |
| :--- | :--- |
| `ConveyorState.gd` | 5-slot conveyor, play/recycle shifts, battery tokens |
| `TurnResolver.gd` | Dive state: O2 drain, extraction, Propellers/Tow plays, Phase 3 environment, lane choice |
| `ActionCards.gd` | Stateless card math (Propellers L1, Tow Cable L1) |
| `TrenchGraph.gd` | Segments (rows + forks), route by lane choice, TrenchEnd length, collapse |
| `TrenchTile.gd` | One row: current, vent, empty-sand flags |
| `ForkBlock.gd` | Two parallel lanes (left/right) |
| `Direction.gd` | `DOWN = 1`, `UP = -1` |

## Planned (later waves)

| File | Responsibility |
| :--- | :--- |
| `ActionCards.gd` (extend) | Salvage / Rebreather / Sonar and Level II variants |
| `Gadgets.gd` | 8 one-shot gadgets |
| `Economy.gd` | Treasures, quotas, submarine shop / passive gear |
