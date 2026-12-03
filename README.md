# Trench Shift

Single-player turn-based push-your-luck roguelike (Godot **4.7.2**). Working title; title **No Oxygen Included**.

## Building v2 (for the AI builder and the owner)

| You are | Start here |
| :--- | :--- |
| The AI builder | [AGENTS.md](AGENTS.md). The owner pastes [docs/prompts/00-kickoff.md](docs/prompts/00-kickoff.md) to start. |
| The owner, first time | [docs/SETUP.md](docs/SETUP.md) (Godot 4.7.2, MCP servers, music files) |
| The owner, at a demo | [docs/DEMO.md](docs/DEMO.md) |
| Looking for the design | [docs/GDD.md](docs/GDD.md), [docs/SPEC.md](docs/SPEC.md), [docs/ROADMAP.md](docs/ROADMAP.md), [docs/GATES.md](docs/GATES.md) |
| Looking for the look (M4 and M5) | [docs/ART_BIBLE.md](docs/ART_BIBLE.md), [docs/ASSET_REGISTRY.md](docs/ASSET_REGISTRY.md), [docs/ASSETS.md](docs/ASSETS.md) |

The text below describes the game as it is today (v1). The GDD describes v2. The old snapshot GDD and TDD overview are deleted; git history keeps them.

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

## Testing

Tests are welcome for core logic: `src/core`, `src/data` and saves. There is no TDD requirement. Existing tests stay green. Evidence for scenes, UI, art and audio is an MCP runtime screenshot plus the owner demo. Bot sweeps gate difficulty from milestone M6. See [docs/GATES.md](docs/GATES.md) and [decision 0009](docs/DECISIONS/0009-testing-policy.md).

## Status

Realigned to the locked core rules: core rules plus a playable PC 16:9 shell (base 1280×720). Free play and lessons 2–4 still use the legacy 270×480 `Main` stage. Previews go through `TurnMachine.simulate()`. GUT suite green under Godot **4.7.2** + GUT **9.7.1**.

```bash
export PATH="$HOME/.local/bin:$PATH"   # if godot installed there
./scripts/run_tests.sh
```

## Run it

Needs [Godot 4.7.2](https://godotengine.org/download) (Standard build).

`project.godot` boots `src/ui/tutorial/TutorialLesson1.tscn` (PC 16:9, base 1280×720, stretch `canvas_items` / `expand`).

```bash
godot --path .                                              # Lesson 1 in that shell (see Tutorial)
godot --path . -- --seed=7                                  # free play, fixed trench (hands off to Main)
godot --path . -- --demo --seed=7                           # DemoDriver plays a full level in Main
godot --path . -- --level=res://assets/levels/lesson_1.tscn # painted level in the lesson shell, no coach
```

`--level=` is read only by `TutorialLesson1` (also set when you press F6 on a level scene). `Main` ignores it. See [`assets/levels/README.md`](assets/levels/README.md).

Controls (mouse or touch): tap a card to select it. For Propellers / Tow Cable the highlighted tiles are your reach: tap one to **preview** it (the preview shows what it would cost), tap it again or press CONFIRM to go. Other cards preview their own effect; tap the card again or CONFIRM. The red X cancels. The controls over Slots 3-5 flush that card to Slot 1 without playing it (cycle on 3 and 4, battery on 5, the only flush that earns a battery), `+1` / `+2` / `+3` spend batteries as extra power, a gadget arms a free single-use tool, the Salvage mode button switches pick-up and drop (then tap a backpack slot to choose what to drop). After a safe return, the Salvage Press lets you Bank each relic for Research Points or Melt it into a tool; the level ends when the quota is met or the dives run out.

### Web build

```bash
./scripts/export_web.sh                                   # needs the 4.7.2 export templates
python3 -m http.server 8060 --directory build/web         # then open http://127.0.0.1:8060/index.html
```

The preset is single-threaded (no special server headers) and uses the Compatibility renderer; UI text is ASCII-only because the Web export ships no system fonts.

### Tutorial

A launch with no `user://tutorial.cfg` plays **Lesson 1** only, in the 16:9 shell (GDD section 5b: the belt). Dismissing the step 5 collapse prompt, SKIP, or the win button **START FREE PLAY** marks lesson 1 done and the whole tutorial completed, then opens free-play `Main.tscn`. A later launch with that completed flag hands off to free play at once. It does not continue into lessons 2–4. Losing lesson 1 offers **RETRY LESSON 1** and does not complete the tutorial.

Lessons 2–4 (Sonar, the fork, hazards; GDD section 5c) run only when `--tutorial-level` is 2, 3, or 4. The boot scene hands off to legacy `Main.tscn` (270×480 stage, letterboxed), which starts that lesson. `--tutorial` and `--tutorial-level=1` stay on Lesson 1 in the new shell. Opening `Main.tscn` directly still hosts the old campaign in that stage: winning offers **NEXT LESSON** until lesson 4, then **NEW LEVEL**. If a save is not marked completed and the next lesson is not 1, a normal launch also hands off to `Main` and resumes there. Delete `user://tutorial.cfg` to see Lesson 1 again.

```bash
godot --path . -- --tutorial                              # Lesson 1 in the 16:9 shell
godot --path . -- --tutorial-level=3                      # lesson 3 in legacy Main (clamped 1-4)
godot --path . -- --no-tutorial                           # free play (also --seed=N and --demo)
godot --path . res://src/ui/Main.tscn -- --tutorial-level=3  # same lesson, legacy shell directly
```

## Layout

`src/core` rules (no scene code) · `src/ui/presenters` scene-free view-models and the tap router · `src/ui/tutorial` the 16:9 lesson shell · `src/ui` legacy free-play scenes and `draw/` painters · `src/dev` demo driver · `tests/unit` GUT tests · `scripts` test runner and Web export.
