# Prompt 20: Art with Sprite Fusion

Use this prompt for every slice that makes sprites (M4: S4-01, S4-05, S4-06, and any later art fix). Paths are from the repository root.

---

## Input

- Milestone and slice id (for example `M4 S4-05`).
- The sprite list of the slice ([docs/ROADMAP.md](../ROADMAP.md), the slice "Goal" and "Files" lines) and the size table of [docs/ASSETS.md](../ASSETS.md).

## Rules

- **Credit cap.** One rule ([ASSETS.md](../ASSETS.md) section 5.5): the first batch of S4-01 (step 3: the hidden relic and 3 tiles) runs with no cap, because the costs are not known yet. After it, write the credits used into ASSETS.md section 5.5 and stop (stop rule 3) until the owner sets the cap there. After that, before each request, add the credits used so far and the cost of the next request. If the sum would pass the cap: stop at the credit cap. Tell the owner the credits used, the sprites made and the sprites not made (stop rule 3).
- **Ledger.** Add one row to [docs/SPRITE_FUSION_LEDGER.md](../SPRITE_FUSION_LEDGER.md) for every request, even a rejected or failed one, before the next request. Write the operation (it names the tool), the exact prompt text, the asset ID, the local path and the credits used. Never edit an old row.
- **Tag.** Tag every result with the game name `no-oxygen-included`. Find old results by that tag.
- **Palette lock.** Every sprite uses only the master palette of ASSETS.md. Run `snap_to_palette` with the master palette on each batch and save each snapped file into the project yourself (Sprite Fusion does not keep snaps in its library). Then run the local palette-lock command of ASSETS.md section 3.3 on each new sprite: that check is the gate. A sprite that fails is snapped again, remapped to the palette, or rejected (ledger row "Accepted: no").
- **Sizes.** Native size, shown 1:1, never scaled: 16 px glyphs, 32 px icons, 64 px tiles, relics and backpack, 80 px diver, 128 px submarine and large props.
- **Sources.** The ansimuz pack in `assets/sprites` comes first for the diver and the backdrop layers. Sprite Fusion makes tiles, relics, icons and props.
- Never store an OAuth token or a login in the repository.

## Steps

1. **Pre-flight (once per session).** Check that the Sprite Fusion MCP is connected and signed in: list its MCP tools. Check that each tool of ASSETS.md section 5.4 exists (`generate_sprites`, `edit_sprite`, `generate_sprites_in_style`, `create_8_directions`, `animate_sprite`, `snap_to_palette`, `create_normal_map`, `list_vfx`, `get_vfx`). If the server is not connected or a tool that the slice needs is missing, stop the art slice (stop rule 1, check 7 of [docs/SETUP.md](../SETUP.md)) and do the slices of the milestone that need no art.
2. **Cost per tool (S4-01).** Record the credit cost of one request per tool that the game uses in the table of ASSETS.md section 5.4 (pre-flight steps: section 5.3). If a cost is not shown, the first real request of that tool in the first batch is the probe: read its credits used and log it.
3. **First batch (S4-01).** Make the hidden relic sprite and 3 tiles only (`generate_sprites`, then `snap_to_palette`). Log each request. Write the credits used into ASSETS.md section 5.5. Then STOP (stop rule 3) and ask the owner to set the credit cap in ASSETS.md section 5.5. Continue only after the cap is there.
4. **Each later sprite:** check the cap, send the request (`generate_sprites`, `generate_sprites_in_style` for the shared style, `edit_sprite` for a fix, `animate_sprite` for a loop), add the ledger row, download the file to the path of ASSETS.md, run `snap_to_palette` and save its result, run the local palette-lock check, import the file through the Godot MCP Toolkit, and read `editor_get_console` for import errors.
5. Set the `sprite` field of the data resources and the tileset through the Godot MCP resource and tilemap tools. Never renumber the tileset atlas IDs.
6. Take a runtime screenshot that shows the new sprites at 1:1 (for S4-05: `docs/evidence/M4/sprites-sheet.png`). Save the palette-lock output as `docs/evidence/M4/palette-lock.txt`.
7. Add the MCP calls and any ruling to BUILD_NOTES. Commit with the ledger rows in the same commit.

## Done when

- Each sprite of the slice exists at its native size and passes the palette lock, or it is listed as "not made" under "Known issues" in the demo file (use the shared hidden badge in its place).
- The ledger has one row per request, and the credit total is not above the cap.
- ASSETS.md names the source of each sprite.
- `bash scripts/gates.sh g1 M4` exits 0.

## Stop rules

Stop at the credit cap. The full list ([GATES.md](../GATES.md) section 7, same numbers and words):

1. An external blocker.
2. A conflict with the locked rules or a DECISIONS record.
3. The credit cap: stop at the credit cap.
4. The same gate fails 3 times with different fixes.
5. An action outside the repo.
6. An irreversible or destructive command.
7. The existing suite is red before any change (M0).
8. The milestone demo is ready (G3).

No Sprite Fusion sign-in or no credits is rule 1. For a failing call, use [30-recovery.md](30-recovery.md).
