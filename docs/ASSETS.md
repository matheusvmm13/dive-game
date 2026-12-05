# Assets

This file owns the file rules: sizes, names, folders, the art scripts, the pack licences and the Sprite Fusion steps. The look is in [ART_BIBLE.md](ART_BIBLE.md). The source of each sprite is in [ASSET_REGISTRY.md](ASSET_REGISTRY.md). The Sprite Fusion log is [SPRITE_FUSION_LEDGER.md](SPRITE_FUSION_LEDGER.md). One-time owner steps are in [SETUP.md](SETUP.md).

## 1. Size table

All art is drawn at native size and shown 1:1. Nothing is scaled. (REQ-ART-001)

| Asset | Size (px) | Source |
| :--- | :-: | :--- |
| Glyphs | 16 | Local script |
| Character frame | 32x38 | Super Grotto pack, recoloured |
| Hidden relic in the dive (the orb) | 32 | Super Grotto pack (compose) |
| Card art and tool art (cartridge and chips) | 48 | Sprite Fusion |
| Ledges (tiles) | 64 | Pack pieces (compose) and Sprite Fusion |
| Relics, backpack slots | 64 | Sprite Fusion |
| Cartridge | 80 | Local script |
| Submarine, large props | 128 | Sprite Fusion and pack |
| Backdrop layers | native size of the pack layer, tiled | Pack, ramp swapped |
| Backdrops, room backdrops | 1280x720 | Pack layers composed, and Sprite Fusion |

## 2. Naming scheme

- Use lower-case ASCII, digits and underscores. No spaces.
- Pattern: `<group>_<name>[_<variant>]_<size>.png`. `<size>` is the edge in px (`64`), `<W>x<H>` (`32x38`, `1280x720`).
- An animation has one file per frame: `..._f01_32x38.png`, `..._f02_32x38.png`. The frame number is before the size.
- Folders (all `proposed:` until the M4 slices create them):

| Group | Prefix | Folder | Example |
| :--- | :--- | :--- | :--- |
| Character | `char` | `assets/sprites/characters/` | `char_diver_idle_f01_32x38.png` |
| Ledge (tile) | `ledge` | `assets/sprites/ledges/` | `ledge_brittle_coral_64.png` |
| Wall rock | `wall` | `assets/sprites/walls/` | `wall_rock_streets_64.png` |
| Tileset (authoring sheet) | `tileset` | `assets/sprites/tilesets/` | `tileset_trench_512x512.png` |
| Relic | `relic` | `assets/sprites/relics/` | `relic_hidden_64.png` |
| Card art | `card` | `assets/sprites/cards/` | `card_sonar_48.png` |
| Tool art | `tool` | `assets/sprites/tools/` | `tool_ping_48.png` |
| Glyph | `glyph` | `assets/sprites/glyphs/` | `glyph_hatch_16.png` |
| UI part | `ui` | `assets/sprites/ui/` | `ui_cartridge_80.png` |
| Slot | `slot` | `assets/sprites/ui/` | `slot_empty_64.png` |
| Prop | `prop` | `assets/sprites/props/` | `prop_streets_phone_booth_128.png` |
| Submarine | `sub` | `assets/sprites/props/` | `sub_hull_128.png` |
| Effect | `fx` | `assets/sprites/fx/` | `fx_bubble_burst_f01_16.png` |
| Fish | `fish` | `assets/sprites/fish/` | `fish_dart_f01_32x20.png` |
| Backdrop layer | `backdrop` | `assets/sprites/backdrops/` | `backdrop_vault_far_288x256.png` |
| Room backdrop | `room` | `assets/sprites/backdrops/` | `room_deck_1280x720.png` |

- Backdrop layers use `backdrop_<stratum>_<layer>_<W>x<H>.png`. `<stratum>` is `shallows`, `streets`, `tunnels`, `foundations` or `vault`.
- The pack files keep their original names and stay in their folders (ASSET_REGISTRY.md section 1). A derived file gets a new name in a folder above.
- Each sprite file name is unique across all folders.

## 3. Palette and the art checks

The palette has 16 colours. The owner chose them. The values, names and rules are in [ART_BIBLE.md](ART_BIBLE.md) section 2. The scripts read the hex values from the table of ART_BIBLE section 2.1. They have no other palette list.

All art scripts are `python3 -I`, standard library only (a small PNG reader and writer inside `scripts/art/png_io.py`). The `-I` flag removes the script folder from the import path, so each script starts with `sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))` before it imports `png_io`. Installing Pillow is an action outside the repo (stop rule 5). Slice S4-01 builds them.

| Script | What it does |
| :--- | :--- |
| `scripts/art/palette_lock.py <folder>` | The gate. Reads every pixel of every PNG that is not in a pack folder (see the rule below). Exit 0: each pixel is on the palette or alpha 0. Exit 1: a pixel is off the palette or has partial alpha. The output names the file, the pixel and the colour. |
| `scripts/art/palette_remap.py <in> <out>` | Maps each pixel to the nearest palette colour. |
| `scripts/art/recolour.py <in> <out> <map>` | Maps colours with an explicit map file. Used for the character. |
| `scripts/art/ramp_swap.py <in> <out> <stratum>` | Maps a pack layer by brightness rank onto a stratum ramp (ART_BIBLE section 2.5). |
| `scripts/art/art_audit.py [--registry]` | Checks names, folders, sizes, partial alpha and that each PNG has a row in ASSET_REGISTRY.md section 11. |
| `scripts/art/value_check.py` | The value rule of ART_BIBLE section 2.2. |

- **Pack folders are skipped.** The pack originals (ASSET_REGISTRY.md section 1: `underwater-diving-files`, `Super Grotto Escape Files`, `underwater-fantasy-files`, and the `diving` and `fantasy` copies) are not on the 16 colours and stay untouched. `palette_lock.py` and `art_audit.py` skip them. They check the derived folders of section 2 only.
- Test fixture: `tests/fixtures/off_palette.png` has one off-palette pixel. `palette_lock` must fail on it.
- Save the output of `palette_lock` for all sprites and for the fixture in `docs/evidence/M4/palette-lock.txt`.
- Run the check after every new or changed sprite.
- Remap, never accept: a sprite with off-palette pixels is snapped again (`snap_to_palette`), remapped, or rejected. The ledger row says which.
- Transparent pixels (alpha 0) are allowed. A pixel with partial alpha is not.

## 4. Packs and licences

- The art is by Luis Zuno (@ansimuz). The packs in this repo are `underwater-diving-files`, `Super Grotto Escape Files` and `underwater-fantasy-files` (ASSET_REGISTRY.md section 1). The ansimuz licence text is public domain. Credit is optional but welcome. The licence files sit in each pack folder (`public-license.txt` or `public-license.pdf`). The builder reads each file once and writes any difference from "public domain" in BUILD_NOTES.
- The music is by Pascal Belisle. The music licence says: use it as long as you give appropriate credit. Credit is required for the music.
- The credit line comes from the licence file, word for word. Settings > Credits shows it.
- The music files are **not** in the repo. The owner adds them to `assets/audio/music/` with the licence file (see [SETUP.md](SETUP.md)). Without the files, the game runs with no music and no error.

## 5. Sprite Fusion

Source: the Sprite Fusion "AI Agents" documentation page, read by the owner on 2026-12-02. The doc pages for each tool are under <https://www.spritefusion.com/docs/ai-agents>. The builder checks at the pre-flight (section 5.3) that the tools exist in its MCP client.

### 5.1 What it is used for

Sprite Fusion makes only the gaps. A gap is a row marked `SF` in [ASSET_REGISTRY.md](ASSET_REGISTRY.md). The builder calls it through MCP. Every request goes in [SPRITE_FUSION_LEDGER.md](SPRITE_FUSION_LEDGER.md), also a rejected one. Before a request, the builder checks that the registry has no pack file for the need.

### 5.2 MCP setup

- MCP URL: `https://www.spritefusion.com/mcp`. The owner connects it once ([SETUP.md](SETUP.md) section 4).
- Sign-in: in the browser, once. No API key is used. The builder never stores a login or a token in the repo.
- Generated sprites and animations go into the Sprite Fusion library. The builder downloads each file into the project. Palette snaps and normal maps are not saved in the library: the builder saves those files itself.
- Tag every result with the game name `no-oxygen-included`. To find a result later, search the library by that tag.
- A result has an asset ID. A later edit, style request, direction set or animation uses the asset ID as input. Write it in the ledger.

### 5.3 Pre-flight (art milestone M4, slice S4-06)

Do these steps once, before the first batch.

1. Confirm that the Sprite Fusion MCP is connected and signed in. If it is not, stop (stop rule 1).
2. List the MCP tools. Check that each tool of section 5.4 exists. Write the date in the last column.
3. Find the credit cost of one request for each tool that the game uses. Fill the column "Credits per request". If the tool does not show a cost, the first real request of the first batch is the probe: read the credits used from the result and log it.
4. Find out whether a local PNG can be given to `edit_sprite` or `generate_sprites_in_style` as input. Write "yes" or "no" under section 5.4. If "no", a ledge anchor is composed from pack pieces by script and the effect pieces come from Sprite Fusion.
5. Make the first batch, the 4 anchors: 1 relic, 1 card art, 1 prop and 1 ledge, with `generate_sprites` and the prompt block of ART_BIBLE section 14, then `snap_to_palette` (section 3). Log each request. This batch is the only work that runs before the cap is set.
6. Build the consistency board `docs/evidence/M4/board.png` (all anchors at 1:1, beside the pack character and a pack ledge piece).
7. Write the credits used by the batch in section 5.5.
8. Stop (stop rule 3). Tell the owner to approve the anchors on the board and to set the credit cap in section 5.5.

### 5.4 Tool list and cost

The tools come from the "AI Agents" page. The costs below were filled in S4-06 (2026-12-04). The Sprite Fusion MCP is not in this machine's agent tool list, so S4-06 used the HTTP API (`scripts/art/sf_api.py`, key in the environment variable `SPRITE_FUSION_API_KEY`, never stored). "measured" means a real request of S4-06 showed the cost. "docs" means the cost comes from the Sprite Fusion credits page and API docs, and no request was made. Each MCP tool maps to one API call: `generate_sprites` is `generate` (`POST /generate`), `edit_sprite` is `edit`, `generate_sprites_in_style` is `style-reference`, `create_8_directions` is `direction-set`, `animate_sprite` is `animate`, `snap_to_palette` is `POST /palette-snaps`.

| Tool | What it does | Used in this game | Credits per request | Checked on (date) |
| :--- | :--- | :--- | :-: | :--- |
| `generate_sprites` | Makes new sprites from a prompt (size, palette) | yes: anchors, ledges, relics, card and tool art, props, submarine | 15 for a full set (12 sprites up to 80 px, 4 from 96 px, docs). One sprite (`count` 1): 3 up to 80 px (measured, 4 requests), 5 from 96 px (docs) | 2026-12-04 |
| `edit_sprite` | Changes an existing sprite (asset ID) | yes: fixes and the character poses | 15 for 2 results (docs) | 2026-12-04 |
| `generate_sprites_in_style` | Makes new sprites in the style of a given sprite | yes: every sprite after the anchors | 15 for 9 sprites up to 80 px, 4 from 96 px (docs) | 2026-12-04 |
| `create_8_directions` | Makes 8 direction views of a sprite | no | 15 for 8 sprites (docs) | 2026-12-04 |
| `animate_sprite` | Animates a sprite (frames) | yes: the 2 character poses, looped props | 15 for 1 animation (docs) | 2026-12-04 |
| `snap_to_palette` | Snaps a sprite to a given palette (Palette Snapper). The result is not saved in the library. | yes: every batch (section 3) | 0, free (measured, 4 requests) | 2026-12-04 |
| `create_normal_map` | Makes a normal map | no: the game has no lighting | 0, free (docs) | 2026-12-04 |
| `list_vfx`, `get_vfx` | Lists and gets ready-made effects | no, unless a slice says so | 0, free (docs) | 2026-12-04 |

Local PNG as input (step 4): **yes, by the API docs; not run.** `edit`, `style-reference`, `direction-set` and `animate` take `inputs` of `{"asset_id"}`, `{"data_url": "data:image/png;base64,..."}` (up to 1,000,000 bytes decoded each) or `{"upload_id"}` (a staged upload, up to 20 MiB). `generate` takes no input, so the ledge anchor could not be given the pack ledge as its shape: its prompt describes the shape in words (ledger row). `scripts/art/sf_api.py snap --file` already sends a local PNG as a `data_url` to `/palette-snaps`. A real `edit` or `style-reference` costs 15 credits, and the account held 3 after the batch, so the first send of a local PNG as a style source waits for the owner's credits and cap (S4-07).

Palette: the 4 anchors were generated with the 16 colours of ART_BIBLE section 2.1 passed as `palette` on `generate` (the tool list above allows it), then snapped with `snap_to_palette`. The raw outputs already passed `palette_lock.py`, so the snap changed no pixel.

### 5.5 Credit cap

- Credit cap: **250 credits** of Sprite Fusion spend in total from 2026-12-04 on, set by the owner on 2026-12-04. The account balance after the top-up is 498. The 12 credits of the S4-06 anchor batch do not count toward the 250. Spent under this cap so far: 143 (after S4-10). The ledger total minus those 12 is the number to compare with the cap.
- Never start a generation whose worst-case cost would take the cumulative spend over the cap. The worst case is the price of the request (section 5.4) with no refund for an empty or rejected result. Stop under stop rule 3 and report the credits used, the sprites made and the sprites not made. Do not send a smaller request to squeeze under the cap without the owner's word.
- Credits used by the first batch of S4-06: **12** (4 requests of `generate` with `count` 1 at 3 credits each, 4 free snaps). Account balance before: 15. After: 3. Ledger: [SPRITE_FUSION_LEDGER.md](SPRITE_FUSION_LEDGER.md). The batch made 4 sprites: `relic_usb_stick_64.png`, `tool_ping_48.png`, `prop_streets_phone_booth_64.png`, `ledge_cable_snag_64.png`. S4-06 stopped here (stop rule 3).
- Rule: stop at the credit cap.
- The first batch of slice S4-06 (the 4 anchors) was the only work that ran with no cap. The owner set the cap above after it.
- After that, before each request, add the credits used so far (the ledger total) and the cost of the next request. If the sum is above the cap, do not send the request. Stop (stop rule 3) and tell the owner the credits used, the sprites made and the sprites not made.
- Only the owner sets or raises the cap.
- The spend order when credits are short is in ART_BIBLE section 14.

### 5.6 Style rules for prompts

- Start every prompt with the block of [ART_BIBLE.md](ART_BIBLE.md) section 14. It names the size, the outline, the light and the 16 colours.
- Keep one style across all sprites: after the anchors, every request uses `generate_sprites_in_style` with an approved anchor.
- Tag every result `no-oxygen-included`.
- Run the palette-lock step (snap, then the local check) on every result before you mark it accepted.

## 6. Asset list

The list of accepted sprites is [ASSET_REGISTRY.md](ASSET_REGISTRY.md) section 11. Every row names its source (REQ-ART-004).
