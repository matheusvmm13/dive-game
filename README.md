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

**Waves A–E complete** (core rules plus a playable portrait UI with Tap-to-Preview driven by `simulate()`): 462 GUT tests green under Godot **4.7.2** + GUT **9.7.1**.

```bash
export PATH="$HOME/.local/bin:$PATH"   # if godot installed there
./scripts/run_tests.sh
```

## Run it

Needs [Godot 4.7.2](https://godotengine.org/download) (Standard build).

```bash
godot --path . res://src/ui/Main.tscn            # play (or open the project and press F5)
godot --path . res://src/ui/Main.tscn -- --seed=7        # a fixed trench
godot --path . res://src/ui/Main.tscn -- --demo --seed=7 # a scripted player plays a full run
```

Controls (mouse or touch, portrait 9:16): tap a card to preview it, then tap a highlighted tile (Propellers / Tow Cable) or the card again / CONFIRM (other cards). Tap a `R +1` tab to preview recycling, `+1` / `+2` to spend batteries, a gadget to arm it, empty water to cancel. After each dive the submarine shop opens; after dive 3 you get your quota tier.

### Web build

```bash
./scripts/export_web.sh                                   # needs the 4.7.2 export templates
python3 -m http.server 8060 --directory build/web         # then open http://127.0.0.1:8060/index.html
```

The preset is single-threaded (no special server headers) and uses the Compatibility renderer; UI text is ASCII-only because the Web export ships no system fonts.

## Layout

`src/core` rules (no scene code) · `src/ui/presenters` scene-free view-models and the tap router · `src/ui` thin scenes and `draw/` painters · `src/dev` demo driver · `tests/unit` GUT tests · `scripts` test runner, Web export, bot stats.
