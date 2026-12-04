# M7 feel pass (S7-08)

Scope rule: change only what the owner named at the M5 demo (`docs/evidence/M5/below-bar.md`, items 2 and 7) plus three extras. Everything else is parked in BUILD_NOTES.

## Changes

| # | What | Old | New | Toggles |
| :-: | :--- | :--- | :--- | :--- |
| 1 | Light shafts over the dive shaft (below-bar item 2, ART_BIBLE 4.6). Scene `src/ui/components/LightShafts.tscn`, art `fx_shafts_1_312x249.png` and `fx_shafts_2_312x249.png` by `scripts/art/make_shafts.py` (`current` dither, top left, fading with the row) | none | strong in the first third of a trench, faint in the second, none in the last (the same thirds as the depth dim); a 3.5 s breath of the layer alpha (1.0 to 0.7) | Motion off: still, full alpha. The shake toggle does not apply |
| 2 | Screen transition (extra 1; the unused `Shell/Fade` node is now used, colour `ink`) | cut | 0.2 s fade up from `ink` on every screen change | Motion off: cut |
| 3 | Bench and Codex rows of the juice table that had no motion (below-bar item 7): `archive_stamp`, `scrap`, `bench_confirm`, `quota_met_stamp`, `codex_new` (extra 2) | sound only | `archive_stamp` 2 px shake + parchment flash 0.12; `quota_met_stamp` 3 px shake + gold flash 0.30; `codex_new` gold flash 0.18; `scrap` nudge 3 px down; `bench_confirm` nudge 2 px down. Shake values are read from `JuiceTable` (unchanged) | Motion off: none. Shake off: the shakes become the nudge or nothing, flashes stay |
| 3b | Backdrop bubbles and the low-O2 alert pulse (extra 3, found by the S7-04 audit: they ignored the motion toggle) | always moving | still with Motion off (the alert shows a steady tint) | Motion |

`JuiceTable` values are unchanged: the shake numbers (LAND 1 to 3 px, CORAL_SMASH 2, CABLE_TUG 2, BLACKOUT 3, ARCHIVE_STAMP 2, QUOTA_MET 3) already match ART_BIBLE section 12 and the owner did not name a shake as wrong.

## Not done (parked in BUILD_NOTES)

- Blackout drown and fade never show: needs `RunHost` to hold the dive over the panel (session change, outside the M7 files).
- Rise-to-the-surface animation on the hop home (below-bar item 4).
- Text-heavy result and run-end screens (item 5), hand-drawn bubble sheet (item 3), animated title bubbles (item 7), Legend `?` object (item 8).

Evidence: `light-shafts.png` (the dive, first third), `motion-on.png` and `motion-off.png` (the same turn, 7 frames after the commit: the card is mid-arc with Motion on, settled with Motion off).
