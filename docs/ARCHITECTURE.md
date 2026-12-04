# Architecture: No Oxygen Included (v2)

This file is the full technical design. [GDD.md](GDD.md) section 9 is the summary. [SPEC.md](SPEC.md) owns the test or evidence of each rule and the milestones M0-M7. This file owns class names, file paths, the InputMap list and the refactor backlog.

Path rule: a path in backticks that does not exist yet has the prefix `proposed:`. A path with no prefix exists in the repo today. Docs that later tasks create (`docs/ROADMAP.md`, `docs/GATES.md`, `docs/BUILD_NOTES.md`) are named as plain paths until they exist.

## 1. Purpose and rules for the builder

| # | Rule |
| :-: | :--- |
| 1 | Layers, from the bottom: core, data, session and presenters, scenes. |
| 2 | Core (`src/core`) holds all game rules. No script in core extends `Node`, `Control` or `Resource`. Core does not know that data or scenes exist. |
| 3 | Data (`proposed:src/data`) holds the `Resource` classes and the loader. Data knows core. Data turns `.tres` files into plain core objects. |
| 4 | Session and presenters (`proposed:src/session`, `src/ui/presenters`, `proposed:src/save`) know core and data. They are `RefCounted`. Only the three autoload host scripts extend `Node`. One exception: `LevelReader` (presenters) reads painted `Node` and `TileMapLayer` trees. |
| 5 | Scenes (`proposed:src/ui/screens`, `proposed:src/ui/components`, including `Shell.gd`) know presenters only, plus the three autoload names `Run`, `Profile` and `Audio` (only `Shell.gd` uses them). A scene reads view models (for example `HudModel`, `TurnView`) and emits intent signals. A scene never names a type from `src/core`, `proposed:src/data`, `proposed:src/session` or `proposed:src/save`. Only the `Run` autoload host holds core and session types for the run. |
| 6 | Never the reverse. Core never imports a presenter. A presenter never imports a scene. A test enforces each arrow (section 3k). |
| 7 | Signals go up. Calls go down. A child never calls a method on its parent. |
| 8 | Before the builder uses an engine API that this repo does not use yet, it checks the Godot 4.7 docs. This file marks such APIs with "verify in the 4.7 docs before use". |

## 2. Current architecture (as found)

Measured on 2026-12-02 with `wc -l` and `grep`. Line counts include comments.

### 2.1 Folders

| Path | Purpose | Files | Lines | Notable classes |
| :--- | :--- | :-: | :-: | :--- |
| `src/core` | Rules. All 34 scripts (with `cards/`) extend `RefCounted`. | 29 `.gd` | 2509 | `TurnMachine` (`simulate`, `execute`), `TurnResolver`, `TrenchGraph`, `ConveyorState`, `RunLoop`, `RunState`, `Workbench`, `MeltTray`, `Gadgets`, `GadgetHand`, `GadgetDeck`, `ChunkAssembler`, `ChunkLibrary`, `LevelConfig`, `TutorialCampaign`, `Direction` |
| `src/core/cards` | One class per card with `check` and `play` | 5 `.gd` | 163 | `PropellersCard`, `SalvageCard`, `RebreatherCard`, `SonarCard`, `TowCableCard` |
| `src/ui/presenters` | View models and the session. Node-free, except `LevelReader`, which reads painted `Node` and `TileMapLayer` trees. `LevelData` and `BackdropLayer` extend `Resource`. | 36 `.gd` | 3599 | `GameSession`, `TurnPlanner`, `TapRouter`, `HudModel`, `LedgerModel`, `LedgerSnap`, `WorkbenchModel`, `ResultModel`, `TileBadges`, `TutorialCoach`, `TutorialProgress`, `LevelReader`, `TrenchTileset`, `LevelData`, `DemoBot`, `FeedbackCues` |
| `src/ui` (top level) | Legacy 270x480 shell and its screens, built in code | 10 `.gd`, 1 `.tscn` | 1218 | `Main`, `GameScreen`, `IntermissionScreen`, `WorkbenchScreen`, `ResultScreen`, `OfferOverlay`, `BriefOverlay`, `Feedback`, `UiMetrics`, `LevelScene` |
| `src/ui/draw` | Painters: `RefCounted` helpers that call `draw_*` on a `CanvasItem` | 14 `.gd` | 1381 | `UiKit` (palette, fonts, `TEXT_PAIRS`), `TilePainter`, `BadgePainter`, `LedgerPainter`, `HudPainter`, `ConveyorPainter`, `TrenchPainter` |
| `src/ui/tutorial` | The 1280x720 shell (boot scene) and its parts | 9 `.gd`, 6 `.tscn` | 1755 | `TutorialLesson1`, `PlayColumn` (two `TileMapLayer`s), `ConveyorStrip`, `SideMeters`, `CoachOverlay`, `AbyssBackdrop`, `TerrainRim`, `SubmarineArt`, `ShaftAtmosphere` |
| `src/ui/tutorial/chrome` | Drawn controls for the 1280x720 shell | 8 `.gd` | 501 | `ConvoyCard`, `ChromeButton` (both extend `Button`), `O2Gauge`, `QuotaGauge`, `DepthTrack`, `BeltDeck`, `ChromeGlyph`, `ChromeStyle` |
| `src/ui/audio` | Synthesised placeholder sounds | 1 `.gd` | 88 | `SfxBank` (14 cue recipes) |
| `src/dev` | Demo and screenshot drivers | 2 `.gd` | 185 | `DemoDriver`, `Lesson1Stills` |
| `tests/unit/core` | GUT unit tests of core | 26 files | - | for example `test_turn_machine.gd`, `test_run_loop.gd` |
| `tests/unit/ui` | GUT presenter and scene tests | 42 files | - | `test_scenes_smoke.gd`, `test_turn_planner.gd`, `test_tutorial_lesson1_scene.gd`, `test_ui_kit.gd` |
| `tests/support` | Test helpers | 2 files | - | `trench_factory.gd`, `bench_helper.gd` |
| `scripts` | Tooling | 5 files | - | `run_tests.sh`, `balance_sweep.gd`, `check_docs.sh`, `export_web.sh`, `gen_trench_tiles.py` |
| `assets` | Fonts, sprites, levels, tileset | - | - | `assets/fonts` (4 `.ttf`), `assets/levels` (`lesson_1.tscn`, `lesson_1.tres`, `sample_level.tres`), `assets/tiles/trench_tileset.tres`, `assets/sprites/diving` |
| `.github/workflows/tests.yml` | CI: Godot 4.7.2 setup, then `scripts/run_tests.sh` headless on push and pull request | 1 | 27 | - |

### 2.2 Facts that drive the refactor

| Topic | Fact | Evidence |
| :--- | :--- | :--- |
| Two shells | Boot scene is `TutorialLesson1.tscn` at 1280x720. After the lesson it changes scene to the legacy `Main.tscn`. | `project.godot` line 15; `src/ui/tutorial/TutorialLesson1.gd` lines 13, 419-421 |
| Legacy stage | `Main` builds a 270x480 `stage` Control and scales it to fit the window. This breaks the 1:1 sprite rule of GDD section 8.1. | `src/ui/UiMetrics.gd` line 7; `src/ui/Main.gd` `_fit_stage` |
| Session | `GameSession` is a `RefCounted` in `presenters/`. It owns the seed, `RunLoop`, `TurnPlanner`, tutorial coach, level brief and a 4-value screen enum (`SCREEN_DIVING`, `SCREEN_INTERMISSION`, `SCREEN_RESULT`, `SCREEN_WORKBENCH`). | `src/ui/presenters/GameSession.gd` lines 11-14, 323 lines |
| Autoloads | None. `project.godot` has no `[autoload]` section. | `project.godot` |
| UI in code | `Main` creates its 6 screens with `.new()`. 16 sites create a `Label`, `Button` or container with `.new()`. 18 `_draw` functions and about 200 `draw_*` calls paint the UI. | `grep` over `src/ui` (commands below the table) |
| Raw input | 6 `_gui_input` sites read `InputEventMouseButton` and route by pixel position through `TapRouter.screen_tap`. No keyboard input exists. `project.godot` has no `[input]` section. | `src/ui/GameScreen.gd` line 58, `ResultScreen.gd` 40, `IntermissionScreen.gd` 35, `BriefOverlay.gd` 35, `OfferOverlay.gd` 30, `WorkbenchScreen.gd` 33 |
| String IDs | Tool IDs are `String` constants and a `match` in `Gadgets.gd`. Card IDs are `String` constants in `ConveyorState.gd` lines 9-13. Tool numbers (ranges, O2 amounts) are constants in code. | `src/core/Gadgets.gd` lines 7-31 |
| Data | Only 3 `.tres` files: the tileset and 2 `LevelData` files. Tables of GDD section 5 are constants in code (`Treasure.POINT_RANGES`, `LevelConfig`, `ChunkLibrary`). | `assets/tiles/trench_tileset.tres`, `assets/levels/` |
| Theme | No `Theme` resource. 39 `add_theme_*` calls in code. Colours and font paths are constants in `UiKit.gd` (lines 10-28, 84-88). | `src/ui/draw/UiKit.gd` |
| Audio | `Feedback.gd` (a `Node` child of `Main`) creates 7 `AudioStreamPlayer`s in code on the Master bus. `SfxBank` synthesises 14 cues. GDD section 8.3 lists 25 events. | `src/ui/Feedback.gd` lines 12, 24-30; `src/ui/audio/SfxBank.gd` lines 14-29 |
| Painted levels | `LevelReader` reads two painted `TileMapLayer`s (`Path`, `Walls`) through `TrenchTileset.ATLAS` into a `LevelData`. `PlayColumn.tscn` shows the trench on two `TileMapLayer`s (`TerrainMap`, `TileMap`). | `src/ui/presenters/LevelReader.gd`, `src/ui/tutorial/PlayColumn.tscn` lines 47, 72 |
| Persistence | Only `TutorialProgress` writes, with `ConfigFile` to `user://tutorial.cfg`. No run save. | `src/ui/presenters/TutorialProgress.gd` line 8 |
| Tests | 68 GUT test files before v2 (26 core, 42 ui). `run_tests.sh` fails on parse errors and ignored scripts. Scene smoke tests load `Main.tscn` (4 sites). | `tests/unit/ui/test_scenes_smoke.gd` lines 16, 306, 316, 604 |
| CI | `.github/workflows/tests.yml` runs GUT headless. Before the docs branch, no script set `GODOT_MCP_RUNTIME=0`. The docs branch sets it in `tests.yml`, `scripts/run_tests.sh`, `scripts/export_web.sh` and `scripts/gates.sh`. | `grep -l GODOT_MCP_RUNTIME scripts/*.sh .github/workflows/tests.yml` |
| Rendering | GL Compatibility, nearest filter (`default_texture_filter=0`), stretch `canvas_items`, aspect `expand`. Web preset has `thread_support=false`. | `project.godot` lines 23-32; `export_presets.cfg` |
| Old names | `batteries` 87 hits, `Gadget` 64, `Workbench` 34, `LevelConfig` 21, `research_points` 17, `SuitModules` 13, `is_ruin_stack` 9 in `src`. `BELT_SIZE` 0 hits. | `grep -rn <name> src \| wc -l` |
| Project name | `config/name="Trench Shift"`. | `project.godot` line 13 |

Count commands (run from the repo root on 2026-12-02; results 16, 18 and 204):

```bash
grep -rEn '(Label|Button|PanelContainer|VBoxContainer|HBoxContainer|ColorRect|TextureRect|MarginContainer|Control)\.new\(\)' src/ui | wc -l
grep -rEn 'func _draw\(' src/ui | wc -l
grep -rEn 'draw_(rect|string|line|circle|polygon|colored_polygon|texture)' src/ui | wc -l
```

### 2.3 Keep these

| Strength | Why it stays |
| :--- | :--- |
| Node-free core | Every rule runs headless in GUT. Gate G0 checks it. |
| Tests for core logic | Tests are welcome for `src/core`, `src/data` and saves. There is no TDD requirement ([decision 0009](DECISIONS/0009-testing-policy.md)). The existing suite stays green. |
| Presenters as view models | `HudModel`, `LedgerModel`, `TileBadges`, `WorkbenchModel` and others return plain data. Scenes only draw it. Many SPEC rows test them. |
| One simulation for preview and turn | `TurnPlanner` calls `TurnMachine.simulate()` for a preview and `TurnMachine.execute()` for a commit (`src/ui/presenters/TurnPlanner.gd` lines 264, 290). See REQ-UI-003. |
| Seeded generation | `ChunkAssembler.plan(seed_value, length)` gives the same trench for the same seed. |
| Painted lessons | `LevelReader` and the shared tileset let the owner paint lessons in the editor. |
| CI and test script | `scripts/run_tests.sh` fails on silent GUT skips. CI uses the same script. |
| Editable scene parts | `PlayColumn.tscn`, `ConveyorStrip.tscn`, `SideMeters.tscn`, `CoachOverlay.tscn` and `AbyssBackdrop.tscn` already have named child nodes. They are the start of the component set. |

## 3. Target architecture

### 3a. Folder layout

| Folder | Holds | Extends | Layer |
| :--- | :--- | :--- | :--- |
| `src/core` | All rules. `TurnMachine`, `TurnResolver`, `TrenchGraph`, cards, tools, bench, run and stratum flow. Plain content objects that the data layer fills (`proposed:src/core/content/`). | `RefCounted` only | core |
| `proposed:src/data` | All `Resource` classes (section 3b, including `SfxDef`), `ContentLoader`, `LevelData` and `BackdropLayer` (moved from presenters) | `Resource`, `RefCounted` | data |
| `proposed:src/session` | `RunSession` (the renamed and split `GameSession`), `RunFlow` (the 8-state machine of GDD section 3.1), `DemoBot`, the `Run` autoload host | `RefCounted`; the host extends `Node` | session |
| `src/ui/presenters` | View models. They stay. They read `RunSession` and core objects and return plain values. New presenters: `TurnView` (built from `TurnReport`), `StratumView` (name, palette tokens, backdrop layer textures, prop textures; built from `StratumDef`), `TileView` (ledge sprite, glyph, tier overlay, numeral, caption; built from `TileDef` and `TierDef`), `CardView` (name, 48 px tool art, power, tooltip; built from `CardDef`) and `TrenchLayout` (the seeded sideways offset and row pitch of each ledge, from the run seed and the row number; [ART_BIBLE.md](ART_BIBLE.md) section 4.2). The core never sees the layout. Scenes get these, never the `*Def` resources. `LevelReader` and `TrenchTileset` stay here: `LevelReader` is the one scene-aware presenter (it reads painted levels). | `RefCounted` | presenters |
| `proposed:src/save` | `SaveStore` (JSON read and atomic write), `RunSave`, `ProfileSave` (schema to and from `Dictionary`), the `Profile` autoload host | `RefCounted`; the host extends `Node` | session |
| `proposed:src/audio` | `AudioDirector` logic, the `Audio` autoload host and its scene (`SfxDef` lives in `proposed:src/data`) | `RefCounted`; the host extends `Node` | session |
| `proposed:src/ui/screens` | One scene and one script per screen (section 3d) plus `Shell.tscn` | `Control` | scenes |
| `proposed:src/ui/components` | Reusable component scenes (section 3d) | `Control`, `Button`, `PanelContainer` | scenes |
| `proposed:src/ui/theme` | `main_theme.tres`, `Palette.gd` (colour tokens and `TEXT_PAIRS`), font variation resources | `Theme`, `RefCounted` | scenes |
| `proposed:assets/data` | Content `.tres` files: `cards/`, `tools/`, `relics/`, `tiles/`, `chunks/`, `strata/`, `zone_odds.tres`, `sfx/`, `catalog.tres` | - | data |
| `src/dev` | Demo and screenshot drivers. They stay out of the Web export (backlog R-31). | `Node` | dev |
| `proposed:scripts/art` | Art scripts (`python3 -I`, standard library only): palette lock, remap, recolour, ramp swap, art audit, value check ([ASSETS.md](ASSETS.md) section 3). Not part of the game. | - | tools |

### 3b. Resource classes

Each class is a `Resource` with `class_name` in `proposed:src/data/`. IDs are `StringName` in snake case, for example `&"spare_tank"`. One `.tres` file per row of the GDD table. `proposed:assets/data/catalog.tres` (class `ContentCatalog`) lists every file, so the loader never scans folders (folder scans differ on Web; verify in the 4.7 docs before use).

| Class | Exported fields (typed) | GDD table | Files |
| :--- | :--- | :--- | :--- |
| `CardDef` | `id: StringName`; `display_name: String`; `level_one_text: String`; `level_two_text: String`; `icon: Texture2D` (48 px card art on the cartridge); `tooltip: String`; `default_slot: int` (1-5) | 5.1 | `proposed:assets/data/cards/<id>.tres` (5) |
| `ToolDef` | `id: StringName`; `display_name: String`; `type: StringName` (`air`, `tempo`, `scout`, `loot`, `terrain`); `tier: StringName` (`common`, `rare`); `effect_text: String`; `number: int` (the one number, 0 for "-"); `unlocked_at_start: bool`; `sprite: Texture2D` (48 px tool art); `tooltip: String` | 5.5 | `proposed:assets/data/tools/<id>.tres` (12) |
| `RelicDef` | `id: StringName`; `number: int` (1-15); `display_name: String`; `tier: int` (1-5); `flavor_line: String`; `affinity_tool: StringName` (a `ToolDef.id`); `sprite: Texture2D` (64 px); `climate_record: bool` | 5.4 | `proposed:assets/data/relics/<nn>_<id>.tres` (15) |
| `TierDef` | `tier: int`; `points_min: int`; `points_max: int`; `badge_shape: StringName`; `badge_colour: Color`; `numeral: String` | 5.3 | inside `proposed:assets/data/tiers.tres` (`TierTable` with `tiers: Array[TierDef]`) |
| `TileDef` | `id: StringName`; `display_name: String`; `strata: PackedInt32Array` (where it can appear; empty means all); `badge_shape: StringName`; `badge_colour: Color`; `caption: String`; `tooltip: String`; `sprite: Texture2D` (64x64 ledge); `stand_point: Vector2i` (the landing point on the top face of the ledge); `atlas_coords: Vector2i` (link to `TrenchTileset`) | 5.2 | `proposed:assets/data/tiles/<id>.tres` (12) |
| `ChunkDef` | `id: StringName` (for example `&"B_FORK_01"`); `title: String`; `zone: StringName` (`a`, `b`, `c`, `d`); `tag: StringName` (`entry`, `fork`, `obstacle`, `risk`, `risk_lite`, `jackpot`); `height: int` (2-4); `parts: PackedStringArray` (the chunk text that `ChunkTemplate` reads today) | 5.7 | `proposed:assets/data/chunks/<id>.tres` (12) |
| `ZoneOdds` | `zone: StringName`; `depth_from: int`; `depth_to: int`; `tier_weights: PackedFloat32Array` (5 values, 1-dot to 5-dot) | 5.6 | inside `proposed:assets/data/zone_odds.tres` (`ZoneOddsTable` with `zones: Array[ZoneOdds]`) |
| `StratumDef` | `index: int` (1-5); `id: StringName`; `display_name: String`; `depth: int`; `dives: int`; `start_quota: int`; `careful_bot_target: float`; `palette: PackedColorArray` (the stratum ramp of [ART_BIBLE.md](ART_BIBLE.md) section 2.5); `backdrop: Texture2D` (1280x720); `props: Array[Texture2D]` (3); `ambient_loop: AudioStream`; `story_beat: String`; `signature_hazard: StringName` (a `TileDef.id`, or empty for stratum 1) | 5.9 | `proposed:assets/data/strata/<n>_<id>.tres` (5) |
| `StartValues` | `max_o2: int`; `backpack_slots: int`; `power_cell_cap: int`; `tool_hand: int`; `belt_size: int`; `default_belt: Array[StringName]` | 5.11 and 5.1 | `proposed:assets/data/start_values.tres` |
| `SfxDef` | `event: StringName`; `stream: AudioStream`; `volume_db: float`; `haptic_ms: int` | 8.3 | `proposed:assets/data/sfx/<event>.tres` (25) |

`TileDef` has no per-stratum counts and no rule text. Counts live in `StratumDef` or the chunk data. Rules stay in core. The Sorting Bench tray table (GDD section 5.8) and the Training lessons (GDD section 5.10) have no `Resource`: they are rules and scripts in core (`MeltTray`, `TutorialCampaign`).

Load path, one direction only:

| Step | What happens | Where |
| :-: | :--- | :--- |
| 1 | `ContentLoader.load_catalog(path)` loads `catalog.tres` with `load()`. | `proposed:src/data/ContentLoader.gd` |
| 2 | It validates the data: unique IDs, every `affinity_tool` exists, 5 tiers, odds rows sum to 1.0, each of the 12 tools is an affinity (GDD 5.4 coverage rule). A failure is a load error, not a silent fallback. | same |
| 3 | It returns a `GameContent` (`RefCounted`, in `proposed:src/core/content/GameContent.gd`). It holds typed `Dictionary` maps from `StringName` to small core records (`CardInfo`, `ToolInfo`, `RelicInfo`, `TileInfo`, `ChunkInfo`, `StratumInfo`) and the zone odds as `PackedFloat32Array`. Typed dictionaries: verify in the 4.7 docs before use; else use plain `Dictionary` with a typed getter. | core |
| 4 | Core code receives `GameContent` in its constructor or `_init`. Core never calls `load()` and never sees a `Resource`. | core |
| 5 | Tests build content with `proposed:tests/support/content_factory.gd`: either `GameContent.from_catalog()` on the real `.tres` files (loads headless) or a small hand-built `GameContent`. | tests |

### 3c. Autoloads

At most three. Each autoload is a thin `Node` host around a `RefCounted` object, so tests use the `RefCounted` object with no scene tree. Register them in `project.godot` `[autoload]` through the MCP autoload tools (section 3l). The host scripts have no `class_name` (the autoload name is the global name).

| Autoload | Script | Reason | Signals | Must NOT |
| :--- | :--- | :--- | :--- | :--- |
| `Run` | `proposed:src/session/RunHost.gd` (owns a `RunSession`; public intent methods mirror the screen signals of section 3d; `view_models()` returns a `RunViews` presenter object with `TitleModel`, `DiveModel` (with `HudModel`, `LedgerModel`), `BenchModel` (with the tray models), `StratumResultModel`, `RunEndModel`, `PauseModel`) | One owner of the run state across screen changes (GDD section 9 "Session") | `state_changed()`, `screen_requested(screen: StringName, args: Dictionary)`, `turn_resolved(view: TurnView)` (a presenter builds `TurnView` from `TurnReport`; it carries the cue events as `Array[StringName]`), `refused(reason: String)`, `save_failed(message: String)` | Draw, hold screen nodes, load scenes, hold rule logic (core does), read or write files (it calls `SaveStore`), read the profile's internals (it asks `Profile` through its public methods), put a core or session type (`RunSession`, `TurnReport`, `TurnResolver`, any `src/core` class) in a signal or a public return value |
| `Profile` | `proposed:src/save/ProfileHost.gd` (owns a `ProfileData`; `view_models()` returns `CodexModel` and `SettingsModel`, both presenters) | Codex, unlocks, Archive Picks, Training flag, settings and key map live across runs (REQ-SAVE-004) | `changed()`, `load_failed(message: String)` | Hold run state, start a run, play sound, change screens, put `ProfileData` in a signal or a public return value |
| `Audio` | `proposed:src/audio/AudioHost.gd` (owns an `AudioDirector`) | One owner of the player pool, the buses and the ambient crossfade across screens | none | Read game state. It only plays what its public methods ask for: `play_sfx(event)`, `play_ambient(stratum_id)`, `play_music(track)`, `set_bus_volume(bus, db)` |

Rules for scenes and autoloads:

| # | Rule | Check |
| :-: | :--- | :--- |
| 1 | Only `Shell.gd` names an autoload. It connects autoload signals to screens and screen intent signals to autoload methods. | A grep test finds no `Run.`, `Profile.` or `Audio.` in `proposed:src/ui/screens` (except `Shell.gd`) and `proposed:src/ui/components`. |
| 2 | A screen gets its state as view models. After `Run.state_changed`, `Shell` takes the matching model from `Run.view_models()` and calls `screen.show_state(model)`. After `Run.turn_resolved`, `Shell` passes the `TurnView` to `DiveScreen.play_turn`. | Screen smoke tests pass a hand-built model and no autoload. |
| 3 | A screen changes state only by emitting an intent signal (section 3d). | Code review and the grep test of rule 1. |
| 4 | An autoload never calls into a scene. | A grep test finds no `get_node`, `get_tree().root` or `$` in the three host scripts. |
| 5 | `Shell.gd` and every scene name only presenter types and the three autoload names `Run`, `Profile` and `Audio`. They name no core, data, session or save type. Only the `Run` host holds core and session types. | A grep test builds the list of `class_name` values in `src/core`, `proposed:src/data`, `proposed:src/session` and `proposed:src/save` and finds none of them in `proposed:src/ui/screens` or `proposed:src/ui/components`. The autoload names are allowed only in `Shell.gd` (rule 1). |

### 3d. Scene trees

#### Shell

`proposed:src/ui/screens/Shell.tscn` is the only main scene (`run/main_scene`). It replaces `TutorialLesson1.tscn` as boot scene and `Main.tscn`.

| Node | Type | Notes |
| :--- | :--- | :--- |
| `Shell` | `Control` (full rect, 1280x720), script `proposed:src/ui/screens/Shell.gd` | Composition root. Holds the screen table: `StringName` to `PackedScene`. |
| `Shell/Backdrop` | instance of `src/ui/tutorial/AbyssBackdrop.tscn` (moves to components at M5) | The abyss backdrop of REQ-UI-002. `apply_stratum(view: StratumView)` swaps palette, silhouette and props. |
| `Shell/ScreenHost` | `Control` (full rect) | Holds exactly one screen instance. |
| `Shell/ModalHost` | `Control` (full rect, `mouse_filter` stop when used) | Holds Pause and Settings when opened from Pause. |
| `Shell/Fade` | `ColorRect` | Screen change fade. No fade when the motion setting is off (REQ-UI-015). |

Shell methods: `go_to(screen: StringName, args: Dictionary)`, `open_modal(screen: StringName)`, `close_modal()`. Shell listens to `Run.screen_requested`. Screen IDs: `&"title"`, `&"dive"`, `&"bench"`, `&"stratum_result"`, `&"run_end"`, `&"codex"`, `&"settings"`, `&"pause"`. The 8 IDs match REQ-UI-001.

#### Screens

All screens are in `proposed:src/ui/screens/<Name>.tscn` with `<Name>.gd`. Each root has `show_state(model)` and grabs focus for the keyboard path of GDD section 7.3.

| Screen | Root | Main children (named, editable) | Signals (intents up) | Methods (calls down) |
| :--- | :--- | :--- | :--- | :--- |
| Title | `Control` `TitleScreen` | `Menu` (`VBoxContainer`: `NewRunButton`, `SeedEdit` (`LineEdit`), `ContinueButton`, `CodexButton`, `TrainingButton`, `SettingsButton`, `QuitButton`), `StatusLabel`, `TitleLabel` | `new_run_pressed(seed_text: String)`, `continue_pressed`, `codex_pressed`, `training_pressed`, `settings_pressed`, `quit_pressed` | `show_state(model: TitleModel)` (Continue state, error line, PC-only Quit) |
| Dive | `Control` `DiveScreen` | `PlayColumn` (component, two `TileMapLayer`s), `SideMeters` (component), `ConveyorStrip`, `ChipStrip`, `RefusalLabel`, `CoachOverlay`, `BlackoutPanel`, `TooltipPanel` | `card_selected(slot: int)`, `tile_chosen(depth: int, lane: int)`, `preview_moved(step: int)`, `confirm_pressed`, `cancel_pressed`, `flush_pressed`, `power_cell_added`, `tool_chosen(index: int)`, `backpack_cycled`, `pause_requested`, `blackout_continue_pressed`, `coach_dismissed`, `coach_skipped` | `show_state(model: DiveModel)`, `play_turn(view: TurnView)` (floaters, slide, collapse), `show_coach(prompt)` |
| Sorting Bench | `Control` `BenchScreen` | `LedgerGauge`, `Rows` (`VBoxContainer` of `BenchRow`: `Badge`, `NameLabel`, `PointsLabel`, `ArchiveButton`, `ScrapButton`), `Tray` (`HBoxContainer` of `PickCard`), `ArchiveAllButton`, `ConfirmButton`, `StatusLabel`, `KeepOneOffer` | `archive_pressed(row: int)`, `scrap_pressed(row: int)`, `tray_pick(row: int, option: int)`, `archive_all_pressed`, `confirm_pressed`, `keep_one(choice: int)` | `show_state(model: BenchModel)`, `play_slam(snap: LedgerSnap)` |
| Stratum Result | `Control` `StratumResultScreen` | `HeadlineLabel` (`QUOTA MET`, `BLACKOUT`, `QUOTA FAILED`), `LedgerGauge`, `Stats` (`GridContainer` of label pairs), `NextStratum` (`NameLabel`, `DepthLabel`, `DivesLabel`, `QuotaLabel`), `WarningLabel`, `ActionButton` | `action_pressed` | `show_state(model: StratumResultModel)` |
| Run End | `Control` `RunEndScreen` | `HeadlineLabel`, `Summary` (AP, last stratum, relics with NEW marks, Codex unlocks), `SeedLabel` (selectable), `Picks` (`PicksLabel`, `SourceLabel`, `ToolList` of `PickCard`), `WarningLabel`, `DoneButton` | `pick_spent(tool_id: StringName)`, `done_pressed` | `show_state(model: RunEndModel)` |
| Codex | `Control` `CodexScreen` | `ProgressLabel`, `NextPickLabel`, `Grid` (`GridContainer` of 20 `CodexCard`), `Detail` (`PanelContainer`: `Sprite`, `NameLabel`, `TierBadge`, `TextLabel`), `EmptyLabel`, `ErrorLabel`, `BackButton` | `entry_opened(id: StringName)`, `detail_closed`, `back_pressed` | `show_state(model: CodexModel)` |
| Settings | `Control` `SettingsScreen` | `Rows` (`MasterSlider`, `MusicSlider`, `SfxSlider`, `ShakeToggle`, `MotionToggle`), `KeyMap` (one `KeyRow` per remappable action: `ActionLabel`, `KeyButton`), `ResetKeysButton`, `CreditsPanel`, `ErrorLabel`, `BackButton` | `volume_changed(bus: StringName, linear: float)`, `toggle_changed(name: StringName, on: bool)`, `remap_requested(action: StringName, event: InputEvent)`, `reset_keys_pressed`, `back_pressed` | `show_state(model: SettingsModel)`, `show_remap_error(text: String)` |
| Pause | `Control` `PauseScreen` (in `ModalHost`) | `InfoLabel` (run name, stratum, dive), `ResumeButton`, `SettingsButton`, `QuitButton`, `ConfirmQuit` (`ConfirmationDialog` or a panel) | `resume_pressed`, `settings_pressed`, `quit_confirmed` | `show_state(model: PauseModel)` |

From M5 each Dive HUD element is an object in the world ([ART_BIBLE.md](ART_BIBLE.md) section 10): `O2Gauge` is the brass pipe on the left wall, `LedgerGauge` the plaque on the submarine hull, `Backpack` the satchel on the right wall, `DepthTrack` the painted depth marks, `PowerCells` the rack on the hull. The node names stay. The other 7 screens are rooms of the submarine (ART_BIBLE section 4.5).

Training uses `DiveScreen` with `CoachOverlay` active (GDD section 5.10). There is no Stratum Brief overlay. Every argument type in this table is a presenter type. The `*Model`, `*View` and `TutorialCoach.Prompt` classes are presenters in `src/ui/presenters` (new ones are `proposed:`). `HudModel`, `LedgerModel`, `WorkbenchModel` and `ResultModel` are the start of `DiveModel`, `BenchModel` and `StratumResultModel`.

#### Components

All in `proposed:src/ui/components/<Name>.tscn`. Each child keeps its name, so the owner can edit it in the editor. Each component has `set_model(view)`. Only buttons emit signals.

| Component | Root type | Named children | Signal | Replaces today |
| :--- | :--- | :--- | :--- | :--- |
| `Tile` | `Control` (64x64 ledge plus caption) | `Ledge` (`TextureRect`, 64x64 ledge sprite), `Glyph` (`TextureRect`, 16 px), `Numeral` (`Label`), `Pips` (`HBoxContainer`), `Caption` (`Label`), `Lip` (the 2 px lip that shows the preview signal), `Ring` (`Panel`) | - | `TilePainter`, `BadgePainter` |
| `RelicTile` | `Control` | `Sprite` (`TextureRect`, 64 px), `TierBadge`, `PointsLabel`, `NewTag` | - | part of `BadgePainter` |
| `Cartridge` | `Button` (80x80) | `Frame` (`TextureRect`), `ToolArt` (`TextureRect`, 48 px), `SlotPlate` (`Label`, the slot number), `Pips` (Power Cell pips), `LevelTag` (` II`). Name, effect and numbers go in the tooltip panel of the screen. | `pressed` | `ConvoyCard`, `ConveyorPainter`, `CardArt` |
| `ConveyorStrip` | `Control` | `BeltDeck` (deck and rollers), `Cards` (5 `Cartridge`), `ConfirmButton`, `CancelButton`, `Hatches` (hatch buttons under Slots 3, 4 and 5; the Slot 5 hatch has a `Lamp`) | `card_pressed(slot)`, `flush_pressed(slot)`, `confirm_pressed`, `cancel_pressed` | `src/ui/tutorial/ConveyorStrip.tscn` (moves) |
| `O2Gauge` | `Control` | `Frame` (`Panel`), `Cells` (`HBoxContainer` or a `TextureProgressBar`), `ValueLabel`, `DrainChevrons`, `WarningBanner` | - | `O2Gauge` (chrome), part of `HudPainter` |
| `LedgerGauge` | `Control` | `Tube` (`Panel`), `Gold` (`ColorRect`), `Ghost` (`TextureRect` hatch), `Unknown` (`TextureRect`), `PaceTicks` (`Control`), `Figures` (`Label`), `DiveBells` (`HBoxContainer`), `Stamp` (`Label` `QUOTA MET`) | - | `LedgerPainter`, `QuotaGauge` |
| `SideMeters` | `Control` | `Left` (`O2Gauge`, `DepthTrack`, `StratumLabel`), `Right` (`LedgerGauge`, `Backpack` with 3 `BackpackSlot`, `PowerCellRack`, `ToolHand` with 3 `ToolSlot`). The one HUD scene: the dive screen and the first lesson instance it. | `loot_tapped`, `power_cell_tapped`, `tool_tapped`, `tip_shown`, `tip_hidden` | part of `HudPainter` |
| `BackpackSlot` | `Button` | `Well` (`Panel`), `Relic` (`TextureRect`), `CountLabel` (`xN` for Lost Loot), `SelectRing` | `pressed` | part of `HudPainter`, `SideMeters` |
| `ToolSlot` | `Button` | `Icon`, `NameLabel`, `EmptyLabel` (`No tools`) | `pressed` | `TrayPainter`, `ChromeButton` |
| `ChipStrip` | `HBoxContainer` | `Chip` children (`Label` with the `Chip` theme variation), `HintLabel` | - | `PreviewPainter` |
| `TooltipPanel` | `PanelContainer` | `Title` (`Label`), `Body` (`Label`) | - | `TooltipPainter` |
| `CodexCard` | `Button` | `Sprite` (`TextureRect`, silhouette when unfound), `NameLabel`, `NewTag` | `pressed` | new |
| `PickCard` | `Button` | `Icon`, `TitleLabel`, `BodyLabel`, `TierTag` | `pressed` | `RewardArt`, `OfferOverlay` |
| `DepthTrack` | `Control` | `Track`, `Marker`, `ValueLabel` | - | `DepthTrack` (chrome) |
| `PlayColumn` | `Control` | keeps `src/ui/tutorial/PlayColumn.tscn` nodes: `TerrainMap` and `TileMap` (`TileMapLayer`), `CharacterView`, submarine. Ledge positions come from the TrenchLayout presenter. | `row_tapped(row, column)` | `TrenchPainter` |
| `CharacterView` | `Node2D` | `Sprite` (`AnimatedSprite2D`, 32x38 frames), `Bubbles` (particles at the helmet). Plays the state map of [ART_BIBLE.md](ART_BIBLE.md) section 5.2 with scripted tweens, no physics. | - | the drawn diver |
| `CoachOverlay` | `Control` | keeps `src/ui/tutorial/CoachOverlay.tscn` nodes | `dismiss_pressed`, `skip_pressed` | `TutorialPainter` |

### 3e. InputMap

All game keys are `InputMap` actions in `project.godot` `[input]`. Add them with the MCP input map tools (section 3l). The names follow GDD section 7.4. Two names are added: `pause` and `archive_all`.

| Action | Default key | Context | Remappable | Effect |
| :--- | :--- | :--- | :-: | :--- |
| `slot_1` to `slot_5` | 1 to 5 | Dive | yes | Select the card in that slot |
| `preview_up`, `preview_down` | Up, Down | Dive | yes | Move the preview along the reachable tiles |
| `confirm` | Enter | Dive | yes | Commit the preview |
| `cancel` | Esc | Dive | yes | Drop preview and selection. With no selection the Dive screen emits `pause_requested`. |
| `flush` | F | Dive | yes | Flush the selected card (Slots 3-5) |
| `add_power_cell` | B | Dive | yes | Spend 1 Power Cell on the selected card |
| `tools` | G | Dive | yes | Move focus to the tool hand |
| `cycle_backpack` | Tab | Dive | yes | Cycle the selected backpack relic |
| `pause` | P | Dive | yes | Open Pause (designer's call: a second key, so Esc keeps one job per context) |
| `archive_all` | A | Sorting Bench | yes | Archive All (GDD section 7.3) |
| `ui_up`, `ui_down`, `ui_left`, `ui_right`, `ui_accept`, `ui_cancel`, `ui_focus_next` | engine defaults | All other screens, tool hand, tray | no (designer's call) | Focus moves, activate, back |

| # | Input rule | Check |
| :-: | :--- | :--- |
| 1 | Screens read input only in `_unhandled_input(event)` with `event.is_action_pressed(&"<action>")`. Buttons use their `pressed` signal and focus. | A grep test fails on `Input.is_key_pressed`, `KEY_` and `InputEventKey` in `src/ui`, except in `SettingsScreen.gd` (remap capture). |
| 2 | No script polls keys in `_process`. | Same grep test fails on `Input.is_action_pressed` inside `src/ui`. |
| 3 | No pixel hit tests. `TapRouter.screen_tap` and `UiMetrics.*_hit` go away with the legacy shell (backlog R-27). Mouse input comes through `Button.pressed` and `PlayColumn.row_tapped`. | Backlog test |
| 4 | Remap: `Profile` stores each action's events as dictionaries. At start `ProfileHost` applies them with `InputMap.action_erase_events` and `InputMap.action_add_event`. A key already in use in the same context is refused with "Key already used by <action>". | `proposed:tests/unit/ui/test_input_map.gd` (REQ-UI-012) |

### 3f. Theme

One `Theme` at `proposed:src/ui/theme/main_theme.tres`. Set it as the project theme (`gui/theme/custom`; verify in the 4.7 docs before use) and on `Shell`. No `add_theme_*_override` in screen or component code after M4. A component may use a type variation by name.

| Type variation | Base type | Font and size | Look |
| :--- | :--- | :--- | :--- |
| `TitleLabel` | `Label` | Press Start 2P, 16 or 32 px | Ink on dark |
| `CaptionLabel` | `Label` | Silkscreen, 8 or 16 px, small caps | Ink or dim |
| `NumberLabel` | `Label` | Atkinson Hyperlegible Bold, tabular digits, 9-20 px | Ink |
| `ParchmentLabel` | `Label` | Silkscreen | Parchment ink |
| `BrassPanel` | `PanelContainer` | - | Dark brass plate, bright rim |
| `ParchmentPanel` | `PanelContainer` | - | Parchment card |
| `GlassWell` | `Panel` | - | Brass-rimmed glass well |
| `BrassButton` | `Button` | Silkscreen | Brass; pressed and toggled are `gold` (`ACTIVE_FILL`) |
| `ChromeButton` | `Button` | Silkscreen | Glass chip with an icon |
| `HatchButton` | `Button` | - | Deck hatch under Slots 3, 4 and 5 (flush); the Slot 5 hatch has a lamp for +1 Power Cell |
| `Chip` | `Label` | Atkinson | Preview chip |
| `StatusLabel` | `Label` | Silkscreen | Refusal, empty and error lines |
| `Stamp` | `Label` | Press Start 2P | `QUOTA MET`, `SURFACED!`, `BLACKOUT!` |

| Item | Rule |
| :--- | :--- |
| Fonts | `assets/fonts/Silkscreen-Regular.ttf`, `assets/fonts/Silkscreen-Bold.ttf`, `assets/fonts/PressStart2P-Regular.ttf`, `assets/fonts/AtkinsonHyperlegible-Bold.ttf`. All SIL OFL. They ship in the export. The Web build has no system fonts. Every UI string must draw with these four faces. |
| Pixel faces | Silkscreen and Press Start 2P draw unsmoothed at exact sizes. Set antialiasing off in the font import or in a `FontVariation`; verify in the 4.7 docs before use. |
| Number face | `proposed:src/ui/theme/number_font.tres` is a `FontVariation` on Atkinson with the tabular-digits OpenType feature. `UiKit.number_font()` builds the same thing in code today. |
| Palette tokens | `proposed:src/ui/theme/Palette.gd` holds the colour constants that `UiKit.gd` lines 10-28 hold today (`INK`, `DIM`, `PANEL`, `PANEL_EDGE`, `GOOD`, `WARN`, `BAD`, `GOLD`, `BRASS_*`, `VERDIGRIS`, `PARCHMENT*`, `GLASS`, `ACTIVE_FILL`, `DOT_COLOURS`) and the one `TEXT_PAIRS` list (REQ-UI-014). `DOT_COLOURS` become the tier colours of [ART_BIBLE.md](ART_BIBLE.md) section 6.1 (1-dot `current`, 2-dot `sage`, 3-dot `amber`, 4-dot `gold`, 5-dot `parchment`; numeral in `ink`). At M4 the values change to the 16 colours of [ART_BIBLE.md](ART_BIBLE.md) section 2.1, read from the same table as `scripts/art/`, and `TEXT_PAIRS` becomes the pair list of ART_BIBLE section 2.4. |
| Sync test | A test reads `main_theme.tres` and checks that each theme colour is a `Palette` token and each text pair is in `TEXT_PAIRS`. |
| Glyphs | ASCII only in UI strings. Icons are textures or drawn shapes. `tests/unit/ui/test_ui_text_is_font_safe.gd` stays a gate (REQ-ART-006). |

### 3g. Painter-to-scene migration map

Each painter goes when its replacement scene shows correctly in an MCP runtime screenshot. A legacy test of the painter may be deleted with it. Delete the file in the same commit as its last caller.

| File | Lines | Replaced by | Milestone |
| :--- | :-: | :--- | :-: |
| `src/ui/draw/AtmospherePainter.gd` | 85 | `Shell/Backdrop` (`AbyssBackdrop.tscn`) layers from `StratumView` (a presenter built from `StratumDef`); light shafts and snow as `GPUParticles2D` or `CPUParticles2D` (Web: prefer CPU; verify in the 4.7 docs before use) | M5 |
| `src/ui/draw/BadgePainter.gd` | 112 | `Tile/Ledge`, `Tile/Glyph` and `RelicTile/TierBadge` textures from `TileView` (a presenter built from `TileDef` and `TierDef`) | M5 (sprites from M4) |
| `src/ui/draw/CardArt.gd` | 64 | `Cartridge/ToolArt` texture (48 px) from `CardView` (a presenter built from `CardDef`) | M5 |
| `src/ui/draw/ConveyorPainter.gd` | 87 | `ConveyorStrip.tscn` with 5 `Cartridge.tscn` | M5 |
| `src/ui/draw/HudPainter.gd` | 107 | `DiveScreen/SideMeters`: `O2Gauge`, `Backpack` of `BackpackSlot`, `DrainLabel`, `PowerCells` | M5 |
| `src/ui/draw/LedgerPainter.gd` | 152 | `LedgerGauge.tscn`, used on Dive, Bench, blackout panel and Stratum Result (GDD section 7.2) | M5 |
| `src/ui/draw/PreviewPainter.gd` | 58 | `ChipStrip.tscn` plus `ConveyorStrip/ConfirmButton` and `CancelButton` | M5 |
| `src/ui/draw/RewardArt.gd` | 35 | `PickCard/Icon` textures (tool icon, Max O2, Power Cell Slot, Level II) | M5 |
| `src/ui/draw/TilePainter.gd` | 93 | `Tile.tscn` | M5 |
| `src/ui/draw/TooltipPainter.gd` | 16 | `TooltipPanel.tscn` plus `Tile/Ring` | M5 |
| `src/ui/draw/TrayPainter.gd` | 56 | `ToolHand` of 3 `ToolSlot.tscn`, `PowerCells` buttons | M5 |
| `src/ui/draw/TrenchPainter.gd` | 109 | `PlayColumn.tscn` (two `TileMapLayer`s, already used by the 1280x720 shell) | M5 |
| `src/ui/draw/TutorialPainter.gd` | 55 | `CoachOverlay.tscn` (already a scene) | M5 |
| `src/ui/draw/UiKit.gd` | 352 | `main_theme.tres` (StyleBoxes, fonts, sizes) and `Palette.gd` (colours, `TEXT_PAIRS`, `DOT_COLOURS`) | M4 |
| `src/ui/tutorial/chrome/BeltDeck.gd` | 57 | `ConveyorStrip/BeltDeck`: a `TextureRect` with a scrolling texture, or keep as a small `_draw` Control (designer's call) | M5 |
| `src/ui/tutorial/chrome/ChromeButton.gd` | 86 | `ChromeButton` theme variation on `Button` with an `icon` texture | M4 (variation), M5 (callers) |
| `src/ui/tutorial/chrome/ChromeGlyph.gd` | 23 | `TextureRect` with a 16 px glyph sprite | M5 |
| `src/ui/tutorial/chrome/ChromeStyle.gd` | 72 | `GlassWell` and `BrassPanel` StyleBoxes in `main_theme.tres` | M4 |
| `src/ui/tutorial/chrome/ConvoyCard.gd` | 81 | `Cartridge.tscn` | M5 |
| `src/ui/tutorial/chrome/DepthTrack.gd` | 38 | `DepthTrack.tscn` | M5 |
| `src/ui/tutorial/chrome/O2Gauge.gd` | 88 | `O2Gauge.tscn` | M5 |
| `src/ui/tutorial/chrome/QuotaGauge.gd` | 56 | `LedgerGauge.tscn` (merged with `LedgerPainter`) | M5 |

Other drawn Controls in `src/ui/tutorial`: `ShaftAtmosphere.gd` (50), `TerrainRim.gd` (116) and `SubmarineArt.gd` (60) become sprites from the ansimuz pack and Sprite Fusion at M4 and lose their `_draw` at M5.

### 3h. Save and Profile

| Item | Rule |
| :--- | :--- |
| Files | `user://run.json` (run save) and `user://profile.json` (profile save). On Web `user://` is browser storage (REQ-SAVE-001). |
| Format | JSON through `JSON.stringify` and `JSON.parse_string`. JSON numbers come back as `float`: the schema classes cast each field. `StringName` values are written as strings. |
| Code | `proposed:src/save/SaveStore.gd` does file IO. `proposed:src/save/RunSave.gd` and `proposed:src/save/ProfileSave.gd` convert `RunSession` and `ProfileData` to and from `Dictionary`. Both are `RefCounted` and need no scene tree. |
| Atomic write | Write `<name>.json.tmp`, close the file, then rename it over `<name>.json` with `DirAccess.rename_absolute`. Rename over an existing file on Web: verify in the 4.7 docs before use. If rename fails, keep the old file and emit `save_failed`. |
| Version | Each file has `"version": 1` as its first field. `SaveStore` has one migration function per old version. |
| Corrupt file | Parse error, missing field or wrong type: do not load. Rename the file to `<name>.json.corrupt` (keep it for a bug report). Title shows one error line and Continue is disabled. New Run works (REQ-SAVE-005, GDD section 7.3). |
| Newer version | Do not load and do not overwrite. Title shows "Save is from a newer version". For the profile: play with defaults in memory and write nothing this session (designer's call). |
| Save points | Dive start, Bench open, each Bench Confirm, stratum end, quit (REQ-SAVE-001). Delete `run.json` when Run End opens (REQ-SAVE-003). |
| Old file | On first start with no `profile.json`, read the Training flag once from `user://tutorial.cfg` (today's `TutorialProgress`), then stop using it. |

Run save fields (`run.json`):

| Field | Type | Notes |
| :--- | :--- | :--- |
| `version` | int | 1 |
| `point` | string | `dive_start`, `bench`, `stratum_end` |
| `run_seed`, `stratum_seed` | int | Stratum seed comes from run seed and stratum number (GDD section 9) |
| `rng_state` | int | `RandomNumberGenerator.state` at the save point, so the same actions give the same results (REQ-SAVE-002) |
| `stratum_index`, `dives_used`, `stratum_ap`, `run_ap` | int | - |
| `trench` | array of tile dicts | `kind`, `tier`, `relic_id`, `points`, `revealed`, `points_known`, `current_dir`, lanes for forks |
| `lost_loot` | array of relic dicts | `relic_id`, `tier`, `points` |
| `belt` | array of string | card IDs in slot order; length is `BELT_SIZE` |
| `card_levels` | dict | card ID to 1 or 2 |
| `max_o2`, `power_cells`, `power_cell_cap` | int | lasting upgrades and current cells |
| `tool_hand` | array of string | up to 3 tool IDs |
| `bench` | dict or null | only when `point` is `bench`: rows (relic, decision, tray options, pick) |
| `found_this_run`, `codex_new_this_run` | array of string | for the Run End screen |
| `picks_earned_this_run` | array of dict | `source` and `count` |
| `training_lesson` | int | 0 for a normal run |

Profile save fields (`profile.json`):

| Field | Type | Notes |
| :--- | :--- | :--- |
| `version` | int | 1 |
| `codex_relics` | dict | relic ID to `{ "found": bool, "new": bool }` |
| `codex_strata` | dict | stratum ID to `{ "found": bool, "new": bool }` |
| `unlocked_tools` | array of string | starts with the 3 starter tools |
| `archive_picks_unspent` | int | - |
| `relic_types_carry` | int | the odd new relic type that carries to the next run |
| `first_clear` | dict | `{ "stratum_3": bool, "stratum_5": bool }` |
| `training_done`, `lessons_done` | bool, int | - |
| `settings` | dict | `master`, `music`, `sfx` (linear 0-1), `screen_shake`, `motion` (bool) |
| `input_map` | dict | action name to an array of event dicts (`type`, `keycode` or `physical_keycode`); exact event fields: verify in the 4.7 docs before use |

### 3i. Audio

| Item | Rule |
| :--- | :--- |
| Buses | `Master`, `Music`, `Sfx`, `Ambient` (child of `Music`, designer's call). Store the layout in `proposed:assets/data/audio_bus_layout.tres` and set it as the project default bus layout (verify the setting name in the 4.7 docs before use). |
| Volumes | Settings sliders set the bus volume from a linear value (REQ-AUDIO-005). The values live in the profile. |
| SFX bank as data | One `SfxDef` per GDD section 8.3 event (25). `Audio.play_sfx(event)` finds the def. Until real files exist, `SfxBank` recipes fill the `stream` (an `AudioStreamWAV` built at load). |
| Cue names | `FeedbackCues` uses `int` constants today. The target uses the `StringName` event names of `SfxDef`. `TurnReport` cues map to events in a presenter, not in `AudioHost`. |
| Player pool | `AudioHost` owns the pool of `AudioStreamPlayer` nodes as children in `proposed:src/audio/AudioHost.tscn` (named `Sfx1` to `Sfx6`, `Heartbeat`, `AmbientA`, `AmbientB`, `Music`), not created in code. |
| Ambient | One loop per stratum (`StratumDef.ambient_loop`). Crossfade between `AmbientA` and `AmbientB` on a stratum change (REQ-AUDIO-002). |
| Music | From the ansimuz pack. The files are not in the repo (GDD section 11.1, question 3). A missing file is not an error (REQ-AUDIO-003). Settings > Credits shows the credit line from the pack's license file. |
| Haptics | `SfxDef.haptic_ms`. `Input.vibrate_handheld` stays in `AudioHost` only. |
| Voices | None (REQ-AUDIO-004). |

### 3j. Rendering and Web

| Setting | Value | Status |
| :--- | :--- | :--- |
| Renderer | GL Compatibility (`renderer/rendering_method="gl_compatibility"`) | met |
| Base size | 1280x720 (`window/size/viewport_width`, `viewport_height`) | met |
| Stretch mode | `canvas_items` | met |
| Stretch aspect | `expand` today. `keep` gives black bars and a fixed 16:9 frame. Open question 2. | decide at M3 |
| Scale mode | `integer` keeps whole pixel scale (`window/stretch/scale_mode`; verify in the 4.7 docs before use) | M4 |
| Texture filter | Nearest (`default_texture_filter=0`) | met |
| Pixel snap | `rendering/2d/snap/snap_2d_transforms_to_pixel=true` and `snap_2d_vertices_to_pixel=true` (verify in the 4.7 docs before use) | M4 |
| 1:1 sprites | Every sprite draws at its native size (GDD section 8.1) and scale 1 (REQ-ART-001). No Control scales a stage. The legacy `_fit_stage` goes (backlog R-15). | M3, M4 |
| Web threads | Single thread (`variant/thread_support=false` in `export_presets.cfg`). No code may need threads. | met |
| Web fonts | Only the 4 embedded faces. ASCII-only UI text. | met (test exists) |
| Web export | `scripts/export_web.sh`. The export excludes `addons/*`, `tests/*`, `docs/*`, `scripts/*`. | met; add `src/dev/*` (R-31) |

### 3k. Test strategy

| Level | Folder | What it proves | Rule |
| :--- | :--- | :--- | :--- |
| Unit (core) | `tests/unit/core` | Rules, with no scene tree | Welcome for every REQ in SPEC.md areas LOOP, BELT, CARD, TILE, RELIC, BENCH, TOOL, RUN, CODEX, SAVE. Not required. |
| Data | `proposed:tests/unit/data` | Every `.tres` loads, validation catches a broken file, values match the GDD tables | Welcome: one test per table |
| Presenter | `tests/unit/ui` | View models return the labels, colours and flags of GDD section 7 | Existing tests stay green. A test of legacy UI may be deleted with that UI. |
| Scene smoke | `tests/unit/ui/test_scenes_smoke.gd` and `proposed:tests/unit/ui/scenes/test_<screen>_scene.gd` (one per screen, one per component) | The scene loads, the named nodes of section 3d exist, every listed signal exists and connects, `show_state` with a hand-built model has no error | Optional. The proof for a screen (REQ-UI-001) and the shell (REQ-UI-002) is an MCP runtime screenshot plus the owner demo. |
| Architecture | `proposed:tests/unit/test_layers.gd` | No `extends Node` or `Control` in `src/core`; no `load(`, `preload(` or `Resource` in `src/core`; no autoload names outside `Shell.gd`; no core, data, session or save `class_name` in screens or components (section 3c rule 5); no raw key code in `src/ui` | Gate G0 |
| Full run | `tests/unit/ui/test_full_run.gd` | A scripted bot plays Title to Run End (REQ-UI-018) | M7 |

| Rule | Detail |
| :--- | :--- |
| Naming | A new test for core logic should have a name with `req_<area>_<nnn>` in lowercase (SPEC.md "Suggested test names for core logic"). Example: `test_req_belt_001_belt_size_constant_is_five`. |
| Policy | There is no TDD requirement and no test-count gate ([decision 0009](DECISIONS/0009-testing-policy.md)). The existing suite stays green. A legacy UI test may be deleted together with the UI it tests. |
| Headless runs | Set `GODOT_MCP_RUNTIME=0` for every run of the Godot binary that is not an MCP playtest: `scripts/run_tests.sh`, `scripts/export_web.sh`, the balance sweep, `proposed:scripts/gates.sh` (`docs/GATES.md`), and CI. |
| Isolation | Tests never touch the real `user://` files. `SaveStore` takes a base path; tests pass a temp folder. `progress_path` in `Main.gd` is today's pattern. |
| Evidence | One 1280x720 screenshot per screen per milestone demo in `proposed:docs/evidence/<milestone>/` (REQ-UI-022). Take them with the MCP screenshot tool in a playtest, or with `src/dev/Lesson1Stills.gd` and `DemoDriver` `--shots`. |

### 3l. Godot MCP Toolkit use

Source: the toolkit README (<https://github.com/NPGameDev/godot-mcp-toolkit>, read on 2026-12-02) and [SETUP.md](SETUP.md) section 2 (the tool names that these docs use). The tool list is authoritative only in the toolkit's tool reference (<https://github.com/NPGameDev/godot-mcp-server/blob/main/docs/tool-reference/README.md>). Call `discover_tools` before the first use of a tool group.

| Task | Use | Notes |
| :--- | :--- | :--- |
| Create or edit a scene | Scene and node tools (`scene_open`, `node_get_property`, `node_set_property` in batch mode, `editor_save_scene`) | Node paths are relative to the edited scene root. Save after each scene. |
| Folders | `folder_create` | For the new folders of section 3a |
| Resources (`.tres`) | Resource tools from `discover_tools` | Content rows of section 3b, `main_theme.tres`, bus layout |
| InputMap | Input map tools | Section 3e list |
| Autoloads | Autoload tools | Section 3c, in the order `Profile`, `Audio`, `Run` (designer's call: `Run` may read `Profile` at start) |
| Project settings | `project_get_settings`, `project_set_setting` | Section 3j |
| TileSet and TileMapLayer | Tilemap tools | `assets/tiles/trench_tileset.tres`; never renumber atlas IDs (`TrenchTileset.gd`) |
| Playtest and screenshots | `game_start`, runtime tools, `editor_get_console` | Evidence for section 3k |
| Review session | The owner starts the server with `GODOT_MCP_READ_ONLY=1` in the client config | Hides all mutating tools. The builder cannot set it from a session; the S0-02 probe uses read-only calls instead. |

| # | Rule |
| :-: | :--- |
| 1 | Use the MCP for every `.tscn`, `.tres` and `project.godot` change when the editor runs. |
| 2 | The builder may hand-write a `.tscn` or `.tres` only when the MCP is not available or has no tool for the change. Then it runs `godot --headless --import` with `GODOT_MCP_RUNTIME=0`, runs the scene's smoke test, and logs the file, the reason and the date in `docs/BUILD_NOTES.md`. |
| 3 | Scripts (`.gd`) may be written as files. Validate them with the MCP script validation tool or with `scripts/run_tests.sh`. |
| 4 | Switch off the toolkit's update check and self-update for reproducible builds. |
| 5 | Do not edit a scene in the editor while the MCP edits it (toolkit "Known limitations"). |

## 4. Godot best-practices checklist

Pages are in the official best-practices index: <https://docs.godotengine.org/en/stable/tutorials/best_practices/index.html>. Page titles are cited from memory. Read the 4.7 version of each page before the milestone that fixes the item.

| # | Item | Page | Status |
| :-: | :--- | :--- | :--- |
| 1 | Rules live in plain objects (`RefCounted`), not in nodes. | Node alternatives | Met (`src/core`) |
| 2 | A scene is self-contained: it does not reach up the tree or into siblings. | Scene organization | Partly met. `TutorialLesson1` reaches into children by long paths. M3 fixes with section 3d. |
| 3 | Signals go up, calls go down. Dependencies are injected by the parent. | Scene organization | Partly met (`ConveyorStrip`, `PlayColumn`, `CoachOverlay` emit signals). M3. |
| 4 | Reusable UI is a scene, not a script that builds nodes in code. | Scenes versus scripts | Not met (6 legacy screens, 16 `.new()` sites, 22 painters). M3 and M5. |
| 5 | Autoloads only for state that must outlive scene changes; at most a few; no game logic inside. | Autoloads versus regular nodes | Met (no autoloads yet; rule applies from M3, which adds three thin hosts, section 3c). |
| 6 | Content is data in `Resource` files that the Inspector can edit. | Data preferences | Partly met (`LevelData`, tileset). M3. |
| 7 | Typed IDs and lookups use the right container (`StringName` keys, packed arrays for numbers). | Data preferences | Not met (`String` IDs in `Gadgets.gd`). M3. |
| 8 | Objects talk through a small public API, not through each other's fields. | Godot interfaces | Partly met (presenters). M3 (rules in section 3c). |
| 9 | A clear folder layout by feature and layer; one class per file; `class_name` on shared types. | Project organization | Met for `src/core`; M3 for the new folders of section 3a. |
| 10 | Input goes through `InputMap` actions and `_unhandled_input`, not raw key codes. | Not a best-practices page: see the InputMap docs | Not met. M3. |
| 11 | One `Theme` resource styles the UI. No per-node overrides. | Not a best-practices page: see the GUI skinning docs | Not met (39 overrides). M4. |
| 12 | Assets and imports are in the repo with their `.import` files; the build does not depend on the editor cache. | Project organization | Met (`.import` files are tracked). |
| 13 | Scenes have a root that matches their role (`Control` for UI) and named children for every part the owner edits. | Scene organization | Partly met (tutorial scenes). M3 and M5. |
| 14 | Previews use the same code as the real action. | Godot interfaces | Met (`TurnMachine.simulate`). Keep. |

## 5. Refactor backlog

Ordered by milestone. Milestones are the ones of [SPEC.md](SPEC.md) and `docs/ROADMAP.md`. "Guard" is the check that shows the gap is closed: a test, a gate check, or evidence (an MCP runtime screenshot plus the owner demo).

| ID | Gap | Evidence | Target | Milestone | Risk | Guard |
| :--- | :--- | :--- | :--- | :-: | :--- | :--- |
| R-01 | Headless runs must set `GODOT_MCP_RUNTIME=0` | Before the docs branch no script set it. The docs branch sets it in `scripts/run_tests.sh`, `scripts/export_web.sh`, `scripts/gates.sh` and `.github/workflows/tests.yml`. | Slice S0-01 confirms it (G0 check 3). Slice S0-03 documents it in the sweep command (header of `scripts/balance_sweep.gd`). | M0 | Low. A headless run can take the MCP runtime slot. | Gate G0 greps the scripts |
| R-02 | Suite not yet run with Godot 4.7.2 | No Godot 4.7.2 binary was found when this file was written | Install Godot 4.7.2 and run `scripts/run_tests.sh` once. Record the version and the result. | M0 | Low | Gate G0 (suite green) |
| R-03 | No layer test | Only a manual rule in `src/core/README.md` | `proposed:tests/unit/test_layers.gd` (section 3k) | M0 | Low | The test itself |
| R-04 | Old identifiers | `batteries` 87, `Gadget` 64, `Workbench` 34, `LevelConfig` 21, `research_points` 17, `is_ruin_stack` 9, `SPARE_O2_CANISTER` 8 hits in `src` | v2 names of GDD section 12.1 (Power Cell, Tool, Sorting Bench, stratum, AP, Lost Loot, Spare Tank). Rename tests too. | M1 | Medium: large diff. Rename one name at a time, tests green after each; one commit per slice. | A grep test for the old names in `src` |
| R-05 | Suit Modules still exist | `src/core/SuitModules.gd`, 13 hits | Delete (ADR [0003](DECISIONS/0003-remove-modules.md)) | M1 | Low | REQ-BENCH-005 test |
| R-06 | No `BELT_SIZE` constant | 0 hits for `BELT_SIZE` in `src` | `ConveyorState.BELT_SIZE := 5`, later `StartValues.belt_size` | M1 | Low | REQ-BELT-001 test |
| R-07 | `Direction` is a class for two `int` constants | `src/core/Direction.gd` (7 lines), 124 uses in `src` and `tests` | Keep the file. Add `enum Dir { UP = -1, DOWN = 1 }` and type new parameters with it. Do not churn the 124 uses. | M1 | Low | Existing movement tests |
| R-08 | Project name is old | `project.godot` line 13 `config/name="Trench Shift"` | `No Oxygen Included` | M1 | Low (user folder name may change with it; verify in the 4.7 docs before use) | Layer test reads the setting |
| R-09 | `GameSession` is in `presenters/` and does too much | `src/ui/presenters/GameSession.gd`, 323 lines: seed, `RunLoop`, planner, tutorial, brief, screen enum, bench | `proposed:src/session/RunSession.gd` (state and intents) plus `proposed:src/session/RunFlow.gd` (GDD section 3.1 states). `DemoBot` moves with it. | M2 | Medium: many tests use `GameSession`. Move first, split second. | `tests/unit/ui/test_game_session.gd` moves and stays green |
| R-10 | Only persistence is `ConfigFile` for the tutorial | `src/ui/presenters/TutorialProgress.gd` line 8 | `proposed:src/save/` JSON saves (section 3h) | M2 | Medium: Web storage behaviour | REQ-SAVE-001 to REQ-SAVE-005 tests |
| R-11 | Strata are a formula | `src/core/LevelConfig.gd` lines 20-31 (`12 x dives - 4`, `DIVE_CYCLE`) | Stratum table of GDD section 5.9 in core at M2; moves to `StratumDef` files at M3 | M2 | Low | REQ-RUN-002 test |
| R-12 | Two shells | `project.godot` line 15 boots `TutorialLesson1.tscn`; `src/ui/tutorial/TutorialLesson1.gd` lines 13 and 421 change scene to `Main.tscn` | One `Shell.tscn` (section 3d) as main scene | M3 | High: the boot path changes. Keep `TutorialLesson1` parts as Dive screen components. | REQ-UI-001 and REQ-UI-002 evidence (runtime screenshots) |
| R-13 | Screen enum has 4 values | `src/ui/presenters/GameSession.gd` lines 11-14 | 8 `StringName` screen IDs (section 3d) | M3 | Low | REQ-UI-001 evidence |
| R-14 | No autoloads | `project.godot` has no `[autoload]` | `Run`, `Profile`, `Audio` (section 3c) | M3 | Medium: global state can leak between tests. Tests use the `RefCounted` objects. | Layer test (autoload names only in `Shell.gd`) |
| R-15 | 270x480 legacy stage scaled to fit | `src/ui/UiMetrics.gd` line 7; `src/ui/Main.gd` `_fit_stage` | Boot no longer reaches `Main`. Files deleted at M5 with R-27. | M3 | Medium | REQ-UI-002 evidence; REQ-ART-001 evidence at M4 |
| R-16 | Raw mouse input, no keyboard | 6 `_gui_input` sites (section 2.2); no `[input]` section | InputMap actions of section 3e; `_unhandled_input` only | M3 | Medium: every screen needs a keyboard path | REQ-UI-012 evidence; layer check greps raw keys; REQ-UI-020 at M7 |
| R-17 | No content `Resource` data | 3 `.tres` files; tables as constants in `Gadgets.gd`, `ConveyorState.gd`, `Treasure.gd`, `ChunkLibrary.gd` | Section 3b classes and files; `GameContent` into core | M3 | High: touches every core class. Do one table per commit. | `proposed:tests/unit/data` tests; all core tests |
| R-18 | String IDs | `src/core/Gadgets.gd` lines 7-24; `src/core/ConveyorState.gd` lines 9-13 | `StringName` IDs from `ToolDef` and `CardDef`; effects keyed by ID in core | M3 | Medium | REQ-TOOL-001 test |
| R-19 | `LevelData` and `BackdropLayer` (Resources) live in presenters | `src/ui/presenters/LevelData.gd`, `src/ui/presenters/BackdropLayer.gd` | Move to `proposed:src/data/`. `LevelReader` and `TrenchTileset` stay in presenters (`LevelReader` is the one scene-aware presenter). | M3 | Low. Moving a script can break `.tres` references; use the editor move or MCP and check the `uid`. | `tests/unit/ui/test_level_authoring.gd` |
| R-20 | Stratum Brief still exists | `src/ui/BriefOverlay.gd`, `src/ui/presenters/LevelBrief.gd`, `GameSession.gd` line 48 | Delete (GDD section 7.1). Retire `tests/unit/ui/test_level_brief.gd` after its replacement screen shows in a runtime screenshot. | M3 | Low | REQ-UI-001 evidence |
| R-21 | Scene smoke tests use the legacy shell | `tests/unit/ui/test_scenes_smoke.gd` loads `Main.tscn` at lines 16, 306, 316, 604 | One runtime screenshot per screen and component (section 3k). A smoke test is welcome. | M3 | Low | REQ-UI-001 evidence |
| R-22 | UI built in code | `Main.gd` creates 6 screens with `.new()`; 16 Control `.new()` sites | Screens and components as scenes (section 3d) | M3 (screens), M5 (visuals) | Medium | Runtime screenshots; owner demo |
| R-23 | No `Theme` | 39 `add_theme_*` calls; `theme_override_*` in `src/ui/tutorial/CoachOverlay.tscn`; colours in `UiKit.gd` lines 10-28 | `main_theme.tres`, `Palette.gd` (section 3f) | M4 | Low | REQ-UI-014 test; runtime screenshot of the theme |
| R-24 | Fonts loaded by path at run time | `src/ui/draw/UiKit.gd` lines 84-101 | Theme fonts and `number_font.tres` | M4 | Low | `tests/unit/ui/test_ui_text_is_font_safe.gd` |
| R-25 | Pixel snap and integer scale not set | `project.godot` `[rendering]` has only the filter and renderer | Section 3j settings | M4 | Low | REQ-ART-001 evidence |
| R-26 | Painters | 14 files in `src/ui/draw` (1381 lines), 8 in `src/ui/tutorial/chrome` (501 lines), 18 `_draw` functions, about 200 `draw_*` calls (commands in section 2.2) | Section 3g map | M5 | High: visual regressions. One component per commit with a screenshot. | Runtime screenshot per component; `tests/unit/ui/test_ledger_painter.gd` may go with the painter |
| R-27 | Legacy screens and pixel hit tests | `src/ui/GameScreen.gd` (308 lines), `IntermissionScreen.gd`, `WorkbenchScreen.gd`, `ResultScreen.gd`, `OfferOverlay.gd`, `Main.gd`, `UiMetrics.gd`; `TapRouter.screen_tap` uses `UiMetrics.confirm_hit` | Delete. Keep the logical parts of `TapRouter` (`trench_tap`, `tray_tap`, `loot_tap`) as a presenter. | M5 | Medium: the screens go with their legacy UI tests. The remaining suite stays green. | Gate G0 (suite green); owner demo |
| R-28 | Balance sweep runs levels, not strata | `scripts/balance_sweep.gd` (output per level 0-3) | Sweep per stratum from `StratumDef`, plus `BELT_SIZE` 4 | M6 | Low | REQ-RUN-009, REQ-BELT-010 tests |
| R-29 | Feedback audio built in code | `src/ui/Feedback.gd` lines 12 and 24-30 create 7 `AudioStreamPlayer`s on the Master bus | `Audio` autoload with `AudioHost.tscn` and buses (section 3i) | M7 | Low | REQ-AUDIO-001 evidence (owner demo) |
| R-30 | SFX are 14 synthesised recipes with `int` cues | `src/ui/audio/SfxBank.gd` lines 14-29; `src/ui/presenters/FeedbackCues.gd` lines 7-20 | 25 `SfxDef` files with `StringName` events; recipes stay as the fallback stream | M7 | Low | REQ-AUDIO-001 evidence (owner demo) |
| R-31 | Dev drivers ship in the Web build | `export_presets.cfg` exclude filter has no `src/dev/*` | Add `src/dev/*` to the exclude filter, or gate it behind a feature tag | M7 | Low. `--demo` in `Main.gd` needs `DemoDriver`; move the flag to the dev build. | REQ-UI-021 manual check |

## 6. Open questions

| # | Question | Default in this file | Owner |
| :-: | :--- | :--- | :--- |
| 1 | GDD section 7.4 names the Power Cell action `add_power_cell`. A shorter name `add_cell` is possible. | `add_power_cell`, to match the GDD. Change both files together if the owner wants `add_cell`. | Designer's call |
| 2 | Stretch aspect `expand` (more backdrop on wide windows) or `keep` (fixed 16:9 with bars)? | Keep `expand`; the backdrop covers the extra area. | Designer's call |
| 3 | `pause` on P as a second key, or Esc only (through `cancel` with no selection)? | Both: Esc through `cancel`, P through `pause`. | Designer's call |
| 4 | Are `ui_*` actions remappable? | No. Only the game actions of section 3e are. | Designer's call |
| 5 | Newer-version profile: play with defaults and never write, or ask the player? | Defaults, no write, an error line on Title. | Designer's call |
| 6 | M2 needs stratum data before M3 brings the data layer. | A core table at M2 that moves to `StratumDef` at M3 (R-11). This is one extra move. | Builder, at M2 pre-flight |
| 7 | `BeltDeck` stays a small `_draw` Control or becomes a texture? | Texture at M5 if the art milestone has one; else keep `_draw`. | Designer's call |
| 8 | `Ambient` bus under `Music` or its own bus under `Master`? | Under `Music`, so one slider controls both. | Designer's call |
| 9 | The renamed project name may change the `user://` folder. Old `tutorial.cfg` may then not be found. | Accept the loss of the Training flag; Training plays once more. Verify in the 4.7 docs before use. | Builder, at M1 |
| 10 | Engine APIs marked "verify in the 4.7 docs before use" in this file. | Builder checks each one at the milestone that first needs it and records the answer in `docs/BUILD_NOTES.md`. | Builder |
