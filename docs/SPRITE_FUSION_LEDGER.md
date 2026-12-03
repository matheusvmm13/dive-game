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

The three rows marked "example" show the format. They are not real requests. Delete them when the first real row is added.

| Date | Request ID | Operation | Prompt | Index | Asset ID | Local path | URL | Credits used | Accepted | Notes |
| :--- | :--- | :--- | :--- | :-: | :--- | :--- | :--- | :-: | :-: | :--- |
| 2000-01-01 (example) | `req_example_001` | `generate` | "64x64 pixel art tile, brittle coral on sand, dark deep-sea palette, side view" | 0 | `asset_example_001` | `assets/sprites/tiles/tile_brittle_coral_64.png` | `https://example.invalid/example-001.png` | 0 | yes | Example row. Not a real request. |
| 2000-01-01 (example) | `req_example_002` | `edit` | "Same tile, add a small crack on the left branch" | 0 | `asset_example_002` | `assets/sprites/tiles/tile_brittle_coral_cracked_64.png` | `https://example.invalid/example-002.png` | 0 | no | Example row. Based on `asset_example_001`. Rejected: the crack is too large. |
| 2000-01-01 (example) | `req_example_003` | `animate` | "Bubbles rise slowly from the vent, 4 frames, loop" | 0 | `asset_example_003` | `assets/sprites/props/prop_vent_bubbles_f01_128.png` | `https://example.invalid/example-003.png` | 0 | yes | Example row. Based on `asset_example_001`. |
