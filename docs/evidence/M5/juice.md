# M5 juice pass 1 (S5-05)

Source of the rows: `src/ui/presenters/JuiceTable.gd` (ART_BIBLE 12). Toggles: motion off plays no particle, shake or fade; screen shake off plays only the motion. Both are read from the profile settings (`MotionSetting`). Playtested through `/tmp`-style scripted runs with runtime screenshots (the Godot MCP bridge is dead, see BUILD_NOTES); no event raised an error.

| Event | On the Dive now | Status |
| :--- | :--- | :--- |
| card_play, belt_slide | Cartridge arcs to the character, helmet bubbles (S5-03) | works |
| flush | Cartridge drops through the hatch (S5-03) | works |
| power_cell_gain / spend | Gold sparks on the rack | works, small |
| tool_play | Bubbles at the diver after the move | works |
| hop, land | Duck squash, bubble burst, shake 1/2/3 px at 2/3/4 rows (none below 2) | works |
| relic_pickup | Gold sparks at the diver once landed | works |
| scan, scan_blocked | Ring sweep and badge frames (S5-02) | works |
| tier_reveal | Gold sparks at the revealed tile after the scan | works |
| coral_smash | Brass sparks plus 2 px shake on the Smash state | works |
| vent_hiss, toxic_pocket_hiss, sealed_case_open | Parchment, sage, gold sparks at the diver | works, no own frames |
| current_push | Current sparks | works |
| cable_snag_tug | 2 px shake on the Hurt state | works, no particles by design |
| low_o2_alarm | 12 bubbles at the helmet, `NO AIR` banner, tunnel vision step | works |
| blackout | Drown frames, 3 px shake, fade to ink over 1 s, reset on the next dive | works |
| surface | 16 bubbles at the diver | works, no rise-to-submarine motion |
| archive_stamp, scrap, bench_confirm, quota_met_stamp | Bench events | later: S5-06 and S5-07 |
| ui_move, codex_new | Menu and Codex events | later: S5-06 and S5-07 |

Light (ART_BIBLE 4.6): `light-steps.png` shows the dim at three depths, `light-air.png` the tunnel vision at 12, 5 and 1 air.

## Below the bar

- The tunnel frame is the M4 `fx_tunnel` dither stretched at 2x: it reads as a frame, not as light falling off. A radial vignette would look better; it needs new art (M7 feel pass).
- The dim is a diagonal dither over the shaft only; the HUD and the belt do not dim. It is correct for the ART_BIBLE but flat.
- Spark bursts are single-colour squares. M7 S7-04 tunes counts, gravity and colours.
- The surface has no rise-to-submarine motion (needs frames of the character that do not exist).

## Update at S5-07

- The `blackout` row: the drown frames and the fade do not show in play. `RunHost` starts the next dive at once after a blackout, so the blackout panel opens over the fresh dive. Needs a session change (M7).
- The Bench and Codex rows (`archive_stamp`, `scrap`, `bench_confirm`, `quota_met_stamp`, `ui_move`, `codex_new`) are not built: Known issues for M7.
