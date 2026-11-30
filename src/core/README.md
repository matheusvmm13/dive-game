# Core (pure GDScript)

Zero `Node` dependencies. All game rules live here so GUT can unit-test them headlessly.

| File | Responsibility |
| :--- | :--- |
| `ConveyorState.gd` | 5-slot array, shift / recycle / clutch / reverse, battery tokens |
| `TrenchGraph.gd` | Depth rows, Mini-Forks, collapse, pathfinding clamps |
| `TurnResolver.gd` | Phases 0–5 + `simulate_action()` for Tap-to-Preview |
| `ActionCards.gd` | Propellers / Salvage / Rebreather / Sonar / Tow Cable L1–L2 |
| `Gadgets.gd` | 8 one-shot gadgets |
| `Economy.gd` | Treasures, quotas, submarine shop / passive gear |

**Rule:** no production logic in `src/ui/` without a failing test in `tests/unit/` first.
