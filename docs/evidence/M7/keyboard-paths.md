# M7 keyboard paths (REQ-UI-020)

Every screen was driven with real key events (`Input.parse_input_event`) through `Shell.tscn`, headless, by a one-shot script, and with the structural test `tests/unit/ui/test_scenes_smoke.gd::test_req_ui_020_every_screen_works_with_keys_only` (every button is in the focus chain; the GDD 7.3 actions exist in the InputMap). No mouse event was sent.

Gaps found and fixed in S7-05:

- A modal (Pause, Settings) let the arrow keys leave it: the screen under the modal kept focusable nodes (Down moved the focus to the Dive screen). `Shell._set_screen_processing` now blocks the focus of the screen under a modal and gives it back when the modal closes.
- The Bench had no key for Archive All: `A` (`archive_all`) now works there (`BenchScreen._unhandled_input`).

| Screen | Action | Keys | Result | Note |
| :--- | :--- | :--- | :--- | :--- |
| Title | Move focus through the menu | Down, Up | works | NewRunButton > SeedEdit > NewRunButton |
| Title | New Run | Enter on New Run | works | screen: dive |
| Dive | Select the card in slot 5 | 5 | works | selected=true |
| Dive | Move the preview | Down / Up | works |  |
| Dive | Cancel the selection | Esc | works |  |
| Dive | Confirm the move | Enter | works | depth 0 > 3 |
| Dive | Flush a card | F | works | accepted (a refusal shows its reason) |
| Dive | Add a Power Cell, backpack, tools | G, B, Tab | works | accepted with no error |
| Dive | Open Pause | Esc | works |  |
| Pause | Move focus | Down, Up | works | ResumeButton > SettingsButton |
| Pause | Resume | Esc | works |  |
| Pause | Open Settings | Down, Enter on Settings | works | modal: SettingsScreen |
| Settings | Change a volume | Left / Right on a slider | works | 0.95 > 0.9 |
| Settings | Switch Motion | Enter on the toggle | works |  |
| Settings | Start a remap, then bind a key | Enter on a key row, then the key | works | label:  |
| Settings | Back | Esc | works |  |
| Bench | Archive All | A | works | rows 2, focus ConfirmButton |
| Bench | Move between ARCHIVE and SCRAP, rows | Left, Right, Up, Down | works | focus ScrapButton |
| Bench | Confirm | Enter on CONFIRM | works | screen: dive |
| Stratum Result | Continue | Enter on the one button | works | focus ActionButton |
| Run End | Done | Enter on DONE (focused at open) | works | focus DoneButton |
| Codex | Move in the grid | Arrow keys | works | focus BackButton > BackButton |
| Codex | Back | Esc | works | screen: title |
