# Assets

This file owns the art rules: sizes, names, the master palette, the palette-lock step and the asset sources. Design rules are in [GDD.md](GDD.md) section 8. The Sprite Fusion log is [SPRITE_FUSION_LEDGER.md](SPRITE_FUSION_LEDGER.md). One-time owner steps are in [SETUP.md](SETUP.md).

## 1. Size table

All art is drawn at native size and shown 1:1. Nothing is scaled. (REQ-ART-001)

| Asset | Size (px) | Source |
| :--- | :-: | :--- |
| Glyphs | 16 | Sprite Fusion |
| Icons | 32 | Sprite Fusion |
| Tiles | 64 | Sprite Fusion |
| Relics | 64 | Sprite Fusion |
| Backpack slots | 64 | Sprite Fusion |
| Diver | 80 | ansimuz pack |
| Submarine | 128 | Sprite Fusion |
| Large props | 128 | Sprite Fusion |
| Backdrop layers | 1280x720 (designer's call) | ansimuz pack |

## 2. Naming scheme

- Use lower-case ASCII, digits and underscores. No spaces.
- Pattern: `<group>_<name>[_<variant>]_<size>.png`. `<size>` is the edge in px (`64`) or `1280x720`.
- Backdrop layers use `backdrop_<stratum>_<layer>_1280x720.png`. `<stratum>` is `shallows`, `streets`, `tunnels`, `foundations` or `vault`.
- An animation has one file per frame: `..._f01_64.png`, `..._f02_64.png`. The frame number is before the size.
- Folders (all `proposed:` until the M4 slices create them):

| Group | Prefix | Folder | Example |
| :--- | :--- | :--- | :--- |
| Glyph | `glyph` | `assets/sprites/glyphs/` | `glyph_arrow_up_16.png` |
| Icon | `icon` | `assets/sprites/icons/` | `icon_sonar_32.png` |
| Tile | `tile` | `assets/sprites/tiles/` | `tile_brittle_coral_64.png` |
| Relic | `relic` | `assets/sprites/relics/` | `relic_hidden_64.png` |
| Backpack slot | `slot` | `assets/sprites/icons/` | `slot_empty_64.png` |
| Prop | `prop` | `assets/sprites/props/` | `prop_streets_phone_booth_128.png` |
| Submarine | `sub` | `assets/sprites/props/` | `sub_hull_128.png` |
| Backdrop layer | `backdrop` | `assets/sprites/backdrops/` | `backdrop_vault_far_1280x720.png` |

- The ansimuz files keep their original names and stay in `assets/sprites/diving/`.
- Each sprite file name is unique across all folders.

## 3. Palette

**Status: proposed, owner may change at the M4 demo.** The author chose these values for a dark, deep-sea, moody look. Each value is concrete. Slice S4-02 locks them. Until then, a change is allowed and needs one edit of this file.

### 3.1 Master palette (32 colours)

The UI background is colour 02, `abyss` (`#0B1620`). The column "Text on abyss" gives the WCAG contrast ratio of that colour on `abyss`. A value of 4.5 or more means the colour is allowed for body text (WCAG AA). Other colours are for fills, edges and shadows.

| # | Name | Hex | Text on abyss |
| :-: | :--- | :--- | :-: |
| 01 | abyss-black | `#070D14` | 1.07 |
| 02 | abyss | `#0B1620` | 1.00 |
| 03 | deep-navy | `#11263A` | 1.18 |
| 04 | trench-blue | `#1A3A55` | 1.55 |
| 05 | kelp-shadow | `#123A36` | 1.46 |
| 06 | silt-dark | `#2B1D0C` | 1.12 |
| 07 | brass-shadow | `#3A2810` | 1.30 |
| 08 | rust-dark | `#4A2A1E` | 1.43 |
| 09 | shadow-plum | `#3A2A44` | 1.39 |
| 10 | slate | `#4A5A6A` | 2.58 |
| 11 | sea-blue | `#2F6A8C` | 3.10 |
| 12 | current-cyan | `#3FA3B8` | 6.21 |
| 13 | verdigris | `#3F8F7B` | 4.72 |
| 14 | kelp-green | `#3E7A4A` | 3.55 |
| 15 | moss | `#7A9A45` | 5.68 |
| 16 | brass-dark | `#6E4E1C` | 2.41 |
| 17 | silt-brown | `#8A6540` | 3.49 |
| 18 | rust | `#B2522E` | 3.60 |
| 19 | coral-red | `#D9604F` | 4.99 |
| 20 | concrete | `#8794A0` | 5.89 |
| 21 | brass | `#B58B3A` | 5.84 |
| 22 | brass-light | `#E2C36B` | 10.66 |
| 23 | gold | `#FFD34D` | 12.76 |
| 24 | parchment | `#E8D8AC` | 12.91 |
| 25 | parchment-dark | `#C8B07A` | 8.65 |
| 26 | ink-white | `#FFF4D0` | 16.61 |
| 27 | foam | `#BFE3E8` | 13.37 |
| 28 | signal-green | `#4FE0C0` | 11.09 |
| 29 | warn-amber | `#FFC53D` | 11.57 |
| 30 | alarm-red | `#FF6B5E` | 6.54 |
| 31 | violet-glow | `#C9A0F0` | 8.50 |
| 32 | tape-grey | `#A9B4BC` | 8.65 |

Rules for the palette:

- The author computed the ratios with the WCAG formula. Slice S4-03 re-checks them in the REQ-UI-014 test.
- Parchment cards use `silt-dark` ink on `parchment`. The ratio is 11.57.
- Text on a bright fill (`signal-green`, `warn-amber`, `alarm-red`, `brass-light`) uses `abyss-black`. All ratios are 6.98 or more.
- Colours in `UiKit.gd` that are not in this table are mapped to the nearest master colour in slice S4-03.
- Transparent pixels (alpha 0) are always allowed. A pixel with partial alpha is not allowed.

### 3.2 Stratum ramps

Each stratum has one ramp of 6 master colours, from dark to light. A ramp holds only master colours. Tiles, hazards and UI sprites use the full master palette. (REQ-ART-003)

| Stratum | Mood | Ramp (dark to light) |
| :--- | :--- | :--- |
| Shallows | Sunlit blue water | deep-navy, trench-blue, sea-blue, current-cyan, foam, brass-light |
| Streets | Brown silt and haze | abyss, silt-dark, slate, silt-brown, parchment-dark, warn-amber |
| Tunnels | Cold grey and plum | abyss-black, shadow-plum, slate, concrete, tape-grey, violet-glow |
| Foundations | Rust and toxic yellow | abyss-black, rust-dark, rust, concrete, moss, warn-amber |
| Vault | Dark teal and brass | abyss-black, kelp-shadow, verdigris, brass-dark, brass, gold |

### 3.3 Palette-lock step

The step has two parts. (REQ-ART-002)

1. **Snap.** Run the Sprite Fusion tool `snap_to_palette` with the master palette of section 3.1 on each batch. Sprite Fusion does not save a snap in its library, so the builder saves each snapped file into the project itself, at the path of section 2.
2. **Verify (the gate).** The local check reads every pixel of every sprite and compares it with the master palette. One off-palette pixel fails the step. The snap does not replace this check.

- Command: `python3 -I scripts/palette_lock.py assets/sprites` (the script is defined in slice S4-02). It needs a PNG reader: Pillow, or a small PNG decoder inside the script (stdlib `zlib` only). Slice S4-02 chooses one and records the ruling. Installing Pillow is an action outside the repo (stop rule 5); a decoder in the script needs no install.
- The script reads the hex values of section 3.1 of this file. It has no other palette list.
- Exit code 0: every pixel is on the palette or fully transparent. Exit code 1: at least one pixel is off the palette. The output names the file, the pixel and the colour.
- Test fixture: `tests/fixtures/off_palette.png` has one off-palette pixel. The command must fail on it.
- Save the output for all sprites and for the fixture in `docs/evidence/M4/palette-lock.txt`.
- Run the step after every new or changed sprite.
- Remap, never accept: a Sprite Fusion sprite with off-palette pixels is snapped again (`snap_to_palette`) or remapped to the nearest master colour, or rejected. The ledger row says which.

## 4. ansimuz pack

- The art is by Luis Zuno (@ansimuz). It is public domain. Credit is optional but welcome. The license is [public-license.txt](../assets/sprites/diving/public-license.txt).
- The music is by Pascal Belisle. The music license says: use it as long as you give appropriate credit. Credit is required for the music.
- The credit line comes from the license file, word for word. Settings > Credits shows it.
- The music files are **not** in the repo. The owner adds them to `assets/audio/music/` with the license file (see [SETUP.md](SETUP.md)). Without the files, the game runs with no music and no error.

| Use | File in `assets/sprites/diving/PNG/` | Note |
| :--- | :--- | :--- |
| Diver (idle) | `player/player-idle.png` | Native size 80 px |
| Diver (swim) | `player/player-swiming.png` | The file name has this spelling. Keep it. |
| Backdrop far layer | `environment/background.png` | Remap to the master palette (slice S4-02) |
| Backdrop near layer | `environment/midground.png` | Remap to the master palette (slice S4-02) |
| Bubbles | `FX/bubbles.png` | Check the size and palette before use |

## 5. Sprite Fusion

Source: the Sprite Fusion "AI Agents" documentation page, read by the owner on 2026-12-02. The doc pages for each tool are under <https://www.spritefusion.com/docs/ai-agents>. The builder checks at the pre-flight (section 5.3) that the tools exist in its MCP client.

### 5.1 What it is used for

Sprite Fusion makes the tiles, relics, icons and props. The builder calls it through MCP. Every request goes in [SPRITE_FUSION_LEDGER.md](SPRITE_FUSION_LEDGER.md), also a rejected one.

### 5.2 MCP setup

- MCP URL: `https://www.spritefusion.com/mcp`. The owner connects it once ([SETUP.md](SETUP.md) section 4).
- Sign-in: in the browser, once. No API key is used. The builder never stores a login or a token in the repo.
- Generated sprites and animations go into the Sprite Fusion library. The builder downloads each file into the project. Palette snaps and normal maps are not saved in the library: the builder saves those files itself.
- Tag every result with the game name `no-oxygen-included`. To find a result later, search the library by that tag.
- A result has an asset ID. A later edit, style request, direction set or animation uses the asset ID as input. Write it in the ledger.

### 5.3 Pre-flight (art milestone M4, slice S4-01)

Do these steps once, before the first batch.

1. Confirm that the Sprite Fusion MCP is connected and signed in. If it is not, stop (stop rule 1).
2. List the MCP tools. Check that each tool of section 5.4 exists. Write the date in the last column.
3. Find the credit cost of one request for each tool that the game uses. Fill the column "Credits per request". If the tool does not show a cost, the first real request of the first batch is the probe: read the credits used from the result and log it.
4. Make the first batch of slice S4-01 (ROADMAP.md): the hidden relic and 3 tiles, with `generate_sprites`, then `snap_to_palette` (section 3.3). Log each request. This batch is the only work that runs before the cap is set.
5. Write the credits used by the batch in section 5.5.
6. Stop (stop rule 3) and ask the owner to set the credit cap in section 5.5.

### 5.4 Tool list and cost

The tools come from the "AI Agents" page. The credit costs are blank. The builder fills them at the S4-01 pre-flight.

| Tool | What it does | Used in v1 | Credits per request | Checked on (date) |
| :--- | :--- | :--- | :-: | :--- |
| `generate_sprites` | Makes new sprites from a prompt (size, palette) | yes: tiles, relics, icons, props | | |
| `edit_sprite` | Changes an existing sprite (asset ID) | yes: fixes | | |
| `generate_sprites_in_style` | Makes new sprites in the style of a given sprite | yes: one style for all sprites | | |
| `create_8_directions` | Makes 8 direction views of a sprite | only if a slice says so | | |
| `animate_sprite` | Animates a sprite (frames) | yes: looped props | | |
| `snap_to_palette` | Snaps a sprite to a given palette (Palette Snapper). The result is not saved in the library. | yes: every batch (section 3.3) | | |
| `create_normal_map` | Makes a normal map | no: the game has no lighting | | |
| `list_vfx`, `get_vfx` | Lists and gets ready-made effects | no, unless a slice says so | | |

### 5.5 Credit cap

- Credit cap: TODO (the owner writes the number here after the first batch of S4-01).
- Credits used by the first batch of S4-01: TODO (the builder writes the number here, then stops).
- Rule: stop at the credit cap.
- The first batch of slice S4-01 (the hidden relic and 3 tiles) is the only work that runs with no cap. After it, the builder writes the credits used above and stops (stop rule 3) until the owner sets the cap here.
- After that, before each request, add the credits used so far (the ledger total) and the cost of the next request. If the sum is above the cap, do not send the request. Stop (stop rule 3) and tell the owner the credits used, the sprites made and the sprites not made.
- Only the owner sets or raises the cap.

### 5.6 Style rules for prompts

- Name the size from section 1 and the master colours of section 3 in every prompt.
- Ask for a dark, deep-sea, moody look. Follow the Look rules of [GDD.md](GDD.md) section 8.1.
- Keep one style across all sprites: give an accepted sprite to `generate_sprites_in_style`.
- Tag every result `no-oxygen-included`.
- Run the palette-lock step (snap, then the local check) on every result before you mark it accepted.

## 6. Asset list

One row per sprite. Every row names its source (REQ-ART-004). The builder adds rows as sprites are accepted.

| Sprite file | Source | Ledger row (Request ID) | Palette-lock |
| :--- | :--- | :--- | :-: |
| | | | |
