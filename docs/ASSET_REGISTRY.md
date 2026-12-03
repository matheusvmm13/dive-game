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

The builder fills this table in S4-06 (the wall props of section 5 for each stratum).

| Stratum | Wall props |
| :--- | :--- |
| Shallows | |
| Streets | |
| Tunnels | |
| Foundations | |
| Vault | |

## 10. Unused pack files

These files stay in the repository, untouched and unused: all enemies of `D` and `G` except the 3 fish, the other player animations of `G` (Run, Ladder, Ledge grab, Wall slide, Slide, Wall shoot), the Force-Field, the explosions that no row names, the `underwater-diving-files/PSD`, `GIF` and `code` folders, and the `underwater-fantasy-files/Assets/PSD` folder. No row may use them without a ruling.

## 11. Asset list (accepted sprites)

One row for each PNG in the game. The builder adds a row when a sprite passes the palette lock. The art audit reads this table (ART_BIBLE section 13).

| File | Group | Source type | Origin (pack file or ledger request ID) | Palette-lock |
| :--- | :--- | :--- | :--- | :-: |
