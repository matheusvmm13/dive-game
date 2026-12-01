# Trench Shift

Single-player turn-based push-your-luck roguelike (Godot **4.7.2**). Working title; project codename **No Oxigen Included**.

Rules are locked in [`docs/core-rules-mvp-constraints.md`](docs/core-rules-mvp-constraints.md): no AI opponents, no shop currency (Research Points only). Core loop = a level of X dives (2-4) against a quota, 25 O2 and a 3-slot backpack per dive, oxygen drained at the start of every turn, a 5-slot action conveyor with a soft-cycle flush (Slot 5 earns a battery), batteries (max 3), Ocean Currents, Brittle Coral, Thermal Vents, the Abyssal Ruin Stack, and the Salvage Press after each safe return (Bank a relic for Research Points or Melt it for a gadget or boost).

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

Realigned to the locked core rules (see [docs/tdd-implementation-overview.md](docs/tdd-implementation-overview.md)): core rules plus a playable portrait UI, all behind `TurnMachine.simulate()` previews. GUT suite green under Godot **4.7.2** + GUT **9.7.1**.

```bash
export PATH="$HOME/.local/bin:$PATH"   # if godot installed there
./scripts/run_tests.sh
```

## Run it

Needs [Godot 4.7.2](https://godotengine.org/download) (Standard build).

```bash
godot --path . res://src/ui/StageShell.tscn         # play (or open the project and press F5)
godot --path . res://src/ui/StageShell.tscn -- --seed=7        # a fixed trench
godot --path . res://src/ui/StageShell.tscn -- --demo --seed=7 # a scripted player plays a full level
godot --path . res://src/ui/StageShell.tscn -- --tutorial     # the first-level tutorial (shown automatically on first launch)
```

The game always plays in one centred 9:16 column (`StageShell`, a 270x480 SubViewport scaled with nearest pixels) over a full-window abyssal backdrop. On a phone the column fills the screen; on a wider window the same column sits in the middle. There is no top HUD and no side panels: the meters sit on two rails inside the column (left: tall oxygen bar, dive `X/Y`, backpack; right: the Brass Ledger tube with banked gold over the quota), the trench is in the middle and the five action cards fill the bottom quarter. Keyboard: `1`-`5` pick a belt slot, `Space` / `Enter` confirm; the keycap hints show only for a mouse and keyboard.

Controls (mouse or touch, portrait 9:16): tap a card to select it. For Propellers / Tow Cable the highlighted tiles are your reach: tap one to **preview** it (the strip under the trench shows what it would cost), tap it again or press CONFIRM to go. Other cards preview their own effect; tap the card again or CONFIRM. The red X cancels. the tabs over Slots 3-5 flush that card to Slot 1 without playing it (`CYCLE` on 3 and 4, `+1 BAT` on 5, the only one that earns a battery), `+1` / `+2` / `+3` spend batteries as extra power, a gadget arms a free single-use tool, the Salvage mode button switches pick-up and drop (then tap a backpack slot to choose what to drop). After a safe return pick one of three Reward Draft cards; the level ends when the quota is met or the dives run out.

### Web build

```bash
./scripts/export_web.sh                                   # needs the 4.7.2 export templates
python3 -m http.server 8060 --directory build/web         # then open http://127.0.0.1:8060/index.html
```

The preset is single-threaded (no special server headers) and uses the Compatibility renderer; UI text is ASCII-only because the Web export ships no system fonts. For the itch.io embed (viewport size, scrollbars, touch) see [docs/itch-html5.md](docs/itch-html5.md).

### Tutorial

The first launch plays four scripted lessons (GDD sections 5b and 5c): the belt, Sonar on a four-card belt, the first fork with a safe and a relic lane, and hazard tooltips (Brittle Coral, a strength-2 Ocean Current), with the first-gadget prompt wherever it happens. Tap a prompt to dismiss it, SKIP to end the tutorial. Winning a lesson saves it in `user://tutorial.cfg`, so a later launch resumes at the next lesson; delete that file to start over.

```bash
godot --path . res://src/ui/StageShell.tscn -- --tutorial               # lessons from lesson 1
godot --path . res://src/ui/StageShell.tscn -- --tutorial-level=3       # jump to one lesson (1-4)
godot --path . res://src/ui/StageShell.tscn -- --no-tutorial            # a normal level (so do --seed=N and --demo)
godot --path . res://src/ui/StageShell.tscn -- --tutorial-shots=DIR     # lesson 1's five beats, one screenshot each
godot --path . res://src/ui/StageShell.tscn -- --lessons-shots=DIR      # lessons 2-4, one screenshot per beat
godot --path . res://src/ui/StageShell.tscn -- --salvage-shots=DIR       # the Salvage Press and the blackout / quota end screens
godot --path . res://src/ui/StageShell.tscn -- --ledger-shots=DIR       # the Brass Ledger Gauge in every state, the level brief and the Confirm slam
godot --path . res://src/ui/StageShell.tscn -- --polish-shots=DIR       # a normal level: every tile kind, preview/confirm, warnings, Salvage Press, result
godot --path . res://src/ui/StageShell.tscn -- --stage-shots=DIR        # the whole stage: desktop and mobile columns, relic tiles, deep trench, belt preview, O2 edge pulse
```

## Layout

`src/core` rules (no scene code) · `src/ui/presenters` scene-free view-models and the tap router · `src/ui` thin scenes (`StageShell` wraps `Main` on a full-window backdrop) and `draw/` painters (`PixelAtlas` holds the sprites) · `src/dev` demo driver · `tests/unit` GUT tests · `scripts` test runner and Web export.


## Credits

- **Pixel art (Luis Zuno, @ansimuz):** three of his packs, all free to use, modify and redistribute (credit appreciated, not required):
  - *Underwater Diving* (public domain; `public-license.txt`): the diver, bubbles, cave background and midground, tileset and props. Its music is **not** used.
  - *Super Grotto Escape* (CC0; `public-license.pdf`): the purple crystal caverns and broken temple layers for the deep water, the carved blue temple stone on ruin stack plates, and the pick sparkle and big blast FX. Its music is **not** used.
  - *Underwater Fantasy* (CC0; `public-license.pdf`): the seabed (statue, kelp and rocks) on the trench floor and its rippled sand layer as the sand tile texture.
  - Found at [pixelgameart.org](http://www.pixelgameart.org) / [ansimuz.itch.io](https://ansimuz.itch.io/). Only the PNGs the game loads are tracked as imports; the rest of each pack is source material.
- **Fonts:** Silkscreen, Press Start 2P and Atkinson Hyperlegible, all SIL Open Font License (see `assets/fonts/`).
