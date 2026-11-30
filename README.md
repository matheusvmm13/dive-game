# Trench Shift

Single-player turn-based push-your-luck roguelike (Godot 4.x). Working title; project codename **No Oxigen Included**.

Design locked in the GDD: **no Rival AI**, **no Brittle Coral**. Core loop = 3 dives, 25 O2, 5-slot action conveyor, Ocean Currents, Mini-Forks, gadgets, submarine upgrades.

## Do I need to download Godot?

**Yes, to run or test the game locally.**

| You want to… | Download |
| :--- | :--- |
| Play / open the project | [Godot 4.3+ editor](https://godotengine.org/download) (Standard build) |
| Run unit tests from the terminal | Same Godot binary (`--headless` is enough; editor optional) |
| Only read docs / this README | Nothing |

You do **not** need Visual Studio, Xcode, or a separate language runtime for GDScript. Export templates are only needed later when packaging Web/Android/Desktop builds.

### First local setup

1. Install Godot 4.3+ and open this folder (`project.godot`).  
2. Install [GUT](https://github.com/bitwes/Gut) into `addons/gut/` (Asset Library inside Godot, or clone the repo). Enable the plugin.  
3. Run tests:

```bash
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit
```

## TDD workflow

See **[docs/tdd-implementation-overview.md](docs/tdd-implementation-overview.md)**.

Short version: write a failing GUT test in `tests/unit/` → implement the smallest change in `src/core/` → refactor → commit. UI comes after the rule is green.

## Status

**Wave A complete** (conveyor + O2 math): `ConveyorState.gd`, `TurnResolver.gd` oxygen helpers, 10 GUT tests green under Godot **4.3** + GUT **9.2.1**.

```bash
export PATH="$HOME/.local/bin:$PATH"   # if godot installed there
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit
```

Next: **Wave B** (Propellers / Tow movement, Currents, Vents, Mini-Forks).
