# Trench Shift

Single-player turn-based push-your-luck roguelike (Godot **4.7.2**). Working title; project codename **No Oxigen Included**.

Design locked in the GDD: **no Rival AI**, **no Brittle Coral**. Core loop = 3 dives, 25 O2, 5-slot action conveyor, Ocean Currents, Mini-Forks, gadgets, submarine upgrades.

## Do I need to download Godot?

**Yes, to run or test the game locally.**

| You want to… | Download |
| :--- | :--- |
| Play / open the project | [Godot 4.7.2](https://godotengine.org/download) (Standard build) |
| Run unit tests from the terminal | Same Godot binary (`--headless` is enough; editor optional) |
| Only read docs / this README | Nothing |

You do **not** need Visual Studio, Xcode, or a separate language runtime for GDScript. Export templates are only needed later when packaging Web/Android/Desktop builds.

### First local setup

1. Install **Godot 4.7.2** and open this folder (`project.godot`).  
2. GUT **9.7.1** is already vendored under `addons/gut/` — enable the plugin if prompted.  
3. Run tests:

```bash
./scripts/run_tests.sh
```

The script wraps GUT and also fails on script parse errors or ignored test files (GUT itself exits 0 in those cases).

## TDD workflow

See **[docs/tdd-implementation-overview.md](docs/tdd-implementation-overview.md)**.

Short version: write a failing GUT test in `tests/unit/` → implement the smallest change in `src/core/` → refactor → commit. UI comes after the rule is green.

## Status

**Waves A–D complete** (full core rules: conveyor, oxygen, movement, environment, forks, all five cards at Level I and II, Ruin Stack, shop, Passive Gear, quotas, seeded generator, eight gadgets, turn state machine with `simulate_action()` preview): 286 GUT tests green under Godot **4.7.2** + GUT **9.7.1**.

```bash
export PATH="$HOME/.local/bin:$PATH"   # if godot installed there
./scripts/run_tests.sh
```

Next: **Wave E** (portrait UI on top of the tested core).
