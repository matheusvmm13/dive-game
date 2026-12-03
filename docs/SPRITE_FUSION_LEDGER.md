# Sprite Fusion ledger

This file logs every Sprite Fusion request. [ASSETS.md](ASSETS.md) says how to use Sprite Fusion.

**Rules**

- The builder adds one row for every request. This includes a rejected request.
- The builder never edits an old row. To correct a row, add a new row and write the reason in Notes.
- Write the prompt exactly as it was sent.
- Add the row before the next request.
- Add up the Credits used column at the end of each slice. Compare the total with the credit cap in [ASSETS.md](ASSETS.md) section 5.5.
- Tag every result with `no-oxygen-included` in Sprite Fusion. Find old results by that tag.

**Columns**

| Column | Meaning |
| :--- | :--- |
| Date | Date of the request (YYYY-MM-DD) |
| Request ID | The ID that Sprite Fusion returns for the request |
| Operation | One of `generate` (tool `generate_sprites`), `edit` (`edit_sprite`), `style-reference` (`generate_sprites_in_style`), `direction-set` (`create_8_directions`), `animate` (`animate_sprite`), `snap` (`snap_to_palette`) |
| Prompt | The exact text that was sent |
| Index | The index of the result in the request (0 for the first) |
| Asset ID | The asset ID of the result. You need it to reuse a sprite as input for an edit, a style request, a direction set or an animation. A snap has no library asset: write `none (snap)`. |
| Local path | Where the file is in the repo |
| URL | The download link, or `none (saved locally)` for a snap |
| Credits used | Credits the request cost |
| Accepted | `yes` or `no` |
| Notes | Free text, for example "based on `asset_...`". For a `style-reference` request, write the style anchor asset ID here: "anchor: `asset_...`" ([ART_BIBLE.md](ART_BIBLE.md) section 14). |

**Ledger**

The example rows were deleted with the first real row (S4-06). Requests of S4-06 went through the Sprite Fusion HTTP API (`scripts/art/sf_api.py`), because the Sprite Fusion MCP is not in this machine's agent tool list. `generate` is the API equivalent of `generate_sprites` (with `count: 1`); `snap` is `POST /palette-snaps`, the equivalent of `snap_to_palette`. The URL column shows the public download link without the account folder: fetch by asset ID (`GET /assets/{id}`).

| Date | Request ID | Operation | Prompt | Index | Asset ID | Local path | URL | Credits used | Accepted | Notes |
| :--- | :--- | :--- | :--- | :-: | :--- | :--- | :--- | :-: | :-: | :--- |
| 2026-12-04 | `req_58a1f7bb-c81f-4dc0-bff1-2ecac269572e` | `generate` | "Pixel art, native size 64x64, transparent background, no anti-aliasing, 1 px outline in #111215, light from the top left, 3 shades and 1 highlight per material. Use only these colours: #111215 #151015 #173542 #2b454f #184b4b #314e3f #4f5d42 #3a708e #699fad #9a9f87 #ede6cb #f5d893 #e8b26f #b6834c #704d2b #40231e. Dark, wet, weathered deep-sea look. Object is centred with 2 px padding. A lost USB flash drive from the 2000s, seen from the front: a chunky sage-grey plastic body with a brass metal connector and a small loop at the end for a lanyard, weathered by seawater." | 0 | `be6dc986-68be-4185-9890-9e5dc998e2fd` | `assets/sprites/relics/relic_usb_stick_64.png` | `https://media.spritefusion.com/pixel-art-assets/<account>/be6dc986-68be-4185-9890-9e5dc998e2fd/image.png` | 3 | yes | Anchor: relic. API `generate`, `count` 1, `size` 64, tag `no-oxygen-included`, palette of the 16 colours passed in the request. Line breaks of the prompt are written as spaces. The raw output already passed the local palette lock. |
| 2026-12-04 | none | `snap` | "palette: the 16 colours of ART_BIBLE section 2.1, mode nearest, input asset `be6dc986-68be-4185-9890-9e5dc998e2fd`" | 0 | none (snap) | `assets/sprites/relics/relic_usb_stick_64.png` | none (saved locally) | 0 | yes | Free. Result saved by the builder. Palette lock: pass. |
| 2026-12-04 | `req_55a24b53-8969-4d51-86a4-ba6db0d1a55c` | `generate` | "Pixel art, native size 48x48, transparent background, no anti-aliasing, 1 px outline in #111215, light from the top left, 3 shades and 1 highlight per material. Use only these colours: #111215 #151015 #173542 #2b454f #184b4b #314e3f #4f5d42 #3a708e #699fad #9a9f87 #ede6cb #f5d893 #e8b26f #b6834c #704d2b #40231e. Dark, wet, weathered deep-sea look. Object is centred with 2 px padding. A tool icon for a sonar ping emitter: a small brass handheld device with a round speaker dish, and three curved sound-wave arcs in light blue spreading from it." | 0 | `7d80c1a5-592d-4b09-83b7-b65b5527689e` | `assets/sprites/tools/tool_ping_48.png` | `https://media.spritefusion.com/pixel-art-assets/<account>/7d80c1a5-592d-4b09-83b7-b65b5527689e/image.png` | 3 | yes | Anchor: tool art (the ROADMAP S4-06 text says tool art; prompt 20-art says card art, see BUILD_NOTES ruling). API `generate`, `count` 1, `size` 48, tag `no-oxygen-included`, palette passed in the request. Line breaks of the prompt are written as spaces. Raw output already passed the palette lock. |
| 2026-12-04 | none | `snap` | "palette: the 16 colours of ART_BIBLE section 2.1, mode nearest, input asset `7d80c1a5-592d-4b09-83b7-b65b5527689e`" | 0 | none (snap) | `assets/sprites/tools/tool_ping_48.png` | none (saved locally) | 0 | yes | Free. Result saved by the builder. Palette lock: pass. |
| 2026-12-04 | `req_4ed141f0-1fd9-4cf4-b1e5-099f7b98a0cb` | `generate` | "Pixel art, native size 64x64, transparent background, no anti-aliasing, 1 px outline in #111215, light from the top left, 3 shades and 1 highlight per material. Use only these colours: #111215 #151015 #173542 #2b454f #184b4b #314e3f #4f5d42 #3a708e #699fad #9a9f87 #ede6cb #f5d893 #e8b26f #b6834c #704d2b #40231e. Dark, wet, weathered deep-sea look. Object is centred with 2 px padding. A sunken street phone booth seen from the front: a tall narrow frame with glass panes, a payphone handset inside, kelp growing up the sides and a little rust, tilted slightly on the seabed." | 0 | `fc8b5745-9f79-4233-9a60-d4f757852d2d` | `assets/sprites/props/prop_streets_phone_booth_64.png` | `https://media.spritefusion.com/pixel-art-assets/<account>/fc8b5745-9f79-4233-9a60-d4f757852d2d/image.png` | 3 | yes | Anchor: prop (Streets story prop). Made at 64, not 128, because a 96 px or larger single sprite costs 5 credits and the account held 15. API `generate`, `count` 1, `size` 64, tag `no-oxygen-included`, palette passed in the request. Line breaks of the prompt are written as spaces. Raw output already passed the palette lock. |
| 2026-12-04 | none | `snap` | "palette: the 16 colours of ART_BIBLE section 2.1, mode nearest, input asset `fc8b5745-9f79-4233-9a60-d4f757852d2d`" | 0 | none (snap) | `assets/sprites/props/prop_streets_phone_booth_64.png` | none (saved locally) | 0 | yes | Free. Result saved by the builder. Palette lock: pass. |
| 2026-12-04 | `req_1628fcbc-65c4-4095-b3ae-314a54665046` | `generate` | "Pixel art, native size 64x64, transparent background, no anti-aliasing, 1 px outline in #111215, light from the top left, 3 shades and 1 highlight per material. Use only these colours: #111215 #151015 #173542 #2b454f #184b4b #314e3f #4f5d42 #3a708e #699fad #9a9f87 #ede6cb #f5d893 #e8b26f #b6834c #704d2b #40231e. Dark, wet, weathered deep-sea look. Object is centred with 2 px padding. A side view of one rock ledge sticking out of a trench wall: a flat top face about 14 px tall in light blue-grey, a front face of weathered sea-blue rock about 40 px tall, and a jagged uneven lower edge. A thick black cable wraps once around the ledge and hangs loose from one side with a frayed brass end." | 0 | `99dd958b-6a9a-4461-b690-854eb67f5165` | `assets/sprites/ledges/ledge_cable_snag_64.png` | `https://media.spritefusion.com/pixel-art-assets/<account>/99dd958b-6a9a-4461-b690-854eb67f5165/image.png` | 3 | yes | Anchor: ledge (Cable Snag, the first SF ledge row). No local PNG was sent as the shape, because `generate` takes no input. Weakest anchor: the top face came out `amber` sand, not light blue-grey, and the front face leans like a wall. Passes the palette lock; the owner decides on the board. API `generate`, `count` 1, `size` 64, tag `no-oxygen-included`, palette passed in the request. Line breaks of the prompt are written as spaces. |
| 2026-12-04 | none | `snap` | "palette: the 16 colours of ART_BIBLE section 2.1, mode nearest, input asset `99dd958b-6a9a-4461-b690-854eb67f5165`" | 0 | none (snap) | `assets/sprites/ledges/ledge_cable_snag_64.png` | none (saved locally) | 0 | yes | Free. Result saved by the builder. Palette lock: pass. |
