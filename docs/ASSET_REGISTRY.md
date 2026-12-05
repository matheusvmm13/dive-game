# Asset Registry

This file says where each sprite comes from. The look is in [ART_BIBLE.md](ART_BIBLE.md). Sizes, names, folders and Sprite Fusion rules are in [ASSETS.md](ASSETS.md).

Rule: **reuse first**. Use a pack file when it fits. Use a local script to compose, recolour or ramp swap pack pieces. Use Sprite Fusion only for a row marked `SF`. The builder looks at each pack file before it relies on a row. A row with "check" in the Plan column is a draft: if the file does not fit, the builder records a ruling and moves the row to `SF`.

## 1. Pack roots

Short names for the paths in this file.

| Short | Folder | Pack | Licence |
| :--- | :--- | :--- | :--- |
| `D` | `assets/sprites/underwater-diving-files/PNG/` | ansimuz diving: player, enemies, FX, environment | Public domain (credit welcome) |
| `G` | `assets/sprites/Super Grotto Escape Files/Assets/` | ansimuz Super Grotto Escape: player, enemies, environment, props, FX | Public domain (credit welcome) |
| `F` | `assets/sprites/underwater-fantasy-files/Assets/PNG/layers/` | ansimuz underwater fantasy: 4 backdrop layers | Public domain (credit welcome) |
| `T` | `assets/tiles/trench_tiles.png` | The old 64 px placeholder atlas (made by `scripts/gen_trench_tiles.py`) | Ours |

`assets/sprites/diving/` and `assets/sprites/fantasy/` hold copies of a few files from `D` and `F`. Use `D` and `F`. The pack files stay where they are. Derived files go to the folders of ASSETS.md section 2.

## 2. Source types

| Type | Meaning |
| :--- | :--- |
| `pack` | Use the file as it is, after the palette remap (`scripts/art/palette_remap.py`, nearest colour) |
| `recolour` | An explicit colour map (ART_BIBLE section 5.1) |
| `ramp` | Ramp swap onto a stratum ramp (`scripts/art/ramp_swap.py`) |
| `compose` | A local script joins pack pieces into one sprite |
| `script` | A local script draws the sprite from a text map. No credits. |
| `SF` | Sprite Fusion (a gap) |

## 3. Character and effects

| Need | Source | Files | Plan |
| :--- | :--- | :--- | :--- |
| Character: idle, hop up, hop fall, land, tool, hurt, spin, smash coral | `recolour` | `G`Characters/Player/{Idle,Jump,Duck,Shoot,Hurt,Spin,Run Shoot}/sprites/f-*.png | The state map of ART_BIBLE section 5.2 |
| Character: drown, collect treasure | `SF` | none | 4 frames each, from the recoloured Idle f01. Fallback: Hurt, Spin. |
| Bubbles (rise, burst) | `pack` | `D`FX/bubbles.png (92x40) | Particle texture. Check the cells. |
| Pick-up burst, relic pop | `pack` | `G`Fx/Sprites/Pick Feedback, Pick Feedback 2 | Recolour to `gold` and `parchment` |
| Coral chips, smash dust | `pack` | `D`FX/explosion-small.png, `G`Fx/Sprites/Explosion | Remap. Use the first frames only. |
| Blackout flare | `pack` | `D`FX/enemy-death.png | Remap |
| Stamp slam dust | `pack` | `G`Fx/Sprites/Explosion | Remap |
| Fish (3 kinds, animated) | `pack` | `D`enemies/fish.png, fish-dart.png, fish-big.png | Ramp swap per stratum. Cut frames by the sheet grid. |

## 4. Ledges (12 tiles)

All 12 are 64x64 and share one base shape: top face, front face, jagged lower edge, drop shadow (ART_BIBLE section 6). The base piece comes from `G`Environment/Layers/tileset.png (the brick slab at about x 16, y 64, 64x32) and tileset-2.png (rock blocks). If it does not fit, the builder composes the base by script and uses `SF` for the first anchor ledge.

| Tile | Source | Plan |
| :--- | :--- | :--- |
| Empty Sand | `compose` | Base ledge, sandy top in `amber` and `brass`. The sand icon of `T` (0,0) is a reference. |
| Brittle Coral | `compose` | Base ledge plus the pink and yellow coral of `D`environment/props.png (the three plants in the lower row), recoloured |
| Ocean Current | `compose` | Base ledge plus flow lines. The arrows of `T` (2,2) and (3,2) are a reference. |
| Thermal Vent | `compose` | Base ledge plus a vent hole and steam. A reference: `T` (1,2) and `G`Props/Sprites/vent-pipes.png. |
| Cable Snag | `SF` | Anchor style. A cable wraps the ledge. |
| Silt Cloud | `SF` | A drifting puff over the ledge |
| Toxic Pocket | `SF` | A bubbling pocket in the front face |
| Sealed Case | `SF` | A locked case set in the rock, 3 open frames |
| Lost Loot | `SF` | A scatter of dropped relic pieces on the top |
| Fork | `compose` | Two base ledges with a split marker. The marker is `script` art. |
| Hidden relic | `compose` | Base ledge plus the glowing orb of `G`Environment/Layers/tileset-2.png (x 82, y 32, 32x32). The orb gets 4 pulse frames by script. |
| Revealed relic | `compose` | Hidden relic ledge plus a tier overlay (shape, numeral, pips) from `script` art |

Walls and rock: `D`environment/tiles.png (rock pieces) and `G`Environment/Layers/tileset-2.png, ramp swapped. They fill the rock face and the shaft edges.

## 5. Backdrops (5 strata)

Each stratum has 2 to 3 pack layers, ramp swapped, tiled at native size. The mapping is a draft. The builder looks at the layers and records a ruling for each change. Where a layer is bright (the Shallows layers), the ramp swap sets it to the ramp, and the value rule of ART_BIBLE section 2.2 applies.

| Stratum | Far layer | Mid layer | Ramp |
| :--- | :--- | :--- | :--- |
| Shallows | `F`far.png | `F`sand.png on top of far.png, `F`foreground-1.png at the edge | Shallows |
| Streets | `D`environment/background.png | `D`environment/midground.png on top of background.png | Streets |
| Tunnels | `G`Environment/Layers/back.png | `G`Environment/Layers/far.png and middle.png | Tunnels |
| Foundations | `G`Environment/Layers/far.png | `G`Environment/Layers/middle.png, with tileset-2 pieces at the edge | Foundations |
| Vault | `D`environment/midground.png | `D`environment/background.png at low brightness | Vault |

Story silhouette (1 for each stratum) and story props (3 for each stratum) come from GDD section 5.9:

| Stratum | Silhouette | Props (3) | Source |
| :--- | :--- | :--- | :--- |
| Shallows | Drowned rooftops and an empty billboard frame | Satellite dish, rooftop water tank, bus-stop sign | `SF` |
| Streets | A row of shopfronts with a bent traffic light | Traffic light, phone booth, shopping trolley | `SF` |
| Tunnels | A metro tunnel mouth with rails | Station sign, ticket gate, stopped escalator | Check: `G`Props/Sprites/gate.png and ladder-metal.png as bases (`recolour`). Else `SF`. The silhouette is `SF`. |
| Foundations | Concrete piles and a pump hall | Pump valve, generator, server rack | Check: `G`Props/Sprites/pipes.png, vent-pipes.png, Battery/, console.png, terminal.png (`recolour`). Else `SF`. The silhouette is `SF`. |
| Vault | A round vault door, half open | Tape shelf, sealed door wheel, climate display panel | Check: `G`Props/Sprites/back-panels.png, terminal.png, gate.png. Else `SF`. The silhouette is `SF`. |

Up to 2 extra story backdrops for each stratum are allowed ("generate more backgrounds according to the story"). They are last in the spend order (ART_BIBLE section 14). Most are pack layers with a new `SF` silhouette.

Wall props that fill the shaft: `D`environment/props.png (coral, kelp, arch, idol, rocks), `G`Props/Sprites (crate, big-crate, pipes, metal-column, support, floating-platform, fan). The builder picks a set for each stratum and writes it in section 9.

## 6. Belt, HUD and rooms

| Need | Source | Plan |
| :--- | :--- | :--- |
| Cartridge frame (80x80), slot plate, rivets | `script` | A text map. One frame, one plate. |
| Cartridge states (idle, hover, selected, dim) | `script` | Recolours of the one frame |
| Deck conveyor, rollers, 3 hatches, lamp | `script` | Rollers have 4 frames |
| Card art (5 at 48x48) and tool art (12 at 48x48) | `SF` | See section 7 |
| O2 pipe, plaque, rack, satchel, depth marks | `script` | Brass parts from the same text-map kit |
| Tooltip note (9-slice) | `script` | `oxblood` ink on `parchment` |
| Menu buttons, panels, focus frame | `script` | 9-slice pieces |
| Depth dim overlays (3 steps), tunnel-vision frames (3 steps) | `script` | `ink` dither patterns, alpha 0 or 255 only (ART_BIBLE section 4.6) |
| Scan ring frames, tier badges (5 shapes with numerals and pips) | `script` | `gold` dither ring. Badges in the tier colours of ART_BIBLE section 6.1. |
| Glyphs (16 px): X, arrows, hatch, lamp, tile glyphs | `script` | One sheet. The 12 tile glyphs match the tile list. |
| Room backdrop, 3 variants (1280x720) | `compose` and `SF` | From `G`Props/Sprites (console, terminal, pipes, crate, back-panels) and a few `SF` pieces (bench, cabinet, log desk) |
| Title wordmark plate | `script` | Press Start 2P on a brass plate |
| Submarine (128) | `SF` | Anchor style. The hull has a plaque slot and a rack slot. |

## 7. Relics and tools

| Need | Count | Size | Source |
| :--- | :-: | :-: | :--- |
| Hidden relic (all tiers) | 1 | 64 and 32 | `SF` (64). The 32 px world orb is the ledge orb (section 4). |
| Relics | 15 | 64 | `SF` |
| Card art (the 5 belt cards) | 5 | 48 | `SF` |
| Tool art | 12 | 48 | `SF` |

The 15 relics are in `assets/data/relics/` (number 01 to 15). The 5 belt cards are in `assets/data/cards/` (Tow Cable, Rebreather, Salvage, Sonar, Propellers). The 12 tools are in `assets/data/tools/`. The old drawn badges of `src/ui/draw/` are a reference for the tool shapes only.

## 8. Gap list for Sprite Fusion

| Order | Group | Count | Notes |
| :-: | :--- | :-: | :--- |
| 0 | Anchors: 1 relic, 1 tool art, 1 prop, 1 ledge | 4 | The owner approves them before the cap is set |
| 1 | The 5 Sprite Fusion ledges (Cable Snag, Silt Cloud, Toxic Pocket, Sealed Case, Lost Loot) and the hidden relic | 6 | The 7 composed ledges are not here: they cost no credits |
| 2 | Card art and tool art | 17 | The 5 card arts go first (they sit on the belt in every dive) |
| 3 | Room pieces (bench, cabinet, log desk) | 3 | |
| 4 | Relics | 15 | |
| 5 | Character poses (drown, collect treasure) | 2 sets of 4 frames | |
| 6 | Submarine | 1 | |
| 7 | Silhouettes and story props | 5 and 15 | Props with a pack base in section 5 go first to `recolour` |
| 8 | Extra story backdrops | up to 10 | |

About 68 sprites, plus retries. The cost per request is unknown until S4-06. The owner sets the cap after the anchors.

## 9. Stratum prop sets

The wall props of section 5 for each stratum, filled in S4-06. `D` and `G` are the pack roots of section 1. All are `recolour` or `ramp` rows (no credits) unless the row says `SF`. The builder looks at each file before S4-08 relies on it.

| Stratum | Wall props |
| :--- | :--- |
| Shallows | `D`environment/props.png: coral, kelp, arch, idol, rocks |
| Streets | `D`environment/props.png: kelp, rocks. `G`Props/Sprites: crate, big-crate. `SF` anchor: `prop_streets_phone_booth_64.png` |
| Tunnels | `G`Props/Sprites: pipes, metal-column, support, crate, ladder-metal |
| Foundations | `G`Props/Sprites: pipes, vent-pipes, metal-column, big-crate, Fan/, Battery/ |
| Vault | `G`Props/Sprites: support, floating-platform, back-panels, terminal, Fan/ |

## 10. Unused pack files

These files stay in the repository, untouched and unused: all enemies of `D` and `G` except the 3 fish, the other player animations of `G` (Run, Ladder, Ledge grab, Wall slide, Slide, Wall shoot), the Force-Field, the explosions that no row names, the `underwater-diving-files/PSD`, `GIF` and `code` folders, and the `underwater-fantasy-files/Assets/PSD` folder. No row may use them without a ruling.

## 11. Asset list (accepted sprites)

One row for each PNG in the game. The builder adds a row when a sprite passes the palette lock. The art audit reads this table (ART_BIBLE section 13).

| File | Group | Source type | Origin (pack file or ledger request ID) | Palette-lock |
| :--- | :--- | :--- | :--- | :-: |
| `assets/sprites/backdrops/backdrop_foundations_far_352x240.png` | backdrop | `ramp` | `assets/sprites/Super Grotto Escape Files/Assets/Environment/Layers/far.png` | yes |
| `assets/sprites/backdrops/backdrop_foundations_mid_368x240.png` | backdrop | `ramp` | `assets/sprites/Super Grotto Escape Files/Assets/Environment/Layers/middle.png` | yes |
| `assets/sprites/backdrops/backdrop_foundations_silhouette_256x128.png` | backdrop | `script` | scripts/art/scenery_kit.py: story silhouette drawn by script in the 3 darkest colours of the stratum ramp | yes |
| `assets/sprites/backdrops/backdrop_shallows_edge_256x192.png` | backdrop | `ramp` | `assets/sprites/underwater-fantasy-files/Assets/PNG/layers/foreground-1.png` | yes |
| `assets/sprites/backdrops/backdrop_shallows_far_256x192.png` | backdrop | `ramp` | `assets/sprites/underwater-fantasy-files/Assets/PNG/layers/far.png` | yes |
| `assets/sprites/backdrops/backdrop_shallows_mid_256x192.png` | backdrop | `ramp` | `assets/sprites/underwater-fantasy-files/Assets/PNG/layers/sand.png` | yes |
| `assets/sprites/backdrops/backdrop_shallows_silhouette_256x112.png` | backdrop | `script` | scripts/art/scenery_kit.py: story silhouette drawn by script in the 3 darkest colours of the stratum ramp | yes |
| `assets/sprites/backdrops/backdrop_streets_far_288x256.png` | backdrop | `ramp` | `assets/sprites/underwater-diving-files/PNG/environment/background.png` | yes |
| `assets/sprites/backdrops/backdrop_streets_mid_960x512.png` | backdrop | `ramp` | `assets/sprites/underwater-diving-files/PNG/environment/midground.png` | yes |
| `assets/sprites/backdrops/backdrop_streets_silhouette_256x112.png` | backdrop | `script` | scripts/art/scenery_kit.py: story silhouette drawn by script in the 3 darkest colours of the stratum ramp | yes |
| `assets/sprites/backdrops/backdrop_tunnels_edge_368x240.png` | backdrop | `ramp` | `assets/sprites/Super Grotto Escape Files/Assets/Environment/Layers/middle.png` | yes |
| `assets/sprites/backdrops/backdrop_tunnels_far_304x240.png` | backdrop | `ramp` | `assets/sprites/Super Grotto Escape Files/Assets/Environment/Layers/back.png` | yes |
| `assets/sprites/backdrops/backdrop_tunnels_mid_352x240.png` | backdrop | `ramp` | `assets/sprites/Super Grotto Escape Files/Assets/Environment/Layers/far.png` | yes |
| `assets/sprites/backdrops/backdrop_tunnels_silhouette_256x128.png` | backdrop | `script` | scripts/art/scenery_kit.py: story silhouette drawn by script in the 3 darkest colours of the stratum ramp | yes |
| `assets/sprites/backdrops/backdrop_vault_far_960x512.png` | backdrop | `ramp` | `assets/sprites/underwater-diving-files/PNG/environment/midground.png` | yes |
| `assets/sprites/backdrops/backdrop_vault_mid_288x256.png` | backdrop | `ramp` | `assets/sprites/underwater-diving-files/PNG/environment/background.png` | yes |
| `assets/sprites/backdrops/backdrop_vault_silhouette_192x192.png` | backdrop | `script` | scripts/art/scenery_kit.py: story silhouette drawn by script in the 3 darkest colours of the stratum ramp | yes |
| `assets/sprites/backdrops/room_bench_1280x720.png` | backdrop | `compose` | scripts/art/scenery_kit.py: script wall, floor and portholes, pack props of Super Grotto Escape (big-crate, console, terminal) and the Sprite Fusion room piece (ledger rows of prop_room_*_128.png) | yes |
| `assets/sprites/backdrops/room_cabinet_1280x720.png` | backdrop | `compose` | scripts/art/scenery_kit.py: script wall, floor and portholes, pack props of Super Grotto Escape (big-crate, console, terminal) and the Sprite Fusion room piece (ledger rows of prop_room_*_128.png) | yes |
| `assets/sprites/backdrops/room_log_1280x720.png` | backdrop | `compose` | scripts/art/scenery_kit.py: script wall, floor and portholes, pack props of Super Grotto Escape (big-crate, console, terminal) and the Sprite Fusion room piece (ledger rows of prop_room_*_128.png) | yes |
| `assets/sprites/cards/card_propellers_48.png` | card | `SF` | req_b3ceabb2-bd50-4ba3-aebf-3f58d8e7a7c1 (asset 3578f449-bebf-4e4d-9492-a1b9a4877a07) | yes |
| `assets/sprites/cards/card_rebreather_48.png` | card | `SF` | req_c9fcb1af-f28c-4c00-bf60-0797957af919 (asset dac9a446-b17e-41df-b27c-d4fb73a687ec) | yes |
| `assets/sprites/cards/card_salvage_48.png` | card | `SF` | req_f186bd14-f9ec-4090-bc9a-093cafdcf875 (asset a9d5517c-cc28-4e31-a38e-57b4d04813da) | yes |
| `assets/sprites/cards/card_sonar_48.png` | card | `SF` | req_b3c7221c-1c35-4a84-b1e3-bb8228775748 (asset 7a8a42de-3d60-4c9a-a4f4-ab525db05332) | yes |
| `assets/sprites/cards/card_tow_cable_48.png` | card | `SF` | req_dccbbaa9-d213-4df1-bf48-93ba64645208 (asset 7a44f3ef-b7b4-42bc-b6eb-a368c2088746) | yes |
| `assets/sprites/characters/char_diver_fall_f01_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_hop_f01_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_hurt_f01_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_hurt_f02_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_hurt_f03_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_idle_f01_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_idle_f02_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_idle_f03_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_idle_f04_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_idle_f05_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_idle_f06_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_land_f01_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_land_f02_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_land_f03_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_land_f04_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_smash_f01_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_smash_f02_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_smash_f03_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_smash_f04_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_smash_f05_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_smash_f06_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_spin_f01_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_spin_f02_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_spin_f03_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_spin_f04_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_spin_f05_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_spin_f06_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_spin_f07_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_spin_f08_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_tool_f01_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_tool_f02_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_tool_f03_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/characters/char_diver_tool_f04_32x38.png` | character | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Characters/Player` | yes |
| `assets/sprites/fish/fish_big_foundations_216x49.png` | fish | `ramp` | `assets/sprites/underwater-diving-files/PNG/enemies/fish-big.png` | yes |
| `assets/sprites/fish/fish_big_shallows_216x49.png` | fish | `ramp` | `assets/sprites/underwater-diving-files/PNG/enemies/fish-big.png` | yes |
| `assets/sprites/fish/fish_big_streets_216x49.png` | fish | `ramp` | `assets/sprites/underwater-diving-files/PNG/enemies/fish-big.png` | yes |
| `assets/sprites/fish/fish_big_tunnels_216x49.png` | fish | `ramp` | `assets/sprites/underwater-diving-files/PNG/enemies/fish-big.png` | yes |
| `assets/sprites/fish/fish_big_vault_216x49.png` | fish | `ramp` | `assets/sprites/underwater-diving-files/PNG/enemies/fish-big.png` | yes |
| `assets/sprites/fish/fish_dart_foundations_156x20.png` | fish | `ramp` | `assets/sprites/underwater-diving-files/PNG/enemies/fish-dart.png` | yes |
| `assets/sprites/fish/fish_dart_shallows_156x20.png` | fish | `ramp` | `assets/sprites/underwater-diving-files/PNG/enemies/fish-dart.png` | yes |
| `assets/sprites/fish/fish_dart_streets_156x20.png` | fish | `ramp` | `assets/sprites/underwater-diving-files/PNG/enemies/fish-dart.png` | yes |
| `assets/sprites/fish/fish_dart_tunnels_156x20.png` | fish | `ramp` | `assets/sprites/underwater-diving-files/PNG/enemies/fish-dart.png` | yes |
| `assets/sprites/fish/fish_dart_vault_156x20.png` | fish | `ramp` | `assets/sprites/underwater-diving-files/PNG/enemies/fish-dart.png` | yes |
| `assets/sprites/fish/fish_school_foundations_128x32.png` | fish | `ramp` | `assets/sprites/underwater-diving-files/PNG/enemies/fish.png` | yes |
| `assets/sprites/fish/fish_school_shallows_128x32.png` | fish | `ramp` | `assets/sprites/underwater-diving-files/PNG/enemies/fish.png` | yes |
| `assets/sprites/fish/fish_school_streets_128x32.png` | fish | `ramp` | `assets/sprites/underwater-diving-files/PNG/enemies/fish.png` | yes |
| `assets/sprites/fish/fish_school_tunnels_128x32.png` | fish | `ramp` | `assets/sprites/underwater-diving-files/PNG/enemies/fish.png` | yes |
| `assets/sprites/fish/fish_school_vault_128x32.png` | fish | `ramp` | `assets/sprites/underwater-diving-files/PNG/enemies/fish.png` | yes |
| `assets/sprites/fx/fx_blackout_flare_312x53.png` | fx | `pack` | `assets/sprites/underwater-diving-files/PNG/FX/enemy-death.png` | yes |
| `assets/sprites/fx/fx_bubble_6.png` | fx | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/fx/fx_bubbles_92x40.png` | fx | `pack` | `assets/sprites/underwater-diving-files/PNG/FX/bubbles.png` | yes |
| `assets/sprites/fx/fx_coral_chips_484x53.png` | fx | `pack` | `assets/sprites/underwater-diving-files/PNG/FX/explosion-small.png` | yes |
| `assets/sprites/fx/fx_dim_25_64.png` | fx | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/fx/fx_dim_50_64.png` | fx | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/fx/fx_dim_75_64.png` | fx | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/fx/fx_explosion_f01_32.png` | fx | `pack` | `assets/sprites/Super Grotto Escape Files/Assets/Fx/Sprites/Explosion` | yes |
| `assets/sprites/fx/fx_explosion_f02_32.png` | fx | `pack` | `assets/sprites/Super Grotto Escape Files/Assets/Fx/Sprites/Explosion` | yes |
| `assets/sprites/fx/fx_explosion_f03_32.png` | fx | `pack` | `assets/sprites/Super Grotto Escape Files/Assets/Fx/Sprites/Explosion` | yes |
| `assets/sprites/fx/fx_explosion_f04_32.png` | fx | `pack` | `assets/sprites/Super Grotto Escape Files/Assets/Fx/Sprites/Explosion` | yes |
| `assets/sprites/fx/fx_pick_burst_f01_16x24.png` | fx | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Fx/Sprites/Pick Feedback` | yes |
| `assets/sprites/fx/fx_pick_burst_f02_16x24.png` | fx | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Fx/Sprites/Pick Feedback` | yes |
| `assets/sprites/fx/fx_pick_burst_f03_16x24.png` | fx | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Fx/Sprites/Pick Feedback` | yes |
| `assets/sprites/fx/fx_pick_burst_f04_16x24.png` | fx | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Fx/Sprites/Pick Feedback` | yes |
| `assets/sprites/fx/fx_pick_burst_f05_16x24.png` | fx | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Fx/Sprites/Pick Feedback` | yes |
| `assets/sprites/fx/fx_pick_burst_f06_16x24.png` | fx | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Fx/Sprites/Pick Feedback` | yes |
| `assets/sprites/fx/fx_pick_burst_f07_16x24.png` | fx | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Fx/Sprites/Pick Feedback` | yes |
| `assets/sprites/fx/fx_relic_pop_f01_16x16.png` | fx | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Fx/Sprites/Pick Feedback 2` | yes |
| `assets/sprites/fx/fx_relic_pop_f02_16x16.png` | fx | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Fx/Sprites/Pick Feedback 2` | yes |
| `assets/sprites/fx/fx_relic_pop_f03_16x16.png` | fx | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Fx/Sprites/Pick Feedback 2` | yes |
| `assets/sprites/fx/fx_relic_pop_f04_16x16.png` | fx | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Fx/Sprites/Pick Feedback 2` | yes |
| `assets/sprites/fx/fx_relic_pop_f05_16x16.png` | fx | `recolour` | `assets/sprites/Super Grotto Escape Files/Assets/Fx/Sprites/Pick Feedback 2` | yes |
| `assets/sprites/fx/fx_roller_f01_16.png` | fx | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/fx/fx_roller_f02_16.png` | fx | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/fx/fx_roller_f03_16.png` | fx | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/fx/fx_roller_f04_16.png` | fx | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/fx/fx_scan_f01_32.png` | fx | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/fx/fx_scan_f02_32.png` | fx | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/fx/fx_scan_f03_32.png` | fx | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/fx/fx_scan_f04_32.png` | fx | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/fx/fx_shafts_1_312x249.png` | fx | `script` | scripts/art/make_shafts.py: light shaft dither bands in current from the top left, fading with y (ART_BIBLE 4.6) | yes |
| `assets/sprites/fx/fx_shafts_2_312x249.png` | fx | `script` | scripts/art/make_shafts.py: light shaft dither bands in current from the top left, fading with y (ART_BIBLE 4.6) | yes |
| `assets/sprites/fx/fx_tunnel_f01_128.png` | fx | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/fx/fx_tunnel_f02_128.png` | fx | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/fx/fx_tunnel_f03_128.png` | fx | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/glyphs/glyph_arrow_down_16.png` | glyph | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/glyphs/glyph_arrow_left_16.png` | glyph | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/glyphs/glyph_arrow_right_16.png` | glyph | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/glyphs/glyph_arrow_up_16.png` | glyph | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/glyphs/glyph_hatch_16.png` | glyph | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/glyphs/glyph_lamp_16.png` | glyph | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/glyphs/glyph_tile_cable_16.png` | glyph | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/glyphs/glyph_tile_case_16.png` | glyph | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/glyphs/glyph_tile_coral_16.png` | glyph | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/glyphs/glyph_tile_current_16.png` | glyph | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/glyphs/glyph_tile_fork_16.png` | glyph | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/glyphs/glyph_tile_hidden_16.png` | glyph | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/glyphs/glyph_tile_loot_16.png` | glyph | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/glyphs/glyph_tile_revealed_16.png` | glyph | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/glyphs/glyph_tile_sand_16.png` | glyph | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/glyphs/glyph_tile_silt_16.png` | glyph | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/glyphs/glyph_tile_toxic_16.png` | glyph | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/glyphs/glyph_tile_vent_16.png` | glyph | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/glyphs/glyph_x_16.png` | glyph | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/ledges/ledge_brittle_coral_64.png` | ledge | `compose` | scripts/art/ledge_kit.py: base ledge by script, script art for the effect | yes |
| `assets/sprites/ledges/ledge_brittle_coral_foundations_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_brittle_coral_streets_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_brittle_coral_tunnels_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_brittle_coral_vault_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_cable_snag_64.png` | ledge | `compose` | scripts/art/src/ledge_anchor_cable_snag_64.png (req_1628fcbc-65c4-4095-b3ae-314a54665046, asset 99dd958b-6a9a-4461-b690-854eb67f5165) plus the tile glyph | yes |
| `assets/sprites/ledges/ledge_cable_snag_foundations_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_cable_snag_streets_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_cable_snag_tunnels_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_cable_snag_vault_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_empty_sand_64.png` | ledge | `compose` | scripts/art/ledge_kit.py: base ledge by script, script art for the effect | yes |
| `assets/sprites/ledges/ledge_empty_sand_foundations_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_empty_sand_streets_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_empty_sand_tunnels_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_empty_sand_vault_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_fork_64.png` | ledge | `compose` | scripts/art/ledge_kit.py: base ledge by script, script art for the effect | yes |
| `assets/sprites/ledges/ledge_fork_foundations_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_fork_streets_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_fork_tunnels_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_fork_vault_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_hidden_relic_64.png` | ledge | `compose` | scripts/art/ledge_kit.py: base ledge by script, script art for the effect | yes |
| `assets/sprites/ledges/ledge_hidden_relic_f02_64.png` | ledge | `compose` | scripts/art/ledge_kit.py: base ledge by script, script art for the effect | yes |
| `assets/sprites/ledges/ledge_hidden_relic_f03_64.png` | ledge | `compose` | scripts/art/ledge_kit.py: base ledge by script, script art for the effect | yes |
| `assets/sprites/ledges/ledge_hidden_relic_f04_64.png` | ledge | `compose` | scripts/art/ledge_kit.py: base ledge by script, script art for the effect | yes |
| `assets/sprites/ledges/ledge_hidden_relic_foundations_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_hidden_relic_streets_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_hidden_relic_tunnels_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_hidden_relic_vault_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_lost_loot_64.png` | ledge | `compose` | scripts/art/ledge_kit.py: base ledge by script plus the Sprite Fusion piece (ledger request in the ledge_piece_*_32.png row) | yes |
| `assets/sprites/ledges/ledge_lost_loot_foundations_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_lost_loot_streets_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_lost_loot_tunnels_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_lost_loot_vault_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_ocean_current_64.png` | ledge | `compose` | scripts/art/ledge_kit.py: base ledge by script, script art for the effect | yes |
| `assets/sprites/ledges/ledge_ocean_current_foundations_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_ocean_current_streets_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_ocean_current_tunnels_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_ocean_current_vault_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_piece_case_32.png` | ledge | `SF` | req_d82b7f2f-3945-49ee-90c4-cbd5207e301f (asset b1322fd9-a32d-49ee-9634-e08e490493f3) | yes |
| `assets/sprites/ledges/ledge_piece_loot_32.png` | ledge | `SF` | req_08a5319d-a0d0-4a0c-b3c7-c7edbcc38e9b (asset 39cac250-20d8-47fd-b288-d7794d4201cd) | yes |
| `assets/sprites/ledges/ledge_piece_silt_32.png` | ledge | `SF` | req_d3372d80-8d22-4736-8586-724a2e35d84c (asset fac9e0ac-fc93-40dd-9042-3874788a5d89) | yes |
| `assets/sprites/ledges/ledge_piece_toxic_32.png` | ledge | `SF` | req_29e6c85d-cfed-4c10-aba0-517bf70cfe2f (asset 002a9487-460e-483f-820e-773e49c494ff) | yes |
| `assets/sprites/ledges/ledge_revealed_relic_64.png` | ledge | `compose` | scripts/art/ledge_kit.py: base ledge by script, script art for the effect | yes |
| `assets/sprites/ledges/ledge_revealed_relic_foundations_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_revealed_relic_streets_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_revealed_relic_tunnels_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_revealed_relic_vault_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_sealed_case_64.png` | ledge | `compose` | scripts/art/ledge_kit.py: base ledge by script plus the Sprite Fusion piece (ledger request in the ledge_piece_*_32.png row) | yes |
| `assets/sprites/ledges/ledge_sealed_case_foundations_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_sealed_case_streets_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_sealed_case_tunnels_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_sealed_case_vault_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_silt_cloud_64.png` | ledge | `compose` | scripts/art/ledge_kit.py: base ledge by script plus the Sprite Fusion piece (ledger request in the ledge_piece_*_32.png row) | yes |
| `assets/sprites/ledges/ledge_silt_cloud_foundations_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_silt_cloud_streets_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_silt_cloud_tunnels_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_silt_cloud_vault_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_thermal_vent_64.png` | ledge | `compose` | scripts/art/ledge_kit.py: base ledge by script, script art for the effect | yes |
| `assets/sprites/ledges/ledge_thermal_vent_foundations_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_thermal_vent_streets_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_thermal_vent_tunnels_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_thermal_vent_vault_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_toxic_pocket_64.png` | ledge | `compose` | scripts/art/ledge_kit.py: base ledge by script plus the Sprite Fusion piece (ledger request in the ledge_piece_*_32.png row) | yes |
| `assets/sprites/ledges/ledge_toxic_pocket_foundations_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_toxic_pocket_streets_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_toxic_pocket_tunnels_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/ledges/ledge_toxic_pocket_vault_64.png` | ledge | `ramp` | scripts/art/ledge_kit.py: body colours swapped onto the stratum ramp of ART_BIBLE section 2.5 | yes |
| `assets/sprites/props/prop_foundations_generator_24x24.png` | prop | `ramp` | assets/sprites/Super Grotto Escape Files/Assets/Props/Sprites/Battery/battery1.png, ramp swapped by scripts/art/ramp_swap.py | yes |
| `assets/sprites/props/prop_foundations_pump_valve_80x32.png` | prop | `ramp` | assets/sprites/Super Grotto Escape Files/Assets/Props/Sprites/vent-pipes.png, ramp swapped by scripts/art/ramp_swap.py | yes |
| `assets/sprites/props/prop_foundations_server_rack_44x37.png` | prop | `ramp` | assets/sprites/Super Grotto Escape Files/Assets/Props/Sprites/console.png, ramp swapped by scripts/art/ramp_swap.py | yes |
| `assets/sprites/props/prop_room_cabinet_128.png` | prop | `SF` | req_900eaaf3-5e5b-4839-a623-c9e8550b196c (asset 4211c875-43c0-4abf-a551-958312de3f76) | yes |
| `assets/sprites/props/prop_room_logdesk_128.png` | prop | `SF` | req_a62bd466-f771-49e4-98eb-251842f67c5a (asset 15dacf1e-5f03-45a6-a7b7-c8e5d97a1a7b) | yes |
| `assets/sprites/props/prop_room_workbench_128.png` | prop | `SF` | req_4eb41665-dc69-4963-ab53-d8de08b2d174 (asset 7e7c5c0e-696a-4cf9-adc3-0451a2a0584b) | yes |
| `assets/sprites/props/prop_shallows_bus_stop_sign_64.png` | prop | `SF` | req_6c03065f-fd59-4d19-8b72-85e41a24f1e7 (asset 342cfe6c-63f4-4173-8439-3d97d8df4ec2) | yes |
| `assets/sprites/props/prop_shallows_satellite_dish_64.png` | prop | `SF` | req_9c909735-d9c2-486e-8a09-8d514c66b088 (asset 98778c2b-0ac1-439f-99b3-f83052a36947) | yes |
| `assets/sprites/props/prop_shallows_water_tank_64.png` | prop | `SF` | req_d38b61c2-99fc-4491-b36b-db24f509156e (asset 1cebab15-9fe4-4c14-b67c-71fd525d7d71) | yes |
| `assets/sprites/props/prop_streets_phone_booth_64.png` | prop | `SF` | req_4ed141f0-1fd9-4cf4-b1e5-099f7b98a0cb (asset fc8b5745-9f79-4233-9a60-d4f757852d2d) | yes |
| `assets/sprites/props/prop_streets_shopping_trolley_64.png` | prop | `SF` | req_59e600c9-9655-48e4-b87d-f53ee75d9808 (asset bac87271-750e-4cec-95fc-63ee669aff3b) | yes |
| `assets/sprites/props/prop_streets_traffic_light_64.png` | prop | `SF` | req_ec00e204-1e9e-443b-8307-b9877b8372f3 (asset 811bb93d-d037-46ee-a596-0ae958dc42e2) | yes |
| `assets/sprites/props/prop_tunnels_escalator_16x48.png` | prop | `ramp` | assets/sprites/Super Grotto Escape Files/Assets/Props/Sprites/ladder-metal.png, ramp swapped by scripts/art/ramp_swap.py | yes |
| `assets/sprites/props/prop_tunnels_station_sign_64.png` | prop | `SF` | req_ca48a9c5-98d1-4e39-9868-27d783c02a0f (asset 3f2c5bd4-0db8-4861-96a3-431306f139ec) | yes |
| `assets/sprites/props/prop_tunnels_ticket_gate_53x64.png` | prop | `ramp` | assets/sprites/Super Grotto Escape Files/Assets/Props/Sprites/gate.png, ramp swapped by scripts/art/ramp_swap.py | yes |
| `assets/sprites/props/prop_vault_climate_display_18x18.png` | prop | `ramp` | assets/sprites/Super Grotto Escape Files/Assets/Props/Sprites/terminal.png, ramp swapped by scripts/art/ramp_swap.py | yes |
| `assets/sprites/props/prop_vault_door_wheel_33x37.png` | prop | `ramp` | assets/sprites/Super Grotto Escape Files/Assets/Props/Sprites/Fan/fan1.png, ramp swapped by scripts/art/ramp_swap.py | yes |
| `assets/sprites/props/prop_vault_tape_shelf_112x48.png` | prop | `ramp` | assets/sprites/Super Grotto Escape Files/Assets/Props/Sprites/back-panels.png, ramp swapped by scripts/art/ramp_swap.py | yes |
| `assets/sprites/props/prop_wall_bigcrate_foundations_35x32.png` | prop | `ramp` | `assets/sprites/Super Grotto Escape Files/Assets/Props/Sprites/big-crate.png` | yes |
| `assets/sprites/props/prop_wall_bigcrate_streets_35x32.png` | prop | `ramp` | `assets/sprites/Super Grotto Escape Files/Assets/Props/Sprites/big-crate.png` | yes |
| `assets/sprites/props/prop_wall_bush_shallows_46x51.png` | prop | `ramp` | `assets/sprites/underwater-diving-files/PNG/environment/props.png` | yes |
| `assets/sprites/props/prop_wall_column_foundations_16x32.png` | prop | `ramp` | `assets/sprites/Super Grotto Escape Files/Assets/Props/Sprites/metal-column.png` | yes |
| `assets/sprites/props/prop_wall_column_tunnels_16x32.png` | prop | `ramp` | `assets/sprites/Super Grotto Escape Files/Assets/Props/Sprites/metal-column.png` | yes |
| `assets/sprites/props/prop_wall_column_vault_16x32.png` | prop | `ramp` | `assets/sprites/Super Grotto Escape Files/Assets/Props/Sprites/metal-column.png` | yes |
| `assets/sprites/props/prop_wall_coral_shallows_48x56.png` | prop | `ramp` | `assets/sprites/underwater-diving-files/PNG/environment/props.png` | yes |
| `assets/sprites/props/prop_wall_crate_streets_18x16.png` | prop | `ramp` | `assets/sprites/Super Grotto Escape Files/Assets/Props/Sprites/crate.png` | yes |
| `assets/sprites/props/prop_wall_crate_tunnels_18x16.png` | prop | `ramp` | `assets/sprites/Super Grotto Escape Files/Assets/Props/Sprites/crate.png` | yes |
| `assets/sprites/props/prop_wall_kelp_shallows_52x67.png` | prop | `ramp` | `assets/sprites/underwater-diving-files/PNG/environment/props.png` | yes |
| `assets/sprites/props/prop_wall_kelp_streets_52x67.png` | prop | `ramp` | `assets/sprites/underwater-diving-files/PNG/environment/props.png` | yes |
| `assets/sprites/props/prop_wall_pipes_foundations_53x33.png` | prop | `ramp` | `assets/sprites/Super Grotto Escape Files/Assets/Props/Sprites/pipes.png` | yes |
| `assets/sprites/props/prop_wall_pipes_tunnels_53x33.png` | prop | `ramp` | `assets/sprites/Super Grotto Escape Files/Assets/Props/Sprites/pipes.png` | yes |
| `assets/sprites/props/prop_wall_platform_vault_16x23.png` | prop | `ramp` | `assets/sprites/Super Grotto Escape Files/Assets/Props/Sprites/floating-platform.png` | yes |
| `assets/sprites/props/prop_wall_support_tunnels_24x48.png` | prop | `ramp` | `assets/sprites/Super Grotto Escape Files/Assets/Props/Sprites/support.png` | yes |
| `assets/sprites/props/prop_wall_support_vault_24x48.png` | prop | `ramp` | `assets/sprites/Super Grotto Escape Files/Assets/Props/Sprites/support.png` | yes |
| `assets/sprites/props/prop_wall_terminal_vault_18x18.png` | prop | `ramp` | `assets/sprites/Super Grotto Escape Files/Assets/Props/Sprites/terminal.png` | yes |
| `assets/sprites/props/prop_wall_ventpipes_foundations_78x25.png` | prop | `ramp` | `assets/sprites/Super Grotto Escape Files/Assets/Props/Sprites/vent-pipes.png` | yes |
| `assets/sprites/props/sub_hull_128.png` | prop | `SF` | req_d97ca077-c275-4093-91a3-1f3bdea21c73 (asset 1ecb6223-ef0b-4993-8373-019d41387753) | yes |
| `assets/sprites/relics/relic_burned_cd_64.png` | relic | `SF` | req_5f692344-dbc9-429e-8f97-5ea054186f8d (asset 8c34ed9b-c26b-461e-83f1-c3d73a2c66cf) | yes |
| `assets/sprites/relics/relic_camcorder_64.png` | relic | `SF` | req_87050668-f420-4726-bec8-3e50cf96c342 (asset 6c79c5c7-a604-416c-acf2-0b25634acabd) | yes |
| `assets/sprites/relics/relic_digital_camera_64.png` | relic | `SF` | req_fac6f160-3891-4a2b-83f1-472aa5396517 (asset a820af20-0ab3-4e62-bd6c-e933abcf2553) | yes |
| `assets/sprites/relics/relic_external_hard_drive_64.png` | relic | `SF` | req_e55a30c8-978a-49e5-895b-b545ed6e6633 (asset 035fa259-9ca5-4eb1-885d-48c2b4f1fa4a) | yes |
| `assets/sprites/relics/relic_flip_phone_64.png` | relic | `SF` | req_67824e7f-f5a0-4705-9729-5002b6106ca0 (asset 3d35e0eb-5cf1-4687-afe0-5530c74092f4) | yes |
| `assets/sprites/relics/relic_game_boy_advance_64.png` | relic | `SF` | req_21cd53dc-5bd0-45c3-85ec-4b745b9a0b07 (asset 39b3fad0-febb-4f4b-b301-215a65586c12) | yes |
| `assets/sprites/relics/relic_games_console_64.png` | relic | `SF` | req_e03967e5-b707-47fd-aaf4-a14479fcefd0 (asset 5f79ec55-16c5-4c7b-b950-03f86db6baa1) | yes |
| `assets/sprites/relics/relic_gps_unit_64.png` | relic | `SF` | req_6e7676ca-42d1-4bba-9eb6-245599649c51 (asset 084f6fe9-b33e-465d-943e-e85848a5eaea) | yes |
| `assets/sprites/relics/relic_hidden_64.png` | relic | `compose` | scripts/art/src/relic_hidden_raw_64.png (req_5521964a-e2a2-4f5f-94df-81e5cb2cebe4, asset in the ledger row of this file) cut to a circle by scripts/art/ledge_kit.py | yes |
| `assets/sprites/relics/relic_hidden_orb_32.png` | relic | `compose` | scripts/art/ledge_kit.py: circle cut of relic_hidden_64.png, scaled to 32 px | yes |
| `assets/sprites/relics/relic_ipod_64.png` | relic | `SF` | req_6beb7065-8b07-4034-876b-9ade3315dcf7 (asset 54517f28-cfe6-4da0-bca8-b6e4aee162ca) | yes |
| `assets/sprites/relics/relic_netbook_64.png` | relic | `SF` | req_274138c7-dc18-45cb-9980-c544109f3527 (asset ab107e77-c05f-420e-97e7-384657b840da) | yes |
| `assets/sprites/relics/relic_seed_vault_64.png` | relic | `SF` | req_018c0763-68c5-4ac1-a273-0f5ffeb6457f (asset 5cbc713a-413d-4302-b4c8-dd572819d148) | yes |
| `assets/sprites/relics/relic_tape_archive_64.png` | relic | `SF` | req_c596f213-2c08-4bb4-837c-8914dfecbf65 (asset 3f150c9a-bddc-41ca-b305-904c7ccca2b7) | yes |
| `assets/sprites/relics/relic_usb_stick_64.png` | relic | `SF` | req_58a1f7bb-c81f-4dc0-bff1-2ecac269572e (asset be6dc986-68be-4185-9890-9e5dc998e2fd) | yes |
| `assets/sprites/relics/relic_weather_logger_64.png` | relic | `SF` | req_bf831b05-5f0e-4d3e-8015-dda0bc6b72f0 (asset 3cdde0ad-aee9-4c08-9edb-934b3b774e47) | yes |
| `assets/sprites/relics/relic_wired_earbuds_64.png` | relic | `SF` | req_c6c308c0-a47d-44fd-b67f-9fd0fd838fa6 (asset 97d32a1e-c707-41be-9c15-61e107d6c174) | yes |
| `assets/sprites/tools/tool_ballast_balloon_48.png` | tool | `SF` | req_0f278a7b-682f-4b56-8fbb-6db5a28689e3 (asset 3f98c8ae-d4bb-41ad-b633-3482bcd4b372) | yes |
| `assets/sprites/tools/tool_charge_pick_48.png` | tool | `SF` | req_e88e0a80-d2b9-44f9-a0d8-b14afd8ee406 (asset 379112b6-54d4-4667-b77e-8a465370d476) | yes |
| `assets/sprites/tools/tool_conveyor_clutch_48.png` | tool | `SF` | req_d5819499-e70a-4f3b-bdd8-987bf607b210 (asset 628b513b-7317-47d3-ad5f-b5d121708a73) | yes |
| `assets/sprites/tools/tool_emergency_overclock_48.png` | tool | `SF` | req_c12f011d-c0cf-47eb-a19f-648d01b1f573 (asset 2d11ce03-ee27-4a24-8720-38e4a831dbc4) | yes |
| `assets/sprites/tools/tool_hydro_anchor_48.png` | tool | `SF` | req_a8421d7d-5fba-4e5e-b83e-446270bbbecc (asset 60ac8d11-e179-4ef2-b78c-30778a874244) | yes |
| `assets/sprites/tools/tool_lift_bag_48.png` | tool | `SF` | req_cd061e79-6435-4433-889e-5143fc27a609 (asset c9c70f3d-d23a-4b26-b1de-9593a055811b) | yes |
| `assets/sprites/tools/tool_loaded_dice_48.png` | tool | `SF` | req_0b744214-6281-459f-bd9c-b9bc9fd0e69a (asset b445dcce-8ae3-4a46-8804-ec0a18e266cd) | yes |
| `assets/sprites/tools/tool_magnetic_grapple_48.png` | tool | `SF` | req_6abcdefc-5612-4ceb-8415-93b22d6aed0a (asset eb595214-411e-4bf3-8305-41ad677fca40) | yes |
| `assets/sprites/tools/tool_ping_48.png` | tool | `SF` | req_55a24b53-8969-4d51-86a4-ba6db0d1a55c (asset 7d80c1a5-592d-4b09-83b7-b65b5527689e) | yes |
| `assets/sprites/tools/tool_reverse_gear_48.png` | tool | `SF` | req_28dc0970-c9d7-4f35-ac88-217bc953affc (asset 83d64771-cdef-41eb-8587-fd5f5a5d1c64) | yes |
| `assets/sprites/tools/tool_spare_tank_48.png` | tool | `SF` | req_8836c928-1e8b-428b-ab93-6feb72c52320 (asset 5b38b4b8-aa78-4de1-87aa-848e176d941a) | yes |
| `assets/sprites/tools/tool_thermal_siphon_48.png` | tool | `SF` | req_6f71b3a9-3045-4c08-844f-b26f0685e009 (asset cb1fc39e-a048-4dcf-b553-7cecc6991b53) | yes |
| `assets/sprites/ui/ui_badge_circle_16.png` | ui | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/ui/ui_badge_diamond_16.png` | ui | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/ui/ui_badge_square_16.png` | ui | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/ui/ui_badge_star_16.png` | ui | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/ui/ui_badge_triangle_16.png` | ui | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/ui/ui_btn_dim_24.png` | ui | `compose` | `scripts/art/draw_m5.py` kit (S5-06 menu kit: 9-slice button states, parchment card, check box, slider grabber) | yes |
| `assets/sprites/ui/ui_btn_down_24.png` | ui | `compose` | `scripts/art/draw_m5.py` kit (S5-06 menu kit: 9-slice button states, parchment card, check box, slider grabber) | yes |
| `assets/sprites/ui/ui_btn_hot_24.png` | ui | `compose` | `scripts/art/draw_m5.py` kit (S5-06 menu kit: 9-slice button states, parchment card, check box, slider grabber) | yes |
| `assets/sprites/ui/ui_btn_idle_24.png` | ui | `compose` | `scripts/art/draw_m5.py` kit (S5-06 menu kit: 9-slice button states, parchment card, check box, slider grabber) | yes |
| `assets/sprites/ui/ui_button_48.png` | ui | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/ui/ui_card_24.png` | ui | `compose` | `scripts/art/draw_m5.py` kit (S5-06 menu kit: 9-slice button states, parchment card, check box, slider grabber) | yes |
| `assets/sprites/ui/ui_cartridge_dim_80.png` | ui | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/ui/ui_cartridge_hover_80.png` | ui | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/ui/ui_cartridge_idle_80.png` | ui | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/ui/ui_cartridge_selected_80.png` | ui | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/ui/ui_cell_charged_16x24.png` | ui | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/ui/ui_cell_empty_16x24.png` | ui | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/ui/ui_check_off_16.png` | ui | `compose` | `scripts/art/draw_m5.py` kit (S5-06 menu kit: 9-slice button states, parchment card, check box, slider grabber) | yes |
| `assets/sprites/ui/ui_check_on_16.png` | ui | `compose` | `scripts/art/draw_m5.py` kit (S5-06 menu kit: 9-slice button states, parchment card, check box, slider grabber) | yes |
| `assets/sprites/ui/ui_chevron_16.png` | ui | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/ui/ui_deck_128x32.png` | ui | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/ui/ui_depth_marks_16x32.png` | ui | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/ui/ui_gem_16.png` | ui | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/ui/ui_grabber_12x20.png` | ui | `compose` | `scripts/art/draw_m5.py` kit (S5-06 menu kit: 9-slice button states, parchment card, check box, slider grabber) | yes |
| `assets/sprites/ui/ui_hatch_closed_32.png` | ui | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/ui/ui_hatch_lamp_32.png` | ui | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/ui/ui_hatch_open_32.png` | ui | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/ui/ui_hudplate_24.png` | ui | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/ui/ui_lip_fatal_8.png` | ui | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/ui/ui_o2_pipe_16x64.png` | ui | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/ui/ui_panel_48.png` | ui | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/ui/ui_plaque_64x24.png` | ui | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/ui/ui_rack_48x32.png` | ui | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/ui/ui_satchel_32.png` | ui | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/ui/ui_tooltip_48.png` | ui | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/ui/ui_well_16.png` | ui | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/ui/ui_wordmark_128x32.png` | ui | `script` | `scripts/art/draw_kit.py` | yes |
| `assets/sprites/walls/wall_face_foundations_64.png` | wall | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/walls/wall_face_shallows_64.png` | wall | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/walls/wall_face_streets_64.png` | wall | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/walls/wall_face_tunnels_64.png` | wall | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/walls/wall_face_vault_64.png` | wall | `script` | `scripts/art/draw_m5.py` | yes |
| `assets/sprites/walls/wall_grotto_foundations_208x224.png` | wall | `ramp` | `assets/sprites/Super Grotto Escape Files/Assets/Environment/Layers/tileset-2.png` | yes |
| `assets/sprites/walls/wall_grotto_shallows_208x224.png` | wall | `ramp` | `assets/sprites/Super Grotto Escape Files/Assets/Environment/Layers/tileset-2.png` | yes |
| `assets/sprites/walls/wall_grotto_streets_208x224.png` | wall | `ramp` | `assets/sprites/Super Grotto Escape Files/Assets/Environment/Layers/tileset-2.png` | yes |
| `assets/sprites/walls/wall_grotto_tunnels_208x224.png` | wall | `ramp` | `assets/sprites/Super Grotto Escape Files/Assets/Environment/Layers/tileset-2.png` | yes |
| `assets/sprites/walls/wall_grotto_vault_208x224.png` | wall | `ramp` | `assets/sprites/Super Grotto Escape Files/Assets/Environment/Layers/tileset-2.png` | yes |
| `assets/sprites/walls/wall_rock_foundations_480x656.png` | wall | `ramp` | `assets/sprites/underwater-diving-files/PNG/environment/tiles.png` | yes |
| `assets/sprites/walls/wall_rock_shallows_480x656.png` | wall | `ramp` | `assets/sprites/underwater-diving-files/PNG/environment/tiles.png` | yes |
| `assets/sprites/walls/wall_rock_streets_480x656.png` | wall | `ramp` | `assets/sprites/underwater-diving-files/PNG/environment/tiles.png` | yes |
| `assets/sprites/walls/wall_rock_tunnels_480x656.png` | wall | `ramp` | `assets/sprites/underwater-diving-files/PNG/environment/tiles.png` | yes |
| `assets/sprites/walls/wall_rock_vault_480x656.png` | wall | `ramp` | `assets/sprites/underwater-diving-files/PNG/environment/tiles.png` | yes |
