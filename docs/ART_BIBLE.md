# Art Bible

This file owns the look of the game: palette, world, character, ledges, belt, feel and the consistency checks. [ASSETS.md](ASSETS.md) owns file sizes, names, folders and the Sprite Fusion rules. [ASSET_REGISTRY.md](ASSET_REGISTRY.md) owns the source of each sprite. Rules of play are in [GDD.md](GDD.md). When this file and the GDD differ on a visual rule, this file wins and the GDD gets the fix.

The picture to aim at: [docs/Concept/07-ledge-mock.png](Concept/07-ledge-mock.png). It is a rough mock. It shows the order of things, not the final art.

Words in this file: **ledge** is the sprite of one tile. **Cartridge** is one belt card. **Ramp swap** is a recolour of a pack layer by brightness rank. **Anchor** is an approved sprite that is the style source for later Sprite Fusion work.

## 1. Pillars

1. **Readable first.** At 1280x720 the player reads each ledge, each cartridge and the character in under a second. A sprite that is pretty and not readable fails.
2. **One palette.** 16 colours. No other colour exists in any PNG.
3. **Heavy and wet.** The character is heavy. Water makes every move slow. Every action bursts bubbles.
4. **The world is the UI.** Each HUD element is an object in the world (section 10).
5. **Reuse before generate.** Sprite Fusion makes only what the packs cannot give.

## 2. Palette

### 2.1 The 16 colours

The owner chose these colours. Only the owner changes them. The ratio is the WCAG contrast of the colour on `ink` (`#111215`). A ratio of 4.5 or more allows the colour for body text.

| # | Name | Hex | Role | On `ink` |
| :-: | :--- | :--- | :--- | :-: |
| 01 | ink | `#111215` | Outline, deepest shadow, text on bright fills | 1.00 |
| 02 | ink-plum | `#151015` | Warm black: sky void, shadow under brass | 1.00 |
| 03 | deep | `#173542` | Backdrop base, panel fill | 1.45 |
| 04 | trench | `#2b454f` | Backdrop mid, wall rock, deck | 1.84 |
| 05 | kelp-teal | `#184b4b` | Backdrop and rock shade | 1.91 |
| 06 | kelp | `#314e3f` | Plant shade, Streets ramp | 2.04 |
| 07 | moss | `#4f5d42` | Plant mid, Streets ramp | 2.66 |
| 08 | sea | `#3a708e` | Ledge body, water light | 3.47 |
| 09 | current | `#699fad` | Ledge top face, reachable signal, light water | 6.39 |
| 10 | sage | `#9a9f87` | Concrete, tape, quiet text | 6.85 |
| 11 | parchment | `#ede6cb` | Text, card paper, bubbles, steam | 14.97 |
| 12 | gold | `#f5d893` | Reward, selected, highlight | 13.49 |
| 13 | amber | `#e8b26f` | Character suit, warning signal, sand | 9.84 |
| 14 | brass | `#b6834c` | Brass instruments, character trim | 5.65 |
| 15 | bronze | `#704d2b` | Brass shade, wood, rust | 2.48 |
| 16 | oxblood | `#40231e` | Danger shade, ink on parchment | 1.32 |

### 2.2 Rules

- **Lock.** Every pixel of every PNG is one of these 16 colours or is fully transparent (alpha 0). A pixel with partial alpha fails. `scripts/art/palette_lock.py` is the gate (ASSETS.md section 3).
- **Dim and vignette are PNG dither overlays**, not alpha (section 4.6). They pass the lock.
- **Runtime effects are allowed** and are not stored in files. They are only these: a screen fade, an alpha fade of a whole node, a flash tint on hit (`parchment`), a dim for a disabled control (modulate to `trench`), and bubble fades. A new runtime effect needs a row in the juice table (section 12).
- **No red, no bright cyan, no green.** Signals use `current`, `amber` and a striped pattern (section 2.3). Shape or pattern always backs up colour, so colour is never the only signal.
- **Text colours on dark** (ratio of 4.5 or more on `ink`): `current`, `sage`, `parchment`, `gold`, `amber`, `brass`.
- **Value rule.** A backdrop uses only the 3 darkest colours of its stratum ramp (section 2.4), and at most 1 accent in a prop. Things the player acts on use lighter colours: ledges, character, cartridges. The character against its ledge top keeps a luminance ratio of 3:1 or more. The value gate checks it (section 13).

### 2.3 Signals

| State | Look |
| :--- | :--- |
| Reachable, 6 or more O2 left | The ledge lip glows `current` |
| Reachable, 1 to 5 O2 left | The ledge lip glows `amber` |
| Reachable, blackout | The ledge lip shows diagonal stripes of `amber` on `oxblood`, and an X glyph on the ledge front |
| Selected | `gold` outline on the cartridge or the ledge lip |
| Cannot play | The cartridge dims to the `trench` ramp, and shakes once with a plain-text reason |
| Low O2 | The O2 pipe flashes `amber`, and the helmet hisses bubbles faster |
| Blackout next turn | The O2 pipe flashes `parchment` and `oxblood` |

### 2.4 Text pairs

These pairs are the list for REQ-UI-014 (all are 4.5 or more, or marked large text at 3.0 or more).

| Text | On | Ratio |
| :--- | :--- | :-: |
| `parchment` | `ink` | 14.97 |
| `gold` | `ink` | 13.49 |
| `amber` | `ink` | 9.84 |
| `current` | `ink` | 6.39 |
| `sage` | `ink` | 6.85 |
| `brass` | `ink` | 5.65 |
| `parchment` | `deep` | 10.33 |
| `gold` | `deep` | 9.31 |
| `amber` | `deep` | 6.79 |
| `current` | `deep` | 4.41 (large text only) |
| `parchment` | `trench` | 8.12 |
| `gold` | `trench` | 7.32 |
| `amber` | `trench` | 5.34 |
| `parchment` | `bronze` | 6.03 |
| `parchment` | `oxblood` | 11.36 |
| `oxblood` | `parchment` | 11.36 |
| `oxblood` | `gold` | 10.24 |
| `oxblood` | `amber` | 7.47 |
| `ink` | `amber` | 9.84 |
| `ink` | `gold` | 13.49 |
| `ink` | `current` | 6.39 |
| `ink` | `sage` | 6.85 |

Do not use: `current` on `trench` (3.47), `sage` on `trench` (3.72), `sea` on `ink` (3.47), `current` on `sea` (1.84).

### 2.5 Stratum ramps

Each stratum has a ramp of 5 colours (dark to light) and 1 accent. A ramp swap recolours a pack layer by brightness rank onto the ramp. Backdrops use the 3 darkest colours (value rule). Ledge bodies and wall rock use the full ramp.

| Stratum | Ramp (dark to light) | Accent |
| :--- | :--- | :--- |
| Shallows | `deep`, `trench`, `sea`, `current`, `parchment` | `gold` |
| Streets | `ink-plum`, `kelp`, `moss`, `sage`, `parchment` | `amber` |
| Tunnels | `ink`, `deep`, `kelp-teal`, `trench`, `current` | `sage` |
| Foundations | `ink-plum`, `oxblood`, `bronze`, `brass`, `amber` | `gold` |
| Vault | `ink`, `deep`, `kelp-teal`, `brass`, `gold` | `parchment` |

The ramps are a first try. The owner may change them at the M4 demo. Change them in this table only.

## 3. Pixels and sizes

- One art pixel is one screen pixel. No sprite scales. No sprite rotates, except a tween for a short effect. The base window is 1280x720.
- A pack sprite keeps its pixel density. A 16 px piece of the cave tileset stays 16 px. A ledge is 4x4 of them or a new sprite at the same density.
- A prop smaller than a ledge is fine.
- Backdrop layers are native size, tiled across the screen. Nothing stretches them. A tiled layer must join at its edges.
- Sizes (the master list is [ASSETS.md](ASSETS.md) section 1): character frame 32x38, ledge 64x64, cartridge 80x80, card art and tool art 48, relic 64, hidden relic in the dive 32, glyph 16, submarine 128, large prop 128, backdrop 1280x720.

## 4. The world

### 4.1 The shaft

The trench is one rock face. Each ledge sticks out of it. A ledge has a top face (about 14 px) for the character, a front face, and a drop shadow on the wall behind it.

Layers, back to front:

1. **Far water.** Pack far layer, ramp swapped, 3 darkest colours. Moves slowest.
2. **Mid water.** Pack mid layer (the ansimuz midground or a cave layer), ramp swapped. Fish swim here (section 4.4).
3. **Rock face.** A wall of pack rock down the middle and along both edges. It holds the wall props (section 4.3).
4. **Drop shadows** of the ledges, on the rock face.
5. **Ledges.**
6. **Character**, cartridges in flight, bubbles, steam.
7. **Foreground** kelp and rock at the screen edges. It never covers a ledge or the character.

### 4.2 Organic layout

The layout is drawn, not logical. The core never sees it.

- A presenter (`TrenchLayout`) places each ledge from the run seed and the row number. The result is the same on every run with the same seed.
- Sideways offset: a seeded value from -56 to +56 px from the column centre. Two ledges in a row never share an offset sign more than 2 times in a row.
- Row pitch: a seeded value from 96 to 128 px. The minimum 96 px keeps the ledge above from hiding the character (character 38 px, top face 14 px).
- A fork is two ledges side by side, 144 px apart, at the same row.
- The submarine hangs at the top of the first row.
- The camera follows the character down.

### 4.3 Wall props

Props fill the space between ledges so the shaft feels like a place. Each stratum has a prop set. A seeded placer puts 2 to 4 props between each pair of rows. Props never overlap a ledge top face. A prop is a pack sprite (coral, kelp, ruin pieces, pipes, crates) or a Sprite Fusion prop. The 3 story props of each stratum (GDD section 5.9) appear at least once per dive. The story silhouette sits in the mid-water layer.

### 4.4 Life and light

- Fish: the 3 ansimuz fish (`fish`, `fish-dart`, `fish-big`), recoloured, swim across the mid layer. 4 to 6 on screen. They do not react to the player. They stop with the motion toggle off.
- Bubbles: the ansimuz bubbles sprite rises from the seabed in the far layer.
- Light shafts: M7. They are drawn as dither bands in `current` and fade with depth.

### 4.5 Other screens

The 7 other screens are rooms of the submarine. One interior backdrop at 1280x720, with 3 variants, is built from pack props (console, terminal, pipes, crates) plus a few Sprite Fusion pieces.

| Screen | Room |
| :--- | :--- |
| Title | The deck at the surface, sunlit blue (the Shallows ramp), and a wordmark plate in brass |
| Sorting Bench | A workbench with parchment cards and brass trays |
| Codex | A relic cabinet. A found relic shows its sprite. An unfound relic is a silhouette in `ink`. |
| Stratum Result, Run End | A log desk with the Archive stamp |
| Settings, Pause | A brass control panel with dials and switches |

### 4.6 Light

The game has no real lighting. Light is painted and then shown with dither overlays. A dither overlay is a PNG that holds `ink` pixels in a fixed pattern and alpha 0 elsewhere, so it has no partial alpha.

- **Painted light.** Light comes from the top left on every sprite (section 14). Ledge top faces are the lightest part of the scene.
- **Depth dim.** Each stratum dims with depth in 3 steps: 25 percent, 50 percent and 75 percent `ink` dither (checker patterns), drawn over the far and mid layers only. Never over ledges, the character or cartridges. The step follows the depth of the character in the stratum (first third, second third, last third).
- **Low O2 tunnel vision.** A dither frame of `ink` grows in from the screen edge as O2 falls: none above half O2, 1 step at half, 2 steps at 5 or less, 3 steps on the turn before a blackout. It never covers the middle 640x480 area. The motion toggle off keeps the steps and removes the animation between them.
- **Orb glow.** The buried orb is the one light source in the rock. It pulses (4 frames). It does not light the ledges around it.
- **No lamp.** The character has no helmet lamp.
- **Light shafts.** M7. Dither bands in `current`, from the top left, fading with depth.

## 5. The character

### 5.1 Source

The character is the Super Grotto Escape player (`assets/sprites/Super Grotto Escape Files/Assets/Characters/Player`). Each frame is 32x38. The pack has 8 colours. The builder recolours each frame with an explicit map, never a nearest-colour map, so the character reads on dark water.

| Pack colour | Becomes |
| :--- | :--- |
| `#ecb700` (suit) | `amber` |
| `#ec6f00` (arms, boots) | `brass` |
| `#aa5000` | `bronze` |
| `#926a2f` (belt) | `bronze` |
| `#782d18` | `oxblood` |
| `#333331` (outline) | `ink` |
| `#426097` (visor shade) | `sea` |
| `#4999bb` (visor light) | `current` |

Rules: the character always faces the camera in idle. A hop sideways flips the sprite. The helmet is the bubble source. The character has no gun. The shoot frames serve as "use a tool".

### 5.2 State map

| State | Frames | Source |
| :--- | :--- | :--- |
| Idle (breathing) | Idle f01 to f06, loop | Pack |
| Hop, rise | Jump f01 | Pack |
| Hop, fall | Jump f02 | Pack |
| Land | Duck f01 to f04, one pass | Pack. The squash. |
| Dive past tiles | Jump f02, stretched 1.0 x 1.25 for the fall | Pack and tween |
| Use a tool | Shoot f01 to f04 | Pack |
| Hurt (hazard) | Hurt f01 to f03 | Pack |
| Turn, celebrate | Spin f01 to f08 | Pack |
| Smash coral | Run Shoot f01 to f06 | Pack |
| Drown (blackout) | 4 frames: limp, sinking, bubbles rising | Sprite Fusion (`edit_sprite`, then `animate_sprite`) from the recoloured Idle f01. Fallback: Hurt. |
| Collect treasure | 4 frames: holds the relic up | Sprite Fusion, same way. Fallback: Spin. |
| Run, ladder, ledge grab, wall slide, slide | Not used | Pack |

### 5.3 Motion

The character is heavy and water is thick. All numbers are first values. The owner tunes them at the demo.

- **Scripted.** The turn result tells a presenter where to go. A tween plays the arc. There is no physics body. The landing line is the stand point of the ledge: a point on the top face stored in the tile data (`stand_point`).
- **Hop.** Rise 0.35 s, ease-out. Fall 0.35 s, ease-in. Both are slow. The arc height is the larger of 24 px and 0.4 x the distance.
- **Dive past tiles.** Slow fall, 0.3 s per row, with a stretch. It ends in a land.
- **Land.** The Duck frames play at 0.06 s each (0.24 s). A burst of bubbles follows. The bigger the drop, the bigger the burst.
- **Jump around.** The character may land on the front half or the back half of the top face. During a hop the draw order flips behind or in front of a prop on the ledge. This is visual. It changes no rule.
- **Motion toggle off.** The character moves at once. One frame of Duck shows. No particles play.

## 6. The ledges

Each ledge is a 64x64 sprite. The top face is about 14 px. The body is about 40 px. The effect of the tile is part of the rock. One sprite for each tile type is the anchor; each stratum recolours it by ramp swap.

| Tile | Look | Motion |
| :--- | :--- | :--- |
| Empty Sand | Plain ledge with an `amber` sandy top | None |
| Brittle Coral | Coral grows on the ledge | Sways. Smash: 4 frames, then the ledge is plain. |
| Ocean Current | Ledge with flow lines and arrows on the front | Lines scroll in the flow direction |
| Thermal Vent | A vent hole in the top face and a steam column | Steam loops |
| Cable Snag | A cable wraps the ledge and hangs loose | Cable sways. Tug on a snag. |
| Silt Cloud | Ledge under a drifting silt puff | Puff drifts |
| Toxic Pocket | A pocket in the front face that bubbles | Bubbles loop. Hiss on trigger. |
| Sealed Case | A locked case set in the rock | Opens: 3 frames |
| Lost Loot | A scatter of dropped relics on the top | Glint |
| Fork | Two ledges with a split marker between them | None |
| Hidden relic | A glowing orb buried in the front face. All tiers look the same. | The glow pulses, 4 frames |
| Revealed relic | Same ledge. The orb shows the tier shape, numeral and pips. | The glow pulses |

Rules:

- Each tile has a unique silhouette and a 16 px glyph on its front face. This replaces the old colour-and-shape badge.
- A picked relic leaves a dark hole in the rock.
- The ledge `lip` is the top edge, 2 px high. The signal glow (section 2.3) draws on it.
- The wall behind a ledge shows its drop shadow, an `ink` shape offset 6 px right and 10 px down.

### 6.1 Relic reveal

Tier badges keep their shapes. Their colours are a value ramp from the palette. The numeral is drawn in `ink` on the colour (all pairs are 6.39 or more).

| Tier | Shape | Colour | Numeral | Pips |
| :---: | :--- | :--- | :---: | :-: |
| 1-dot | Circle | `current` | I | 1 |
| 2-dot | Diamond | `sage` | II | 2 |
| 3-dot | Triangle | `amber` | III | 3 |
| 4-dot | Square | `gold` | IV | 4 |
| 5-dot | Star (drawn shape) | `parchment` | V | 5 |

Stages of a buried relic:

1. **Hidden.** The orb pulses. It is the same for every tier. A "glitter" of 2 px sparks in `gold` shows now and then.
2. **Scan (Sonar, Ping, Sonar Level II).** A ring of `gold` dither pixels sweeps out from the character in 0.5 s. A hidden orb that the ring reaches flares (2 frames of `parchment`), then shows its badge: the tier shape in the tier colour, the numeral in `ink`, and one pip for each dot under the badge. The ring stops at the scan range of the card.
3. **Blocked.** An orb inside a Silt Cloud flickers for 0.3 s (2 frames of `sage`) and stays hidden. A plain-text line near the belt says "Silt blocks the scan".
4. **Revealed.** The badge stays on the orb, and the orb still pulses. The tooltip shows the 64 px relic sprite, the name and the points (`RELIC 8 PTS`, or `RELIC ? PTS` when the points are not known). The ledge shows only its short caption from GDD section 5.2 (`RELIC 8 PTS`), never the relic name.
5. **Picked.** The orb pops out, the collect-treasure frames play, and the ledge becomes a plain ledge with a dark hole in the rock.

## 7. The belt

### 7.1 Conveyor of cartridges

The belt is a deck conveyor at the bottom of the screen. It carries 5 square cartridges of 80x80 px, in slots 1 to 5, left to right. The deck has rollers that turn when the belt moves.

Cartridge anatomy (the sprite stays minimal):

- A brass frame with 4 rivets.
- A dark window with the 48 px card art.
- A slot plate at the bottom left with the slot number, which is the strength. Power Cell pips show above the plate when a cell is spent on it.
- The hatches are on the deck, not on the cartridge (section 7.3).

The name, the effect and the numbers are in the tooltip on hover or select. The sprite has no text other than the slot number.

### 7.2 Play

- Input: click the cartridge, or press the key 1 to 5. Enter confirms. There is no drag.
- A card with no target (Rebreather, Sonar, Salvage): it plays at once.
- A card with a target (Propellers, Tow Cable): the cartridge lifts and glows. The reachable ledge lips glow in their signal colour. A click on a lip previews it. A second click on the same lip, or Enter, commits. Esc or a click on empty water drops the preview and returns the cartridge.
- **The card moves.** On commit, the cartridge lifts out of its slot, arcs to the character (0.35 s), bursts bubbles at the helmet, and then drops on Slot 1 with a clunk. The cartridges to its left slide right on the rollers. All the cartridges bounce once.
- With the motion toggle off, the cartridge moves at once with no arc.

### 7.3 Hatches and Power Cells

- Under slots 3, 4 and 5 the deck has a hatch button. A click cycles (flushes) that cartridge. The hatch under Slot 5 has a lamp. The lamp lights when the flush earns a Power Cell.
- A cartridge in slot 1 or 2 has no hatch. A click on the deck there shakes the cartridge once and shows the plain-text reason.
- Power Cells sit in a rack on the submarine hull. They spend as they do today, by click or key. The rack lights up one lamp for each cell.

## 8. Tooltips

A tooltip is a parchment note pinned near the thing. It uses `oxblood` ink on `parchment`. It holds the plain name, the effect, and the numbers. It opens on hover or select. It is the only place for detailed effect text.

## 9. Relics and tools

- 15 relics and the hidden relic. Each relic is a 64x64 sprite of a 2000s object (USB stick, burned CD, wired earbuds, flip phone, digital camera, Game Boy Advance, iPod, camcorder, netbook, games console, external hard drive, GPS unit, weather logger, seed vault, tape archive). The hidden relic has 1 sprite for all tiers.
- 5 card arts (the belt cards) and 12 tool arts (the tool hand), all at 48x48. One style, one outline, one light direction.
- A relic in the dive is the 32x32 hidden relic orb. After pick-up, the 64 px sprite shows in the backpack, at the bench and in the Codex.

## 10. Diegetic HUD

| HUD element | In-world object |
| :--- | :--- |
| O2 gauge and next drain | A vertical brass pipe on the left wall. Its fill is the O2. A tick on the pipe shows the next drain. Low O2 makes the helmet hiss bubbles. |
| Ledger gauge (AP and quota) | A brass plaque on the submarine hull at the top |
| Backpack | A satchel panel on the right wall. Relics hang in its pockets. |
| Depth | Painted depth marks on the wall that scroll |
| Power Cells | A rack of cells on the hull |
| Belt | The deck conveyor (section 7) |
| Tooltips | Parchment notes pinned near the thing |

Text on any of these meets section 2.4. A HUD number uses Atkinson Hyperlegible Bold with tabular digits.

## 11. Fonts

The fonts are in `assets/fonts`. Pixel faces (Silkscreen, Press Start 2P) draw unsmoothed at exact sizes. The sans face draws smoothed at 9 to 20 px. Text colours follow section 2.4.

## 12. Juice table

One row for each event. The sound cue names are the events of GDD section 8.3. Numbers are first values.

| Event | Motion | Particles | Camera |
| :--- | :--- | :--- | :--- |
| Card play | The cartridge arcs to the character (section 7.2) | 8 to 14 bubbles at the helmet | None |
| Belt slide | Cartridges slide right 0.2 s, one bounce | None | None |
| Flush | The cartridge drops through its hatch, then returns to Slot 1 | 4 bubbles at the hatch | None |
| Power Cell gain | A lamp lights on the rack, a cell pops in | 3 sparks in `gold` | None |
| Power Cell spend | The cell flies to the cartridge | 3 sparks | None |
| Tool play | Shoot frames | 6 bubbles | None |
| Hop | Rise and fall (section 5.3) | 2 bubbles on the rise | None |
| Land | Duck squash | 6 to 14 bubbles by drop height | 1 to 3 px shake for 2 rows or more |
| Relic pick-up | Collect-treasure frames, relic pops up and goes to the satchel | Pack "pick feedback" burst in `gold` | None |
| Scan (Sonar, Ping) | The ring sweeps out (section 6.1). Orbs flare, then show their badge. | A ring of `gold` dither pixels | None |
| Scan blocked by Silt | The orb flickers and stays hidden | None | None |
| Tier reveal | The badge settles on the orb with one bounce | 3 `gold` sparks | None |
| Coral smash | Smash frames, coral breaks | 6 coral chips in `brass`, 4 bubbles | 2 px shake |
| Vent hiss | Steam column surges | Steam puffs in `parchment` | None |
| Current push | Flow lines speed up, the character slides | Streaks in `current` | None |
| Cable Snag tug | The cable snaps tight, the character jerks | None | 2 px shake |
| Toxic Pocket hiss | The pocket bursts | Bubbles in `moss` and `kelp` | None |
| Sealed Case open | 3 frames | A glint in `gold` | None |
| Low O2 alarm | The O2 pipe flashes `amber`. Tunnel vision steps in (section 4.6). | Fast helmet bubbles | None |
| Blackout | Drown frames, the screen fades to `ink` | Bubbles rise | 3 px shake once |
| Surface | The character rises to the submarine | A column of bubbles | None |
| Archive stamp | The stamp slams on the log, the gold fills | Dust in `parchment` | 2 px shake |
| Scrap | The relic drops into a bin | 3 bubbles | None |
| Bench Confirm | Brass lever pulls | None | None |
| QUOTA MET stamp | A big stamp slams | Sparks in `gold` | 3 px shake |
| UI move, confirm, back | The focus frame slides, a click lights | None | None |
| Codex NEW | A silhouette flips to its sprite | A small flare in `gold` | None |

The motion toggle off removes all particles and shakes and makes each move instant. The shake toggle off removes only the shakes.

## 13. Consistency checks

These checks run in G1 and G2. They are proposed in M4 slices and are listed in [ASSETS.md](ASSETS.md) section 6.

| Check | What it proves | Command or step |
| :--- | :--- | :--- |
| Palette lock | Every pixel is one of the 16 colours or alpha 0 | `python3 -I scripts/art/palette_lock.py assets/sprites` |
| Art audit | Each file name, folder and size matches the registry. No partial alpha. No scale other than 1. | `python3 -I scripts/art/art_audit.py` |
| Registry check | Each PNG has one row in ASSET_REGISTRY.md with its source | `python3 -I scripts/art/art_audit.py --registry` |
| Value check | A backdrop has only its 3 darkest ramp colours. The character against its ledge top has 3:1 or more. | `python3 -I scripts/art/value_check.py` |
| Consistency board | One screenshot of all new sprites at 1:1 on one screen, beside the pack character and a pack ledge piece | `docs/evidence/M4/board.png` |
| Anchor gate | The owner approves the 4 anchors on the board before bulk Sprite Fusion work | ASSETS.md section 5.3 |
| Owner demo | The owner judges feel and look | `docs/demo/M4.md` |

## 14. Sprite Fusion rules for this game

Sprite Fusion makes only what [ASSET_REGISTRY.md](ASSET_REGISTRY.md) lists as "Sprite Fusion". The steps and the cost rules are in [ASSETS.md](ASSETS.md) section 5.

Every prompt starts with this block, then names the object:

```
Pixel art, native size <W>x<H>, transparent background, no anti-aliasing,
1 px outline in #111215, light from the top left, 3 shades and 1 highlight per material.
Use only these colours: #111215 #151015 #173542 #2b454f #184b4b #314e3f #4f5d42 #3a708e
#699fad #9a9f87 #ede6cb #f5d893 #e8b26f #b6834c #704d2b #40231e.
Dark, wet, weathered deep-sea look. Object is centred with 2 px padding.
```

Rules:

- The first batch is the 4 anchors: 1 relic, 1 card art, 1 prop and 1 ledge. The owner approves them on the board.
- Each later sprite uses `generate_sprites_in_style` with an approved anchor as the style source. The ledger names the anchor asset ID.
- A ledge prompt shows the base ledge of the pack as the shape: top face, front face, jagged lower edge. The effect is part of the rock.
- The result goes through `snap_to_palette` and then the local palette lock. A sprite that fails is snapped again, remapped or rejected.
- Spend order when credits are short: (1) the 5 Sprite Fusion ledges and the hidden relic, (2) the 5 card arts and the 12 tool arts, (3) the room backdrop and its 3 variants, (4) 15 relics, (5) the 2 poses, (6) the submarine, (7) the 5 silhouettes and 15 props, (8) up to 2 extra story backdrops for each stratum. Items 6 to 8 fall back to pack props and layers.

## 15. Builder checklist before a demo

1. `palette_lock` and `art_audit` pass.
2. The consistency board shows no sprite with a different outline, light or pixel density from the rest.
3. Each ledge type is told apart from the others by silhouette alone (shrink the screenshot to 160x90 to test).
4. The character is visible on every ledge of every stratum.
5. No sprite scales.
6. No signal uses red, bright green or bright cyan. Each signal follows section 2.3.
7. Each action in the juice table plays its motion and bubbles. The toggles turn them off.
8. Each HUD element is an object of section 10.
9. The ASSET_REGISTRY row of each new sprite is filled.
10. Each Sprite Fusion request has a ledger row.

## 16. Out of scope

- A new palette colour.
- Real physics for the character.
- Dragging cartridges or cells.
- Enemies. The fish are decoration.
- Sound files. M7 owns sound.
- Light shafts and screen transitions before M7.
