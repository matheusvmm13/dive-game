# Prompt 20: Art

Use this prompt for every slice that makes or imports sprites (M4: S4-02, S4-05 to S4-10, and any later art fix). Paths are from the repository root. The look is [ART_BIBLE.md](../ART_BIBLE.md). The source of each sprite is [ASSET_REGISTRY.md](../ASSET_REGISTRY.md). File rules are [ASSETS.md](../ASSETS.md).

---

## Input

- Milestone and slice id (for example `M4 S4-07`).
- The rows of the slice in ASSET_REGISTRY.md (its "Plan" and "Source" columns) and the size table of ASSETS.md section 1.

## Rules

- **Reuse first.** Look at the registry row before any request. A row of type `pack`, `recolour`, `ramp`, `compose` or `script` costs no credits: do it with the art scripts (ASSETS.md section 3). Only a row of type `SF` uses Sprite Fusion. If a pack row fails when you look at the file, record a ruling and move the row to `SF`.
- **Look at the file.** Open each pack file (Read tool) before you use it. Check size, frames and fit. Record what you found in BUILD_NOTES.
- **Credit cap.** One rule ([ASSETS.md](../ASSETS.md) section 5.5): the first batch (S4-06, the 4 anchors) runs with no cap, because the costs are not known yet. After it, write the credits used into ASSETS.md section 5.5 and stop (stop rule 3) until the owner approves the anchors and sets the cap there. After that, before each request, add the credits used so far and the cost of the next request. If the sum would pass the cap: stop at the credit cap. Tell the owner the credits used, the sprites made and the sprites not made (stop rule 3).
- **Ledger.** Add one row to [docs/SPRITE_FUSION_LEDGER.md](../SPRITE_FUSION_LEDGER.md) for every request, even a rejected or failed one, before the next request. Write the operation (it names the tool), the exact prompt text, the asset ID, the local path and the credits used. Never edit an old row.
- **Tag.** Tag every result with the game name `no-oxygen-included`. Find old results by that tag.
- **Palette lock.** Every PNG uses only the 16 colours of ART_BIBLE section 2.1. Run `snap_to_palette` on each Sprite Fusion batch and save each snapped file into the project yourself. Then run `python3 -I scripts/art/palette_lock.py` on each new sprite: that check is the gate. A sprite that fails is snapped again, remapped to the palette, or rejected (ledger row "Accepted: no").
- **Style.** Use the prompt block of ART_BIBLE section 14. After the anchors, use `generate_sprites_in_style` with an approved anchor as the style source. Write the anchor asset ID in the ledger.
- **Sizes.** Native size, shown 1:1, never scaled (ASSETS.md section 1).
- **Registry.** Each accepted PNG gets one row in ASSET_REGISTRY.md section 11 in the same commit. `art_audit.py --registry` checks it.
- Never store an OAuth token or a login in the repository.

## Steps

### A. Pack art (no credits)

1. Pick the row. Read the pack file. Check size and frames.
2. Run the script of the source type: `palette_remap.py` (type `pack`), `recolour.py` with the map of ART_BIBLE section 5.1 (the character), `ramp_swap.py` (backdrops, fish, rock), or write the `compose` or `script` step as a script in `scripts/art/`.
3. Save the result in the folder of ASSETS.md section 2 with the right name.
4. Run `palette_lock.py` and `art_audit.py`. Fix a failure first.
5. Import through the Godot MCP Toolkit. Read `editor_get_console` for import errors.
6. Add the registry row. Show the sprite on the board (step C).

### B. Sprite Fusion

1. **Pre-flight (once per session).** Check that the Sprite Fusion MCP is connected and signed in: list its MCP tools. Check that each tool of ASSETS.md section 5.4 exists. If the server is not connected or a tool that the slice needs is missing, stop the art slice (stop rule 1, check 7 of [docs/SETUP.md](../SETUP.md)) and do the slices of the milestone that need no Sprite Fusion.
2. **Cost per tool (S4-06).** Record the credit cost of one request per tool in the table of ASSETS.md section 5.4. If a cost is not shown, the first real request of that tool is the probe: read its credits used and log it. Also record whether a local PNG can be given as input (ASSETS.md section 5.3, step 4).
3. **Anchors (S4-06).** Make 4 sprites only: 1 relic, 1 card art, 1 prop, 1 ledge. Use `generate_sprites`, then `snap_to_palette`, then the local palette lock. Log each request. Write the credits used into ASSETS.md section 5.5. Build the board `docs/evidence/M4/board.png` (step C). Then STOP (stop rule 3). Ask the owner to approve the anchors and to set the credit cap. Continue only after both are done.
4. **Each later sprite:** check the registry row. Check the cap. Send the request (`generate_sprites_in_style` with the anchor, `edit_sprite` for a fix, `animate_sprite` for a loop). Add the ledger row. Download the file to its path. Run `snap_to_palette` and save its result. Run `palette_lock.py` and `art_audit.py`. Import through the Godot MCP Toolkit. Read `editor_get_console`. Add the registry row.
5. Follow the spend order of ART_BIBLE section 14. When the cap stops you, list the rows not made under "Known issues" in the demo file. A pack fallback fills them where the registry names one.

### C. Board and data

1. Set the `sprite` and `stand_point` fields of the data resources and the ledge scenes through the Godot MCP resource and tilemap tools. Never renumber the tileset atlas IDs.
2. Take a runtime screenshot of the board scene at 1280x720. It shows every new sprite at 1:1, beside the pack character and a pack ledge piece. Save it as `docs/evidence/M4/board.png`. For S4-08 also save `docs/evidence/M4/sprites-sheet.png`.
3. Save the palette-lock output as `docs/evidence/M4/palette-lock.txt`.
4. Do the checklist of ART_BIBLE section 15. Note any "no" in BUILD_NOTES.
5. Add the MCP calls and any ruling to BUILD_NOTES. Commit with the ledger rows and the registry rows in the same commit.

## Done when

- Each sprite of the slice exists at its native size and passes the palette lock, or it is listed as "not made" under "Known issues" in the demo file (use the fallback of the registry in its place).
- The ledger has one row per request, and the credit total is not above the cap.
- ASSET_REGISTRY.md names the source of each sprite.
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
