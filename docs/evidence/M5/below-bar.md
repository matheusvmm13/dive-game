# M5 self-critique: what is still below the bar

Reviewed against `docs/ART_BIBLE.md` section 15 and the owner direction (professional, shippable, the dive as hero). Screens: `screen-<id>.png` in this folder (`dive`, `title`, `bench`, `stratum_result`, `run_end`, `codex`, `settings`, `pause`, plus `blackout` and `legend`).

## ART_BIBLE section 15 checklist

| # | Item | Result |
| :-: | :--- | :--- |
| 1 | `palette_lock` and `art_audit` pass | yes (`palette-lock.txt`, G1 and G2) |
| 2 | Consistency board shows no odd sprite | yes for the M4 and S5 sprites (`character-board.png`, `ledges.png`); the new `ui_*` sprites were drawn by `scripts/art/draw_m5.py` on the same 16 colours and look like the same family |
| 3 | Ledge types read by silhouette at 160x90 | yes for the five tile families (`ledges.png`); the Fork and Current ledges differ more by glyph than by outline: no |
| 4 | Character visible on every ledge of every stratum | yes in the strata screenshots of S5-02 (`character.png`) |
| 5 | No sprite scales | yes in the dive (integer zoom steps only). The title hero, the Codex cards and the result rooms use sprites at integer multiples only. The bench relic icon is scaled 2x: integer |
| 6 | No red, bright green or bright cyan signals | yes (`signals.png`) |
| 7 | Every action of the juice table plays and the toggles turn it off | partly: the dive rows play (`juice.md`); the blackout Fade and drown frames never show because the host starts the next dive at once, and the Bench and Codex rows (archive_stamp, scrap, bench_confirm, quota_met_stamp, ui_move, codex_new) have no motion yet: M7 |
| 8 | Each HUD element is an object of section 10 | yes (O2 pipe, depth marks, ledger plaque, satchel, Power Cell rack, tool hand) |
| 9 | ASSET_REGISTRY rows filled | yes |
| 10 | Every Sprite Fusion request has a ledger row | yes (no request in S5-05 to S5-07; 143 of 250 credits used) |

## Below the bar

1. **Blackout drowning.** The panel works, but it opens over the fresh dive: the host (`RunHost`) continues from the intermission at once, so the Fade and drown frames of the juice table never play. Needs a session change: M7.
2. **Tunnel vision frame.** It is the M4 dither frame at 2x. The dim is flat steps. A soft vignette or light shafts would read better (light shafts are M7 scope).
3. **Sparks.** The particles are flat squares of the palette. They read, but a hand-drawn bubble sheet would feel better (M7 art pass).
4. **Surface motion.** The hop home has no rise-to-the-surface animation.
5. **Result and run-end screens.** Correct and clear, but text-heavy compared to the dive: `Stratum Lost` has a large empty middle and no relic list. The run-end Archive Pick spending list (tool unlocks) is not built (not in M5 rows).
6. **Codex detail card.** Silhouettes and cards are fine, but the tier line shows only for found relics and the story beat is short.
7. **Title.** Menu and hero are in place. There is no animated bubble column or logo art beyond the pixel font title.
8. **Legend `?` button.** A plain brass square on the left margin; it works but is not a designed object.
9. **TutorialLesson1 scene.** Still uses the legacy `Modal` code-built bench (UiKit colours replaced by palette colours). It is the dev lesson scene, not the main flow.
10. **Web.** Not checked (M7).

## Owner-visible honesty

The dive, the belt, the HUD and the screens are in the new style and screenshot-checked at 1280x720. Items 1 to 5 are the ones I would fix first with more time.
