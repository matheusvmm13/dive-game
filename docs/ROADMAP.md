# Roadmap: No Oxygen Included v2

This file tells the builder what to build, in which order, and when to stop. It splits the work into milestones M0 to M7. Each milestone has slices. A slice is about one working session of an agent.

## 1. How to use this file

### 1.1 Authority

When two files disagree, the file higher in this list wins.

1. [core-rules-mvp-constraints.md](core-rules-mvp-constraints.md) (locked; never edit)
2. [DECISIONS](DECISIONS/README.md) (amendments to the locked rules)
3. [GDD.md](GDD.md) (rules and content)
4. [SPEC.md](SPEC.md) (one row per rule, with its milestone)
5. This file (order of work, slices, demos)
6. The concept images in `docs/Concept/`

Reading rule: the builder reads only the current milestone's section, the SPEC rows for that milestone, and the GDD/ARCHITECTURE sections they name. Each milestone section has a "Read" line with those sections.

[ARCHITECTURE.md](ARCHITECTURE.md) owns class names, paths and the refactor backlog R-01 to R-31. [GATES.md](GATES.md) owns the gates and the stop rules. [DEMO.md](DEMO.md) tells the owner how to run a demo.

### 1.2 Milestone order

| Milestone | Name | Branch | Main result |
| :-: | :--- | :--- | :--- |
| M0 | Tooling and a green suite | `m0-tooling` | Godot 4.7.2 and the MCP toolkit work. The suite is green. The gates run. |
| M1 | Rule amendments | `m1-rules` | `src/core` follows the v2 rules and names. |
| M2 | Run structure | `m2-run` | 5 strata, Archive Picks, Codex and saves work in core. |
| M3 | Data layer and shell | `m3-shell` | Content is `Resource` data. One 1280x720 shell holds 8 screen scenes. |
| M4 | Art foundation | `m4-art` | 16-colour palette, art scripts and palette lock, pack art, Theme, ledges, card and tool art, relics, backdrops (4 Sprite Fusion anchors first). |
| M5 | UI migration | `m5-ui` | Authored scenes replace every painter and build the new look: ledges, character, cartridges, world HUD, juice. The legacy shell is gone. |
| M6 | Balance and content | `m6-balance` | Quotas from the sweep, bots v2, the 4-slot experiment, lessons rewritten. |
| M7 | Polish | `m7-polish` | Audio, accessibility, feel pass, Web export, the `v1` tag command for the owner. |

Do the milestones in this order. Do not start a milestone before the owner replies `continue` to the demo of the one before.

Chained branches. When the owner has not merged the branch of milestone N-1 yet, the branch of milestone N starts from the head of that branch. The gates allow this: `scope_guard.sh` and `arch_lint.sh` diff against the start of the current milestone, not against `main`. The start is the newest commit on HEAD whose subject does not start with `S<N>-`. So every commit of milestone N starts with a slice id of milestone N (`S<N>-<nn>: ...`): also the commit of the demo file (use the id of the last slice) and a fix after a failed demo step (use the id of the slice that it fixes). If every commit on HEAD is a slice commit, the scripts use the merge-base with `main`. A base-ref argument overrides both ([GATES.md](GATES.md) section 12.1).

### 1.3 Branch rule

- Each milestone has one branch `m<N>-<slug>` (names in the table above).
- The default branch is `main`. The owner merges the docs branch `docs/v2-design` into `main` before the kickoff.
- Before you create a branch, sync the local `main`: `git fetch origin`, `git switch main`, `git merge --ff-only origin/main`.
- Start M0 from `main`. Start each later branch from `main` when the owner has merged the branch before it, else from the head of the branch before it (chained branches, section 1.2).
- One commit per slice. The commit message starts with the slice id, for example `S1-03: BELT_SIZE constant and turn order`. A slice is finished only when its G1 passed, its BUILD_NOTES rows exist and its commit exists.
- Open one draft pull request per milestone: `gh pr create --draft --base main` (or another tool that the builder has). Push only the milestone branch.
- Never push to `main`. Never merge. Never force-push. The owner merges.

### 1.4 Slice loop

For each slice, in order:

1. Run `bash scripts/gates.sh g0 M<N>`. Fix a red G0 before new work.
2. Read the slice. Read the REQ rows of [SPEC.md](SPEC.md) and the R rows of [ARCHITECTURE.md](ARCHITECTURE.md) that it closes.
3. Do the work. Tests are optional. They are recommended for core logic (`src/core`, `proposed:src/data`, saves). The slice lists suggested test names from SPEC.md. UI, scenes, art and audio need no tests. Their proof is an MCP runtime screenshot and the owner demo.
4. Keep every existing test green. A test of legacy UI may go only with the UI that it tests. When a slice deletes or moves a test file that SPEC.md names, it ports the test to a file that stays and updates the "Test or evidence" cell of that SPEC row in the same commit. `docs/SPEC.md` is in the scope of every milestone for this cell only. The ID, rule, status and milestone of a SPEC row never change (`scope_guard.sh` fails on it). Then run `bash scripts/check_docs.sh`.
5. Run `bash scripts/gates.sh g1 M<N>`. It must exit 0.
6. Save the evidence that the slice names. Add the rows of the slice to [BUILD_NOTES.md](BUILD_NOTES.md) under the milestone heading (Rulings, MCP calls, Hand-written fallback; each row has a Date and a Slice column). Each slice adds at least one row.
7. Commit (one commit per slice).

### 1.5 Demo protocol (gate G3)

1. After the last slice, run `bash scripts/gates.sh g2 M<N>`. It must exit 0.
2. Save the G2 output as `docs/evidence/M<N>/g2.txt`.
3. Run every step of the "Demo script" of the milestone once yourself: headless with `GODOT_MCP_RUNTIME=0`, or through the MCP runtime (`game_start`, simulated input, runtime screenshot). Do the reset step of [DEMO.md](DEMO.md) section 2.1 first when a step needs a fresh profile.
4. Write `docs/demo/M<N>.md` from the template in [DEMO.md](DEMO.md). Copy the "Demo script" of the milestone below into "What to try". Do not invent other steps. Add steps only for a known issue. Write the result of your own run in "Builder check".
5. Commit (the message starts with the id of the last slice), push the branch, and open or update the draft pull request.
6. STOP (stop rule 8). Tell the owner that the demo is ready. Give the path of the demo file and the pull request link.
7. Wait until the owner replies `continue`. Do not start the next milestone before that reply.
8. If the owner reports a failed step, fix it on the same branch (the commit starts with the id of the slice that it fixes). Run G2 again. Update the demo file. Stop again.

### 1.6 Definition of done for the game

The game is "playable and polished" when all of these are true:

- A full 5-stratum run completes with no script errors.
- The careful bot hits the win bands of GDD section 10.2 in the sweep.
- All gates pass: `bash scripts/gates.sh g2 M7` exits 0.
- The owner has played the demo of every milestone (M0 to M7) and replied `continue` to each.

### 1.7 Slice fields

| Field | Meaning |
| :--- | :--- |
| Goal | One line. |
| Closes | The REQ ids of SPEC.md and the R ids of ARCHITECTURE.md that the slice finishes. Each id is in exactly one slice. |
| Files | Real paths. A path that does not exist yet has the prefix `proposed:`. |
| Tests (optional; recommended for core logic) | Suggested names from SPEC.md (`NEW:` names). A REQ that is `exists` keeps its current test. |
| Acceptance | Commands that must pass. |
| Evidence | Files to save under `docs/evidence/M<N>/`. |
| MCP | How the builder uses the Godot MCP Toolkit. |
| Risk | The main risk and the action against it. |

From M3 on, the builder takes one 1280x720 runtime screenshot of each of the 8 screens at the end of the milestone: `docs/evidence/M<N>/screen-<id>.png`, with the ids `title`, `dive`, `bench`, `stratum_result`, `run_end`, `codex`, `settings` and `pause`.

Evidence files that every milestone needs: `docs/evidence/M<N>/tests.txt` (the output of `bash scripts/run_tests.sh > docs/evidence/M<N>/tests.txt 2>&1`) and `docs/evidence/M<N>/mcp-audit.txt` (an excerpt of the toolkit audit log: timestamp, tool name, parameter hash, no file contents; [GATES.md](GATES.md) section 6.1 tells how to make it). [GATES.md](GATES.md) section 6 lists the rest.

### 1.8 Stop rules

This is a copy of [GATES.md](GATES.md) section 7, with the same numbers and words. GATES section 7 gives the examples and what to tell the owner.

1. An external blocker.
2. A conflict with the locked rules or a DECISIONS record.
3. The credit cap: stop at the credit cap.
4. The same gate fails 3 times with different fixes.
5. An action outside the repo.
6. An irreversible or destructive command.
7. The existing suite is red before any change (M0).
8. The milestone demo is ready (G3).

At M0 the builder changes no game code. A red new test or a layer violation is recorded in the M0 Rulings as `moved to M1: <gap>`, and the fix moves to M1.

## M0 Tooling and a green suite

**Goal.** Install and verify Godot 4.7.2 and the Godot MCP Toolkit. Run the existing suite once and confirm that it is green. Wire the gates.

**Read.** GDD sections 9 and 10.1. ARCHITECTURE sections 2, 3k, 3l and the backlog rows R-01 to R-03 of section 5. [SETUP.md](SETUP.md).

**Inputs needed from the owner** (see [SETUP.md](SETUP.md)):

- Godot 4.7.2 is installed. The path is in `GODOT`, or `godot` is on `PATH`, or the app is in `/Applications`.
- Node.js 22 or newer is installed.
- The Godot MCP Toolkit plugin is installed and enabled in the editor. The editor is open. The dock says "listening".
- The MCP client of the builder (Cursor or Grok Build) has the `godot-mcp-toolkit` entry.

**REQ coverage (66).** All `exists` rows of SPEC.md. They must stay green from M0 on.

REQ-LOOP-002, REQ-LOOP-003, REQ-LOOP-004, REQ-LOOP-005, REQ-LOOP-007, REQ-LOOP-008, REQ-LOOP-009, REQ-LOOP-010, REQ-LOOP-011, REQ-LOOP-013, REQ-LOOP-014, REQ-BELT-002, REQ-BELT-003, REQ-BELT-004, REQ-BELT-005, REQ-BELT-006, REQ-BELT-007, REQ-BELT-008, REQ-BELT-011, REQ-CARD-001, REQ-CARD-002, REQ-CARD-006, REQ-CARD-007, REQ-CARD-008, REQ-CARD-009, REQ-CARD-011, REQ-CARD-012, REQ-CARD-013, REQ-CARD-014, REQ-CARD-015, REQ-TILE-003, REQ-TILE-005, REQ-TILE-006, REQ-TILE-007, REQ-TILE-012, REQ-TILE-013, REQ-TILE-014, REQ-TILE-015, REQ-TILE-016, REQ-TILE-017, REQ-RELIC-002, REQ-RELIC-003, REQ-BENCH-001, REQ-BENCH-003, REQ-BENCH-010, REQ-BENCH-011, REQ-BENCH-012, REQ-BENCH-013, REQ-TOOL-002, REQ-TOOL-005, REQ-TOOL-006, REQ-TOOL-007, REQ-TOOL-008, REQ-TOOL-009, REQ-TOOL-010, REQ-TOOL-011, REQ-TOOL-014, REQ-TOOL-015, REQ-TOOL-017, REQ-UI-003, REQ-UI-004, REQ-UI-008, REQ-UI-009, REQ-UI-010, REQ-UI-016, REQ-ART-006.

**Backlog.** R-01, R-02, R-03.

### Slices

#### S0-01 Godot 4.7.2 and a green suite

- Goal: Find Godot 4.7.2, confirm that every script sets `GODOT_MCP_RUNTIME=0`, run the existing suite once and confirm it is green.
- Closes: R-01, R-02.
- Files: `scripts/run_tests.sh`, `scripts/export_web.sh` and `.github/workflows/tests.yml` (change one only if G0 check 3 fails for it; the docs branch already sets the variable in all three), `docs/evidence/M0/godot-version.txt` (new), `docs/evidence/M0/tests.txt` (new), `docs/BUILD_NOTES.md`.
- Tests (optional; recommended for core logic): none. Run all existing test files.
- Acceptance: `"$GODOT" --version` starts with `4.7.2`. `bash scripts/run_tests.sh` exits 0. `bash scripts/gates.sh g0 M0` shows `PASS: run_tests.sh` and has no FAIL line for `GODOT_MCP_RUNTIME`.
- Evidence: `godot-version.txt` (the version string and the path), `tests.txt` (the full GUT output).
- MCP: none. This slice uses the headless binary with `GODOT_MCP_RUNTIME=0`.
- Risk: the suite is red before any v2 change. Action: do not change game code to make it green. Record each red test in BUILD_NOTES and stop (stop rule 7: the existing suite is red before any change (M0)). The owner decides.

#### S0-02 MCP toolkit install and read-only probe

- Goal: Prove that the builder can reach the Godot MCP Toolkit, find the audit log method, turn off the toolkit updates and commit the owner's setup files.
- Closes: none.
- Files: `addons/godot_mcp_toolkit/**` (the owner's install, committed as found; never edited), `.mcp.json` (written by the plugin: Project > Tools > MCP Toolkit > Write .mcp.json), `proposed:.cursor/mcp.json`, `project.godot` (plugin enabled, the two update settings), `docs/SETUP.md` (section 3: the audit log method), `docs/evidence/M0/mcp-probe.txt` (new), `docs/evidence/M0/mcp-audit.txt` (new), `docs/BUILD_NOTES.md`.
- Tests (optional; recommended for core logic): none.
- Acceptance: the probe uses read-only tool calls only: `discover_tools` returns the tool groups, `project_get_settings` returns `application/run/main_scene`, and `editor_get_console` returns text. Then the builder sets `mcp_toolkit/updates/check_for_updates` and `mcp_toolkit/updates/install_mode` to off with `project_set_setting`, and reads them again with `project_get_settings`. `.mcp.json` and `.cursor/mcp.json` hold no token (the token is in `user://addons/godot_mcp_toolkit/`). If `.cursor/mcp.json` is absent, the builder writes it with the `godot-mcp-toolkit` entry of `.mcp.json`; if it is present, it adds that entry when it is missing and keeps the other entries. The audit log method is in BUILD_NOTES and in SETUP.md section 3 ([GATES.md](GATES.md) section 6.1).
- Evidence: `mcp-probe.txt` (the tool group list, the main scene value, the toolkit version from the `version=` line of `addons/godot_mcp_toolkit/plugin.cfg`), `mcp-audit.txt` (made with the method of GATES section 6.1).
- MCP: read-only calls for the probe. Then `project_set_setting` for the two update settings only. No other mutating tool in this slice.
- Risk: the toolkit does not connect. Action: stop (stop rule: external blocker). Tell the owner which check of [SETUP.md](SETUP.md) failed.

#### S0-03 Wire the gates and the layer test

- Goal: The sweep command documents `GODOT_MCP_RUNTIME=0`. A layer test guards `src/core`.
- Closes: R-03.
- Files: `scripts/balance_sweep.gd` (header comment: the run command with `GODOT_MCP_RUNTIME=0`), `proposed:tests/unit/test_layers.gd`.
- Tests (optional; recommended for core logic): `proposed:tests/unit/test_layers.gd` with the core checks of ARCHITECTURE.md section 3k (no `extends Node` or `Control` in `src/core`; no `load(`, `preload(` or `Resource` in `src/core`). The checks for screens and autoloads come at M3.
- Acceptance: `bash scripts/gates.sh g1 M0` exits 0.
- Evidence: `tests.txt` (updated).
- MCP: none (scripts only). Validate the test script with `scripts/run_tests.sh`.
- Risk: the layer test finds a real violation in today's core. Action: do not fix game code at M0. Leave that check out of the committed test, record it in the M0 Rulings as `moved to M1: <violation, check name>`, and the fix (and the check) go to M1.

#### S0-04 Turn and dive rows

- Goal: Confirm the LOOP rows that exist. Add the tests for their missing clauses.
- Closes: REQ-LOOP-002, REQ-LOOP-003, REQ-LOOP-004, REQ-LOOP-005, REQ-LOOP-007, REQ-LOOP-008, REQ-LOOP-009, REQ-LOOP-010, REQ-LOOP-011, REQ-LOOP-013, REQ-LOOP-014.
- Files: `tests/unit/core/test_dive_turns.gd`, `tests/unit/core/test_trench_graph.gd`, `tests/unit/core/test_run_loop.gd`.
- Tests (optional; recommended for core logic): `tests/unit/core/test_dive_turns.gd::test_req_loop_002_lost_loot_relics_count_for_drain`, `tests/unit/core/test_dive_turns.gd::test_req_loop_005_dive_two_starts_with_defaults`, `tests/unit/core/test_trench_graph.gd::test_req_loop_009_lost_loot_four_placement_cases`, `tests/unit/core/test_run_loop.gd::test_req_loop_013_three_dive_stratum_runs_in_order`.
- Acceptance: `bash scripts/gates.sh g1 M0` exits 0.
- Evidence: `tests.txt` (updated).
- MCP: none (tests only).
- Risk: a new clause test shows a real rule gap. Action: do not fix game code at M0 and do not commit the red test. Record it in the M0 Rulings as `moved to M1: <gap, test name>`. The fix and the test move to M1.

#### S0-05 Belt and card rows

- Goal: Confirm the BELT and CARD rows that exist. Add the Level II name test.
- Closes: REQ-BELT-002, REQ-BELT-003, REQ-BELT-004, REQ-BELT-005, REQ-BELT-006, REQ-BELT-007, REQ-BELT-008, REQ-BELT-011, REQ-CARD-001, REQ-CARD-002, REQ-CARD-006, REQ-CARD-007, REQ-CARD-008, REQ-CARD-009, REQ-CARD-011, REQ-CARD-012, REQ-CARD-013, REQ-CARD-014, REQ-CARD-015.
- Files: `tests/unit/core/test_conveyor_state.gd`, `tests/unit/core/test_cards_move.gd`, `tests/unit/core/test_cards_salvage_sonar.gd`, `tests/unit/core/test_melt_tray.gd`, `tests/unit/ui/test_display_names.gd`.
- Tests (optional; recommended for core logic): `tests/unit/ui/test_display_names.gd::test_req_card_015_level_two_name_has_suffix`.
- Acceptance: `bash scripts/gates.sh g1 M0` exits 0.
- Evidence: `tests.txt` (updated).
- MCP: none (tests only).
- Risk: the display name has no ` II` suffix today. Action: do not fix game code at M0 and do not commit the red test. Record it in the M0 Rulings as `moved to M1: Level II suffix, test_req_card_015_level_two_name_has_suffix`. M1 adds the suffix in the presenter (`src/ui/presenters`), not in core.

#### S0-06 Tile and relic rows

- Goal: Confirm the TILE and RELIC rows that exist. Add the HUD drain text test.
- Closes: REQ-TILE-003, REQ-TILE-005, REQ-TILE-006, REQ-TILE-007, REQ-TILE-012, REQ-TILE-013, REQ-TILE-014, REQ-TILE-015, REQ-TILE-016, REQ-TILE-017, REQ-RELIC-002, REQ-RELIC-003.
- Files: `tests/unit/core/test_movement.gd`, `tests/unit/core/test_trench_fork.gd`, `tests/unit/core/test_dive_forks.gd`, `tests/unit/core/test_chunk_assembler.gd`, `tests/unit/core/test_depth_ramp.gd`, `tests/unit/core/test_treasure.gd`, `tests/unit/ui/test_hud_model.gd`.
- Tests (optional; recommended for core logic): `tests/unit/ui/test_hud_model.gd::test_req_relic_003_hud_shows_drain_per_turn`.
- Acceptance: `bash scripts/gates.sh g1 M0` exits 0.
- Evidence: `tests.txt` (updated).
- MCP: none (tests only).
- Risk: low. The rows already have tests.

#### S0-07 Bench and tool rows

- Goal: Confirm the BENCH and TOOL rows that exist.
- Closes: REQ-BENCH-001, REQ-BENCH-003, REQ-BENCH-010, REQ-BENCH-011, REQ-BENCH-012, REQ-BENCH-013, REQ-TOOL-002, REQ-TOOL-005, REQ-TOOL-006, REQ-TOOL-007, REQ-TOOL-008, REQ-TOOL-009, REQ-TOOL-010, REQ-TOOL-011, REQ-TOOL-014, REQ-TOOL-015, REQ-TOOL-017.
- Files: `tests/unit/core/test_run_loop.gd`, `tests/unit/core/test_workbench.gd`, `tests/unit/core/test_gadget_hand.gd`, `tests/unit/core/test_gadgets.gd`, `tests/unit/ui/test_game_session.gd`.
- Tests (optional; recommended for core logic): none in M0. The missing clause of the Salvage II draw (only unlocked tools) needs the unlock list of M2. Slice S2-06 adds `test_req_tool_006_salvage_draw_offers_unlocked_tool`.
- Acceptance: `bash scripts/gates.sh g1 M0` exits 0.
- Evidence: `tests.txt` (updated).
- MCP: none.
- Risk: low.

#### S0-08 UI and art rows that exist

- Goal: Confirm the UI and ART rows that exist. Add the preview-equals-turn test.
- Closes: REQ-UI-003, REQ-UI-004, REQ-UI-008, REQ-UI-009, REQ-UI-010, REQ-UI-016, REQ-ART-006.
- Files: `tests/unit/ui/test_preview_highlights.gd`, `tests/unit/ui/test_tap_router.gd`, `tests/unit/ui/test_ledger_model.gd`, `tests/unit/ui/test_ledger_snap.gd`, `tests/unit/ui/test_turnaround_warning.gd`, `tests/unit/ui/test_hint_text.gd`, `tests/unit/ui/test_ui_text_is_font_safe.gd`, `tests/unit/ui/test_turn_planner.gd`.
- Tests (optional; recommended for core logic): `tests/unit/ui/test_turn_planner.gd::test_req_ui_003_preview_equals_real_turn_over_seeds` (50 seeded turns; this one tests the shared simulation, so it is core logic).
- Acceptance: `bash scripts/gates.sh g1 M0` exits 0.
- Evidence: `tests.txt` (updated), `mcp-audit.txt`.
- MCP: none.
- Risk: the preview and the turn differ on some seed. Action: that is a real bug, but do not fix game code at M0 and do not commit the red test. Record the seeds in the M0 Rulings as `moved to M1: preview differs from turn, test_req_ui_003_preview_equals_real_turn_over_seeds`. M1 fixes it in `TurnPlanner` or `TurnMachine`.

### M0 gate checklist

- [ ] G0: `bash scripts/gates.sh g0 M0` exits 0.
- [ ] G1: `bash scripts/gates.sh g1 M0` exits 0 after each slice.
- [ ] G2: `bash scripts/gates.sh g2 M0` exits 0. The sweep lines are informational.
- [ ] G3: the owner plays the demo and replies `continue`.

**Evidence list.** `docs/evidence/M0/tests.txt`, `docs/evidence/M0/mcp-audit.txt`, `docs/evidence/M0/godot-version.txt`, `docs/evidence/M0/mcp-probe.txt`, `docs/evidence/M0/g2.txt`.

**DEMO GATE.** After G2 passes, the builder writes `docs/demo/M0.md` from the [DEMO.md](DEMO.md) template and STOPS until the owner replies `continue`.

Demo script (the game as found, before v2):

- Do the reset step of [DEMO.md](DEMO.md) section 2.1 (project name today: "Trench Shift"). Lesson 1 opens only on a fresh profile.
- Open `project.godot` in Godot 4.7.2. Confirm that the import has no error in the Output panel.
- Confirm that the MCP Toolkit dock says "listening".
- Press F5. Expected: the 1280x720 Lesson 1 screen opens (`src/ui/tutorial/TutorialLesson1.tscn`).
- Play Lesson 1 to its end, or select SKIP. Expected: the game changes to the old 270x480 shell (`src/ui/Main.tscn`). This is the known "two shells" gap that M3 fixes.
- Stop the game. Open `src/ui/Main.tscn` and press F6 with Main Run Args `--seed=7 --no-tutorial`. Expected: a level starts with seed 7. Relic tiles still show their dots (M1 hides them).
- Set Main Run Args to `--demo --seed=7` and press F6 again. Expected: the demo bot plays by itself with no error.
- Open the Debugger > Errors tab. Expected: no error.
- Open `docs/evidence/M0/tests.txt`. Expected: the last line says "All tests passed".

## M1 Rule amendments in src/core

**Goal.** Change `src/core` to the v2 rules of the DECISIONS records 0002, 0003, 0005, 0006, 0007 and 0008. Rename the old identifiers to the v2 names.

**Read.** GDD sections 3.2, 4.1 to 4.7, 5.1 to 5.8 and 12. ARCHITECTURE sections 2.2 and the backlog rows R-04 to R-08 of section 5. DECISIONS 0002, 0003, 0005, 0006, 0007 and 0008.

**Inputs needed from the owner.** None beyond M0. The editor with the MCP Toolkit must stay available for the project name change and the screenshot.

**REQ coverage (30).** REQ-LOOP-001, REQ-LOOP-006, REQ-BELT-001, REQ-CARD-003, REQ-CARD-004, REQ-CARD-005, REQ-CARD-010, REQ-TILE-001, REQ-TILE-002, REQ-TILE-004, REQ-TILE-008, REQ-TILE-009, REQ-TILE-010, REQ-TILE-011, REQ-RELIC-004, REQ-RELIC-005, REQ-BENCH-002, REQ-BENCH-004, REQ-BENCH-005, REQ-BENCH-006, REQ-BENCH-007, REQ-BENCH-008, REQ-BENCH-009, REQ-TOOL-001, REQ-TOOL-004, REQ-TOOL-012, REQ-TOOL-013, REQ-TOOL-016, REQ-TOOL-018, REQ-UI-006.

**Backlog.** R-04, R-05, R-06, R-07, R-08.

Rules for M1:

- First read the M0 Rulings rows `moved to M1: ...`. Fix each one in the M1 slice whose Files hold its code (or in S1-01 when no slice holds it), with its test. Record the fix as a Ruling of that slice.
- Rename identifiers and source files. Do not rename test files: SPEC.md names them by path. If a test file must move, change its SPEC.md path in the same commit and run `bash scripts/check_docs.sh`.
- Move or rename a `.gd` file with the editor or the MCP, so its `.uid` file follows it.
- Unlocked tools do not exist before M2. In M1, core functions that need the unlock list take it as a parameter. Tests pass the list. The game passes all 12 tools until M2.

### Slices

#### S1-01 Rename, part 1: Power Cell and Archive Points

- Goal: Rename `batteries` to Power Cell names and `research_points` to AP names in `src` and `tests`.
- Closes: none (the backlog row closes in S1-02).
- Files: every file that the acceptance grep finds. Today: `src/core/ConveyorState.gd`, `src/core/RunState.gd`, `src/core/RunLoop.gd`, `src/core/SuitModules.gd`, `src/core/TurnAction.gd`, `src/core/TurnMachine.gd`, `src/core/TurnReport.gd`, `src/core/TurnResolver.gd`, `src/core/Workbench.gd` (renamed in S1-02), `src/ui/presenters/*.gd` (only lines that use the two names), `src/ui/draw/*.gd` (`ConveyorPainter.gd`, `HudPainter.gd`, `TrayPainter.gd`, `UiKit.gd`), `src/ui/tutorial/ConveyorStrip.gd`, `src/ui/tutorial/SideMeters.gd`, `scripts/balance_sweep.gd`, `tests/unit/**/*.gd`.
- Tests (optional; recommended for core logic): none new. The existing suite is the guard.
- Acceptance: `grep -rn 'batteries\|research_points' src scripts` gives 0 lines. `bash scripts/gates.sh g1 M1` exits 0.
- Evidence: `tests.txt`.
- MCP: script validation tool after each file, or `scripts/run_tests.sh`.
- Risk: a large diff. Action: rename one name at a time and run the suite after each name. Commit once, at the end of the slice (one commit per slice).

#### S1-02 Rename, part 2: Tool, Sorting Bench, Lost Loot, Spare Tank

- Goal: Rename the other old identifiers of GDD section 12.1 and add a guard test for old names.
- Closes: R-04.
- Files: the old files of the rename table below, `src/core/**/*.gd` (each file that uses an old name, `src/core/cards/SalvageCard.gd` included), `src/core/README.md`, `src/ui/presenters/*.gd`, `src/ui/*.gd`, `src/ui/tutorial/SideMeters.gd` and `src/ui/tutorial/SideMeters.tscn` (node `GadgetButtons`), `src/ui/tutorial/TutorialLesson1.gd`, `src/ui/Main.tscn` and `src/ui/tutorial/*.tscn` (opened and saved again with `editor_save_scene`), `scripts/balance_sweep.gd`, `tests/unit/**/*.gd` (contents only), `proposed:tests/unit/test_old_names.gd`.
- Rename table (use the new names in every later slice, also in BUILD_NOTES):

| Old file | New file | New class |
| :--- | :--- | :--- |
| `src/core/Gadgets.gd` | `proposed:src/core/Tools.gd` | `Tools` |
| `src/core/GadgetHand.gd` | `proposed:src/core/ToolHand.gd` | `ToolHand` |
| `src/core/GadgetDeck.gd` | `proposed:src/core/ToolDeck.gd` | `ToolDeck` |
| `src/core/GadgetTarget.gd` | `proposed:src/core/ToolTarget.gd` | `ToolTarget` |
| `src/core/Workbench.gd` | `proposed:src/core/SortingBench.gd` | `SortingBench` |
| `src/core/MeltTray.gd` | `proposed:src/core/ScrapTray.gd` | `ScrapTray` |
| `src/core/LevelConfig.gd` | `proposed:src/core/StratumConfig.gd` | `StratumConfig` |
| `src/ui/presenters/WorkbenchModel.gd` | `proposed:src/ui/presenters/BenchModel.gd` | `BenchModel` |
| `src/ui/WorkbenchScreen.gd` (legacy, deleted in M5) | `proposed:src/ui/LegacyBenchScreen.gd` | `LegacyBenchScreen` |

| Old identifier | New identifier |
| :--- | :--- |
| `is_ruin_stack` | `is_lost_loot` |
| `SPARE_O2_CANISTER` | `SPARE_TANK` |
| `batteries` (S1-01) | `power_cells` |
| `research_points` (S1-01) | `archive_points` |

`ToolDef` stays free for the data layer (ARCHITECTURE.md section 3b). `BenchModel` is the target name of ARCHITECTURE.md section 3d. Test file names do not change (SPEC.md paths).
- Tests (optional; recommended for core logic): `proposed:tests/unit/test_old_names.gd` greps `src` for `Gadget`, `Workbench`, `MeltTray`, `LevelConfig`, `is_ruin_stack`, `SPARE_O2_CANISTER`, `batteries`, `research_points`.
- Acceptance: the guard test passes. `bash scripts/gates.sh g1 M1` exits 0.
- Evidence: `tests.txt`.
- MCP: move and rename scripts with the editor or the MCP file tools, so the `.uid` files follow. Check `editor_get_console` for missing-script errors after each move.
- Risk: a class rename breaks a `.tscn` or `.tres` reference. Action: open each scene whose script uses a renamed class (`src/ui/Main.tscn`, `src/ui/tutorial/*.tscn`) with `scene_open` and save it with `editor_save_scene`. Log each saved scene under "MCP calls". Then run the suite.

#### S1-03 BELT_SIZE, turn order and project name

- Goal: Add the `BELT_SIZE` constant, prove the five-step turn and the free play at Depth 0, and rename the project.
- Closes: REQ-BELT-001, REQ-LOOP-001, REQ-LOOP-006; R-06, R-07, R-08.
- Files: `src/core/ConveyorState.gd`, `src/core/TurnMachine.gd`, `src/core/Direction.gd`, `project.godot`, `tests/unit/core/test_conveyor_state.gd`, `tests/unit/core/test_turn_machine.gd`, `proposed:tests/unit/test_layers.gd`.
- Tests (optional; recommended for core logic): `tests/unit/core/test_conveyor_state.gd::test_req_belt_001_belt_size_constant_is_five`, `tests/unit/core/test_turn_machine.gd::test_req_loop_001_turn_runs_five_steps_in_order`, `tests/unit/core/test_turn_machine.gd::test_req_loop_006_any_legal_play_at_depth_zero`. The layer test reads `application/config/name`.
- Acceptance: `grep -rn 'BELT_SIZE' src/core` has hits. No belt code uses a literal 5. `project.godot` has `config/name="No Oxygen Included"`. `bash scripts/gates.sh g1 M1` exits 0.
- Evidence: `tests.txt`.
- MCP: `project_set_setting` for `application/config/name`. Do not edit `project.godot` by hand while the editor runs.
- Risk: the new project name changes the `user://` folder (ARCHITECTURE.md open question 9). Action: accept it. Record it in BUILD_NOTES.

#### S1-04 Ocean Current push 1 and the two movement hazards

- Goal: Every current pushes exactly 1 tile. Cable Snag and Toxic Pocket work in movement.
- Closes: REQ-TILE-004, REQ-TILE-010, REQ-TILE-011.
- Files: `src/core/TrenchTile.gd`, `src/core/TurnResolver.gd`, `src/core/WalkPlan.gd`, `src/core/ChunkTemplate.gd`, `tests/unit/core/test_movement.gd`.
- Tests (optional; recommended for core logic): `tests/unit/core/test_movement.gd::test_req_tile_004_current_pushes_exactly_one_tile`, `tests/unit/core/test_movement.gd::test_req_tile_010_cable_snag_costs_extra_movement`, `tests/unit/core/test_movement.gd::test_req_tile_011_toxic_pocket_costs_two_oxygen`. Replace the old test `test_a_strength_two_current_pushes_two_tiles`.
- Acceptance: `bash scripts/gates.sh g1 M1` exits 0.
- Evidence: `tests.txt`.
- MCP: none (core only).
- Risk: lesson 4 and chunk text still hold a current strength. Action: ignore the strength value in `ChunkTemplate`. Keep the text format.

#### S1-05 Hidden relics in the generator

- Goal: Relic tiers come from the zone odds and the seed. Each relic gets an identity. All hidden relics share one badge.
- Closes: REQ-TILE-001, REQ-TILE-002, REQ-RELIC-004, REQ-UI-006.
- Files: `src/core/ChunkAssembler.gd`, `src/core/ChunkLibrary.gd`, `src/core/Treasure.gd`, `proposed:src/core/RelicTable.gd` (15 relics and the zone odds as core constants until M3), `src/ui/presenters/TileBadges.gd`, `tests/unit/core/test_chunk_assembler.gd`, `tests/unit/ui/test_trench_layout.gd`, `tests/unit/ui/test_tile_badges.gd`.
- Tests (optional; recommended for core logic): `tests/unit/core/test_chunk_assembler.gd::test_req_tile_002_tier_rolls_follow_zone_odds`, `tests/unit/core/test_chunk_assembler.gd::test_req_relic_004_identity_is_picked_within_the_tier`. Suggested for the presenter: `tests/unit/ui/test_trench_layout.gd::test_req_tile_001_hidden_relics_share_one_badge`, `tests/unit/ui/test_tile_badges.gd::test_req_ui_006_hidden_relics_share_one_badge`.
- Acceptance: the same seed gives the same tiers and identities. `bash scripts/gates.sh g1 M1` exits 0.
- Evidence: `tests.txt`, `dive-hidden-relics.png` (MCP runtime screenshot of the legacy shell with hidden relic tiles).
- MCP: `game_start` on `src/ui/Main.tscn` with `--seed=7 --no-tutorial`, then the runtime screenshot tool.
- Risk: the zone odds change the old sweep numbers. Action: expected. The sweep is informational until M6.

#### S1-06 Salvage and Sonar on hidden relics

- Goal: Salvage and Sonar follow DECISIONS 0002.
- Closes: REQ-CARD-003, REQ-CARD-004, REQ-CARD-005, REQ-CARD-010, REQ-RELIC-005.
- Files: `src/core/cards/SalvageCard.gd`, `src/core/cards/SonarCard.gd`, `src/core/Treasure.gd`, `src/core/TurnResolver.gd`, `src/ui/presenters/HintText.gd` (refusal text), `tests/unit/core/test_cards_salvage_sonar.gd`, `tests/unit/core/test_treasure_known.gd`.
- Tests (optional; recommended for core logic): `tests/unit/core/test_cards_salvage_sonar.gd::test_req_card_003_salvage_takes_relic_within_strength`, `tests/unit/core/test_cards_salvage_sonar.gd::test_req_card_004_failed_salvage_reveals_tier_spends_turn`, `tests/unit/core/test_cards_salvage_sonar.gd::test_req_card_005_salvage_refusal_cases_spend_no_turn`, `tests/unit/core/test_cards_salvage_sonar.gd::test_req_card_010_sonar_reveals_tier_identity_and_points`, `tests/unit/core/test_treasure_known.gd::test_req_relic_005_reveal_flags_per_source`.
- Acceptance: `bash scripts/gates.sh g1 M1` exits 0.
- Evidence: `tests.txt`.
- MCP: none (core only).
- Risk: the bot (`DemoBot`) plays Salvage on hidden tiles and stalls. Action: the bot keeps the old policy until M6. Accept more failed pick-ups now.

#### S1-07 Sealed Case and Silt Cloud

- Goal: Add the Sealed Case tile and the Silt Cloud rule for Sonar.
- Closes: REQ-TILE-008, REQ-TILE-009.
- Files: `src/core/TrenchTile.gd`, `src/core/cards/SalvageCard.gd`, `src/core/cards/SonarCard.gd`, `src/core/ChunkTemplate.gd`, `tests/unit/core/test_trench_tile.gd`.
- Tests (optional; recommended for core logic): `tests/unit/core/test_trench_tile.gd::test_req_tile_008_sealed_case_opens_at_strength_two`, `tests/unit/core/test_trench_tile.gd::test_req_tile_009_silt_cloud_blocks_sonar_reading`.
- Acceptance: `bash scripts/gates.sh g1 M1` exits 0.
- Evidence: `tests.txt`.
- MCP: none (core only).
- Risk: the tileset has no atlas cell for the new tiles. Action: do not renumber atlas IDs. New tiles get art in M4.

#### S1-08 Twelve tools

- Goal: The tool set has 12 tools with tier, type and one number. Lift Bag and Charge Pick work. No tool changes the turn rules.
- Closes: REQ-TOOL-001, REQ-TOOL-004, REQ-TOOL-016, REQ-TOOL-018.
- Files: `proposed:src/core/Tools.gd`, `proposed:src/core/ToolHand.gd`, `proposed:src/core/ToolDeck.gd` (S1-02 names), `tests/unit/core/test_gadget_hand.gd`, `tests/unit/core/test_gadgets.gd`.
- Tests (optional; recommended for core logic): `tests/unit/core/test_gadget_hand.gd::test_req_tool_001_twelve_tools_six_common_six_rare`, `tests/unit/core/test_gadgets.gd::test_req_tool_004_tools_never_change_turn_rules`, `tests/unit/core/test_gadgets.gd::test_req_tool_016_lift_bag_adds_one_slot`, `tests/unit/core/test_gadgets.gd::test_req_tool_018_charge_pick_clears_coral_and_snag`. Replace the old test `test_there_are_eight_distinct_gadgets`.
- Acceptance: `bash scripts/gates.sh g1 M1` exits 0.
- Evidence: `tests.txt`.
- MCP: none (core only).
- Risk: tool IDs are `String` constants. Action: keep `String` IDs in M1. M3 changes them to `StringName`.

#### S1-09 Scout tools

- Goal: Ping and Loaded Dice reveal tier and identity, never points.
- Closes: REQ-TOOL-012, REQ-TOOL-013.
- Files: `proposed:src/core/Tools.gd`, `proposed:src/core/ToolTarget.gd`, `src/core/Treasure.gd`, `tests/unit/core/test_gadgets.gd`.
- Tests (optional; recommended for core logic): `tests/unit/core/test_gadgets.gd::test_req_tool_012_ping_reveals_tier_and_identity_only`, `tests/unit/core/test_gadgets.gd::test_req_tool_013_loaded_dice_rerolls_and_reveals`.
- Acceptance: `bash scripts/gates.sh g1 M1` exits 0.
- Evidence: `tests.txt`.
- MCP: none (core only).
- Risk: Loaded Dice uses a second RNG. Action: use the run RNG only (GDD designer's call 20).

#### S1-10 Sorting Bench without Suit Modules

- Goal: Delete Suit Modules. The high-tier tray has no module option. Only a Level II pick is unique. Lost Loot gives one row per relic.
- Closes: REQ-BENCH-002, REQ-BENCH-005, REQ-BENCH-006; R-05.
- Files: `src/core/SuitModules.gd` (delete, with its `.uid`), `proposed:src/core/ScrapTray.gd`, `proposed:src/core/SortingBench.gd`, `src/core/RewardCard.gd`, `tests/unit/core/test_workbench.gd`, `tests/unit/core/test_melt_tray.gd`.
- Tests (optional; recommended for core logic): `tests/unit/core/test_workbench.gd::test_req_bench_002_lost_loot_one_row_per_relic`, `tests/unit/core/test_melt_tray.gd::test_req_bench_005_high_tier_tray_has_no_modules`, `tests/unit/core/test_workbench.gd::test_req_bench_006_only_level_two_pick_is_unique`.
- Acceptance: `grep -rn SuitModules src` gives 0 lines. `bash scripts/gates.sh g1 M1` exits 0.
- Evidence: `tests.txt`.
- MCP: none (core only).
- Risk: presenters show module rewards. Action: remove the module branch in `src/ui/presenters/OfferModel.gd` and `proposed:src/ui/presenters/BenchModel.gd` in the same commit.

#### S1-11 Tray pools from unlocked tools

- Goal: Trays draw only from unlocked tools, with the fallback order and short trays.
- Closes: REQ-BENCH-004, REQ-BENCH-007, REQ-BENCH-008, REQ-BENCH-009.
- Files: `proposed:src/core/ScrapTray.gd`, `proposed:src/core/SortingBench.gd`, `tests/unit/core/test_workbench.gd`, `tests/unit/core/test_melt_tray.gd`.
- Tests (optional; recommended for core logic): `tests/unit/core/test_workbench.gd::test_req_bench_004_low_tier_tray_uses_unlocked_commons`, `tests/unit/core/test_melt_tray.gd::test_req_bench_007_tray_draws_only_unlocked_tools`, `tests/unit/core/test_melt_tray.gd::test_req_bench_008_tool_option_fallback_order`, `tests/unit/core/test_melt_tray.gd::test_req_bench_009_short_tray_and_empty_tray`.
- Acceptance: `bash scripts/gates.sh g1 M1` exits 0.
- Evidence: `tests.txt`, `mcp-audit.txt`.
- MCP: none (core only).
- Risk: the affinity table is a draft (GDD open question 7). Action: use the GDD section 5.4 draft. The owner can edit it later.

### M1 gate checklist

- [ ] G0: `bash scripts/gates.sh g0 M1` exits 0.
- [ ] G1: `bash scripts/gates.sh g1 M1` exits 0 after each slice.
- [ ] G2: `bash scripts/gates.sh g2 M1` exits 0. The sweep lines are informational.
- [ ] G3: the owner plays the demo and replies `continue`.

**Evidence list.** `docs/evidence/M1/tests.txt`, `docs/evidence/M1/mcp-audit.txt`, `docs/evidence/M1/dive-hidden-relics.png`, `docs/evidence/M1/g2.txt`.

**DEMO GATE.** After G2 passes, the builder writes `docs/demo/M1.md` from the [DEMO.md](DEMO.md) template and STOPS until the owner replies `continue`.

Demo script (v2 rules in the legacy shell):

- Open `src/ui/Main.tscn`. Set Main Run Args to `--seed=7 --no-tutorial`. Press F6.
- Expected: the window title says "No Oxygen Included".
- Look at the trench. Expected: every relic tile has the same hidden badge. No dots show.
- Dive to a hidden relic. Play Salvage in Slot 1 or 2 (low strength). Expected: when the tier is above the strength, the tier shows, the relic stays on the tile and the turn is spent.
- Play Sonar. Expected: the nearest hidden relics ahead show tier and points.
- Step onto an Ocean Current. Expected: the push is exactly 1 tile.
- Fill the backpack and play Salvage on another relic. Expected: the text "Backpack is full" shows and no turn is spent.
- Surface with relics and Scrap a 3-dot or higher relic. Expected: the tray has no Suit Module option.
- Stop the game. Open the Debugger > Errors tab. Expected: no error.
- Not done yet: new hazards appear only in their strata (M2). The new tiles have no art (M4).

## M2 Run structure

**Goal.** A run is 5 strata with their own trench, quota and hazards. The Codex, the Archive Picks and the two saves work in core and in the save layer.

**Read.** GDD sections 3.1, 4.8 to 4.10, 5.2, 5.4, 5.6, 5.7, 5.9, 5.10 and 6. ARCHITECTURE sections 3a, 3h, open question 6 of section 6 and the backlog rows R-09 to R-11 of section 5. DECISIONS 0004.

**Inputs needed from the owner.** None beyond M0.

**REQ coverage (27).** REQ-LOOP-012, REQ-LOOP-015, REQ-BELT-009, REQ-TILE-018, REQ-RELIC-006, REQ-TOOL-003, REQ-RUN-001, REQ-RUN-002, REQ-RUN-003, REQ-RUN-004, REQ-RUN-005, REQ-RUN-006, REQ-RUN-007, REQ-RUN-008, REQ-CODEX-001, REQ-CODEX-002, REQ-CODEX-003, REQ-CODEX-004, REQ-CODEX-005, REQ-CODEX-006, REQ-CODEX-007, REQ-CODEX-008, REQ-SAVE-001, REQ-SAVE-002, REQ-SAVE-003, REQ-SAVE-004, REQ-SAVE-005.

**Backlog.** R-09, R-10, R-11.

Rules for M2:

- The stratum table is a core constant in M2. M3 moves it to `StratumDef` files (ARCHITECTURE.md open question 6).
- Saves take a base path. Tests pass a temp folder and never touch the real `user://` files.
- Lore text and Codex entries are core data in M2. Their screens come in M3.

### Slices

#### S2-01 Move the session out of presenters

- Goal: Move `GameSession` to `RunSession` in `src/session`, then split the flow states into `RunFlow`.
- Closes: R-09.
- Files: `src/ui/presenters/GameSession.gd` (moves to `proposed:src/session/RunSession.gd`), `proposed:src/session/RunFlow.gd`, `src/ui/presenters/DemoBot.gd` (moves to `proposed:src/session/DemoBot.gd`), `scripts/balance_sweep.gd`, `src/ui/Main.gd`, `src/dev/DemoDriver.gd`, `tests/unit/ui/test_game_session.gd`, `tests/unit/ui/test_demo_bot.gd`.
- Tests (optional; recommended for core logic): none new. `tests/unit/ui/test_game_session.gd` must stay green after the move.
- Acceptance: `bash scripts/gates.sh g1 M2` exits 0. The sweep command of `scripts/balance_sweep.gd` still prints its summary line.
- Evidence: `tests.txt`.
- MCP: move the scripts with the editor or the MCP, so the `.uid` files follow. Check `editor_get_console` for errors.
- Risk: many tests use `GameSession`. Action: move first and commit. Split second, in a separate commit.

#### S2-02 Strata table and run seeds

- Goal: A run has 5 strata in order, each with its depth, dives and quota as data. Stratum seeds come from the run seed.
- Closes: REQ-RUN-001, REQ-RUN-002, REQ-RUN-005; R-11.
- Files: `proposed:src/core/StratumConfig.gd` (S1-02 name; becomes the stratum table), `proposed:src/core/StratumTable.gd`, `src/core/RunState.gd`, `tests/unit/core/test_run_state.gd`.
- Tests (optional; recommended for core logic): `tests/unit/core/test_run_state.gd::test_req_run_001_five_strata_in_order`, `tests/unit/core/test_run_state.gd::test_req_run_002_quota_is_stratum_data_and_ap_resets`, `tests/unit/core/test_run_state.gd::test_req_run_005_run_seed_gives_same_five_trenches`. Replace the old test `test_the_quota_is_twelve_per_dive_minus_four`.
- Acceptance: the table holds GDD section 5.9 values (depths 10, 14, 18, 18, 18; dives 3, 3, 3, 4, 4; start quotas 27, 32, 32, 44, 44). `bash scripts/gates.sh g1 M2` exits 0.
- Evidence: `tests.txt`.
- MCP: none (core only).
- Risk: the old free levels (`--level=0..3`) of the sweep go away. Action: keep a level entry point in the sweep until S6-01 replaces it.

#### S2-03 Stratum hazards and the Vault hoard

- Goal: Each signature hazard appears in its own stratum and in the Vault. The Vault Zone D jackpot is all 5-dot.
- Closes: REQ-TILE-018, REQ-RELIC-006.
- Files: `src/core/ChunkAssembler.gd`, `src/core/ChunkLibrary.gd`, `tests/unit/core/test_chunk_assembler.gd`.
- Tests (optional; recommended for core logic): `tests/unit/core/test_chunk_assembler.gd::test_req_tile_018_signature_hazard_counts_per_stratum`, `tests/unit/core/test_chunk_assembler.gd::test_req_relic_006_vault_jackpot_is_five_dot`.
- Acceptance: `bash scripts/gates.sh g1 M2` exits 0.
- Evidence: `tests.txt`.
- MCP: none (core only).
- Risk: hazard counts make some seeds unplayable. Action: generate 300 seeds per stratum in a test and check that each trench has a legal walk to the bottom. Record any new placement rule in BUILD_NOTES as a ruling.

#### S2-04 What carries between strata

- Goal: A new stratum builds a new trench. Lost Loot, tools and Power Cells reset. Lasting upgrades carry.
- Closes: REQ-LOOP-012, REQ-BELT-009, REQ-TOOL-003, REQ-RUN-003.
- Files: `src/core/RunLoop.gd`, `src/core/RunState.gd`, `proposed:src/core/ToolHand.gd` (S1-02 name), `src/core/ConveyorState.gd`, `tests/unit/core/test_run_loop.gd`, `tests/unit/core/test_gadget_hand.gd`.
- Tests (optional; recommended for core logic): `tests/unit/core/test_run_loop.gd::test_req_loop_012_new_stratum_has_no_lost_loot`, `tests/unit/core/test_run_loop.gd::test_req_belt_009_power_cells_reset_at_new_stratum`, `tests/unit/core/test_gadget_hand.gd::test_req_tool_003_hand_clears_at_stratum_end`, `tests/unit/core/test_run_loop.gd::test_req_run_003_lasting_upgrades_carry_to_next_stratum`.
- Acceptance: `bash scripts/gates.sh g1 M2` exits 0.
- Evidence: `tests.txt`.
- MCP: none (core only).
- Risk: low.

#### S2-05 Run end

- Goal: A lost stratum ends the run with no retry. Winning stratum 5 wins the run.
- Closes: REQ-LOOP-015, REQ-RUN-004, REQ-RUN-006.
- Files: `src/core/RunLoop.gd`, `proposed:src/session/RunFlow.gd`, `src/ui/presenters/ResultModel.gd`, `tests/unit/core/test_run_loop.gd`, `tests/unit/ui/test_result_model.gd`.
- Tests (optional; recommended for core logic): `tests/unit/core/test_run_loop.gd::test_req_loop_015_lost_last_dive_ends_the_run`, `tests/unit/core/test_run_loop.gd::test_req_run_006_winning_stratum_five_wins_the_run`. Suggested for the presenter: `tests/unit/ui/test_result_model.gd::test_req_run_004_lost_stratum_ends_run_without_retry`. Replace the old tests `test_running_out_of_dives_below_the_quota_loses_the_level` and `test_a_lost_free_level_offers_retry_and_new_level`.
- Acceptance: `bash scripts/gates.sh g1 M2` exits 0.
- Evidence: `tests.txt`.
- MCP: none.
- Risk: the legacy result screen offers retry. Action: S2-11 removes that button.

#### S2-06 Codex entries and starter tools

- Goal: The Codex holds 20 lore entries. Relic and stratum entries unlock. Three starter tools are unlocked on a fresh profile.
- Closes: REQ-CODEX-001, REQ-CODEX-002, REQ-CODEX-003, REQ-CODEX-008.
- Files: `proposed:src/core/Codex.gd`, `proposed:src/core/ToolUnlocks.gd`, `proposed:src/core/ScrapTray.gd` (takes the unlock list), `proposed:src/core/ToolDeck.gd` (S1-02 name; Salvage II draw uses the unlock list), `proposed:tests/unit/core/test_codex.gd`, `proposed:tests/unit/core/test_tool_unlocks.gd`, `tests/unit/core/test_gadget_hand.gd`.
- Tests (optional; recommended for core logic): `proposed:tests/unit/core/test_codex.gd::test_req_codex_001_codex_has_twenty_lore_entries`, `test_req_codex_002_relic_entry_unlocks_on_first_bench`, `test_req_codex_003_stratum_entry_unlocks_on_first_dive`, `proposed:tests/unit/core/test_tool_unlocks.gd::test_req_codex_008_fresh_profile_unlocks_three_starter_tools`. Also the missing clause of the Salvage II draw from M0: `tests/unit/core/test_gadget_hand.gd::test_req_tool_006_salvage_draw_offers_unlocked_tool`.
- Acceptance: `bash scripts/gates.sh g1 M2` exits 0.
- Evidence: `tests.txt`.
- MCP: none (core only).
- Risk: lore text is not written. Action: use the GDD section 5.4 flavor lines and section 5.9 story beats. They are the lore.

#### S2-07 Save store and run save

- Goal: JSON run save with atomic write, the five save points, restore of the dive start, and delete at Run End.
- Closes: REQ-SAVE-001, REQ-SAVE-002, REQ-SAVE-003; R-10.
- Files: `proposed:src/save/SaveStore.gd`, `proposed:src/save/RunSave.gd`, `proposed:src/session/RunSession.gd`, `proposed:tests/unit/core/test_run_save.gd`.
- Tests (optional; recommended for core logic): `proposed:tests/unit/core/test_run_save.gd::test_req_save_001_autosave_at_each_save_point`, `test_req_save_002_continue_restores_dive_start`, `test_req_save_003_run_save_deleted_at_run_end`.
- Acceptance: a restored dive start has the same trench, seed and RNG state. `bash scripts/gates.sh g1 M2` exits 0.
- Evidence: `tests.txt`, `run-save.txt` (a sample `run.json` from a demo run, no personal data).
- MCP: none for the code. Verify the `DirAccess.rename_absolute` behaviour in the 4.7 docs and record the answer in BUILD_NOTES.
- Risk: rename over an existing file differs on Web. Action: M7 checks it in the Web build (S7-07).

#### S2-08 Profile save

- Goal: A separate profile save holds the Codex, unlocks, picks, flags and settings. A broken save does not load.
- Closes: REQ-SAVE-004, REQ-SAVE-005, REQ-CODEX-004.
- Files: `proposed:src/save/ProfileSave.gd`, `proposed:src/save/ProfileData.gd` (all fields of ARCHITECTURE.md section 3h, including `relic_types_carry` and `first_clear` for S2-09), `src/ui/presenters/TutorialProgress.gd` (read the old flag once), `proposed:tests/unit/core/test_profile_save.gd`, `proposed:tests/unit/core/test_codex.gd`.
- Tests (optional; recommended for core logic): `proposed:tests/unit/core/test_profile_save.gd::test_req_save_004_profile_survives_restart_roundtrip`, `test_req_save_005_broken_save_shows_error_state`, `proposed:tests/unit/core/test_codex.gd::test_req_codex_004_codex_persists_across_runs`.
- Acceptance: a corrupt file is renamed to `<name>.json.corrupt` and is not loaded. `bash scripts/gates.sh g1 M2` exits 0.
- Evidence: `tests.txt`.
- MCP: none.
- Risk: JSON numbers come back as `float`. Action: the schema classes cast each field.

#### S2-09 Archive Picks and the climate sequence

- Goal: Archive Picks come from new relic types and first clears. A pick unlocks a tool for the next run. A Vault win with all three 5-dot relics found sets the climate flag.
- Closes: REQ-CODEX-005, REQ-CODEX-006, REQ-CODEX-007.
- Files: `proposed:src/core/ArchivePicks.gd`, `proposed:src/core/ToolUnlocks.gd`, `proposed:src/ui/presenters/RunEndModel.gd`, `proposed:tests/unit/core/test_archive_picks.gd`, `proposed:tests/unit/ui/test_run_end.gd`.
- Tests (optional; recommended for core logic): `proposed:tests/unit/core/test_archive_picks.gd::test_req_codex_006_archive_picks_from_types_clears`, `test_req_codex_007_pick_unlocks_tool_next_run`. Suggested for the presenter: `proposed:tests/unit/ui/test_run_end.gd::test_req_codex_005_vault_win_plays_climate_sequence` (in M2 it checks the model flag; M3 shows the sequence).
- Acceptance: the pick total over a full profile is 9 (7 from types, 1 per first clear of strata 3 and 5). `bash scripts/gates.sh g1 M2` exits 0.
- Evidence: `tests.txt`.
- MCP: none (core only).
- Risk: the odd relic type carry-over is easy to drop. Action: store it as `relic_types_carry` in the profile (S2-08 adds the field).

#### S2-10 Training entry and isolation

- Goal: Lesson 1 runs on first launch only. Lessons 2-4 start from Training. Training finds do not touch the Codex or picks.
- Closes: REQ-RUN-007, REQ-RUN-008.
- Files: `src/ui/presenters/LaunchOptions.gd`, `src/ui/presenters/TutorialProgress.gd`, `src/core/TutorialCampaign.gd`, `tests/unit/ui/test_launch_options.gd`, `tests/unit/ui/test_tutorial_progress.gd`.
- Tests (optional; recommended for core logic): `tests/unit/ui/test_launch_options.gd::test_req_run_007_first_launch_opens_lesson_one_then_title`, `tests/unit/ui/test_tutorial_progress.gd::test_req_run_008_training_does_not_touch_the_codex`. Replace the old test `test_completed_progress_with_no_flags_starts_a_normal_level`.
- Acceptance: `bash scripts/gates.sh g1 M2` exits 0.
- Evidence: `tests.txt`.
- MCP: none.
- Risk: the Title screen does not exist before M3. Action: in M2, "open the Title" starts a new run in the legacy shell. M3 changes the target to the Title screen.

#### S2-11 Legacy shell plays a run (demo bridge)

- Goal: The legacy shell drives `RunSession`, so the owner can play 5 strata before M3.
- Closes: none.
- Files: `src/ui/Main.gd`, `src/ui/ResultScreen.gd`, `src/ui/IntermissionScreen.gd`, `src/ui/presenters/ResultModel.gd`, `src/ui/presenters/HudModel.gd`, `tests/unit/ui/test_scenes_smoke.gd`.
- Tests (optional; recommended for core logic): none required (legacy UI; M5 deletes it). The existing smoke tests must stay green.
- Acceptance: `bash scripts/gates.sh g1 M2` exits 0. A `--demo --seed=7` run reaches Run End with no error in `editor_get_console`.
- Evidence: `dive-stratum.png` (MCP runtime screenshot that shows the stratum name), `sweep.txt` (the informational sweep output), `mcp-audit.txt`.
- MCP: `game_start` with `--demo --seed=7`, runtime screenshot, `editor_get_console`.
- Risk: work on code that M5 deletes. Action: keep it to the smallest change that shows stratum, quota and run end.

### M2 gate checklist

- [ ] G0: `bash scripts/gates.sh g0 M2` exits 0.
- [ ] G1: `bash scripts/gates.sh g1 M2` exits 0 after each slice.
- [ ] G2: `bash scripts/gates.sh g2 M2` exits 0. The sweep lines are informational.
- [ ] G3: the owner plays the demo and replies `continue`.

**Evidence list.** `docs/evidence/M2/tests.txt`, `docs/evidence/M2/mcp-audit.txt`, `docs/evidence/M2/sweep.txt`, `docs/evidence/M2/run-save.txt`, `docs/evidence/M2/dive-stratum.png`, `docs/evidence/M2/g2.txt`.

**DEMO GATE.** After G2 passes, the builder writes `docs/demo/M2.md` from the [DEMO.md](DEMO.md) template and STOPS until the owner replies `continue`.

Demo script (a 5-stratum run in the legacy shell):

- Open `src/ui/Main.tscn`. Set Main Run Args to `--seed=7 --no-tutorial`. Press F6.
- Expected: the HUD shows "Shallows", 3 dives and quota 27.
- Win stratum 1 (or lose it). Expected on a win: the result shows the next stratum "Streets", depth 14, 3 dives, quota 32. Expected on a loss: the run ends. No retry button shows.
- In Streets, look for a Silt Cloud tile. Expected: Sonar does not read a relic inside it.
- Stop the game during a dive. Select Project > Open User Data Folder. Expected: `run.json` and `profile.json` exist.
- Press F6 again with `--seed=7 --no-tutorial`. Expected: the old run is not lost (`run.json` stays). Continue from the Title comes in M3.
- Set Main Run Args to `--demo --seed=7`. Press F6. Expected: the bot plays until Run End with no error in the Debugger.
- Not done yet: Title, Codex and Run End screens (M3). Archive Picks have no screen until M3.

## M3 Data layer and one shell

**Goal.** Content tables become `Resource` files that core reads as plain objects. One 1280x720 shell holds the 8 screens as scenes, with InputMap keys and three thin autoloads.

**Read.** GDD sections 5 (all tables), 7.1, 7.3, 7.4 and 9. ARCHITECTURE sections 3a to 3e, 3k, 3l, 4 and the backlog rows R-12 to R-22 of section 5.

**Inputs needed from the owner.** The editor is open with the MCP Toolkit "listening" for the whole milestone. This milestone makes many `.tscn` and `.tres` files.

**REQ coverage (4).** REQ-RELIC-001, REQ-UI-001, REQ-UI-002, REQ-UI-012.

**Backlog.** R-12, R-13, R-14, R-15, R-16, R-17, R-18, R-19, R-20, R-21, R-22.

Rules for M3:

- From M3, `bash scripts/arch_lint.sh M3` runs in G0 (when present). It checks the outcome of MCP scene authoring: named nodes exist, no screen builds nodes in code, each changed `.tscn` or `.tres` has a BUILD_NOTES line.
- Make every `.tscn`, `.tres` and `project.godot` change through the MCP (ARCHITECTURE.md section 3l). A hand-written file is a fallback. Log it under "Hand-written fallback" in BUILD_NOTES with the reason.
- Save each scene with `editor_save_scene`. Reopen it with `scene_open` to confirm. Take a runtime screenshot of each new screen.
- Screens show today's look. M4 adds the art and M5 replaces the painters.

### Slices

#### S3-01 Resource classes and the loader

- Goal: Add the `Resource` classes of ARCHITECTURE.md section 3b, `ContentLoader`, `GameContent` and the first tables (cards, tiers, start values).
- Closes: none (the data backlog row closes in S3-03).
- Files: `proposed:src/data/CardDef.gd`, `proposed:src/data/ToolDef.gd`, `proposed:src/data/RelicDef.gd`, `proposed:src/data/TierDef.gd`, `proposed:src/data/TileDef.gd`, `proposed:src/data/ChunkDef.gd`, `proposed:src/data/ZoneOdds.gd`, `proposed:src/data/StratumDef.gd`, `proposed:src/data/StartValues.gd`, `proposed:src/data/SfxDef.gd`, `proposed:src/data/ContentCatalog.gd`, `proposed:src/data/ContentLoader.gd`, `proposed:src/core/content/GameContent.gd`, `proposed:assets/data/catalog.tres`, `proposed:assets/data/cards/`, `proposed:assets/data/tiers.tres`, `proposed:assets/data/start_values.tres`, `proposed:tests/support/content_factory.gd`, `proposed:tests/unit/data/test_content_loader.gd`.
- Tests (optional; recommended for core logic): `proposed:tests/unit/data/test_content_loader.gd` (every file loads; a broken file is a load error; values match GDD sections 5.1, 5.3 and 5.11).
- Acceptance: core gets `GameContent` in its constructor and never calls `load()`. `bash scripts/gates.sh g1 M3` exits 0.
- Evidence: `tests.txt`.
- MCP: `folder_create` for `src/data` and `assets/data`. Resource tools (from `discover_tools`) for each `.tres`.
- Risk: typed dictionaries in 4.7. Action: verify in the 4.7 docs before use. Else use a plain `Dictionary` with a typed getter.

#### S3-02 Tools and relics as data

- Goal: 12 tool files and 15 relic files. Tool and card IDs become `StringName`.
- Closes: REQ-RELIC-001; R-18.
- Files: `proposed:assets/data/tools/` (12 files), `proposed:assets/data/relics/` (15 files), `proposed:src/core/Tools.gd` (S1-02 name) and `src/core/ConveyorState.gd`, `proposed:src/core/RelicTable.gd` (deleted after the move), `proposed:tests/unit/core/test_relic_data.gd`.
- Tests (optional; recommended for core logic): `proposed:tests/unit/core/test_relic_data.gd::test_req_relic_001_fifteen_relics_three_per_tier`. The loader checks that each of the 12 tools is an affinity (GDD 5.4 coverage rule).
- Acceptance: no `String` tool or card ID constant is left in `src/core`. `bash scripts/gates.sh g1 M3` exits 0.
- Evidence: `tests.txt`.
- MCP: resource tools for each `.tres`. `editor_get_console` after the first load.
- Risk: a large change in core. Action: one table per commit. Run the suite after each.

#### S3-03 Tiles, chunks, zone odds and strata as data

- Goal: Move the other GDD section 5 tables to `.tres` files, including the stratum table of M2.
- Closes: R-17.
- Files: `proposed:assets/data/tiles/` (12), `proposed:assets/data/chunks/` (12), `proposed:assets/data/zone_odds.tres`, `proposed:assets/data/strata/` (5), `src/core/ChunkLibrary.gd`, `src/core/Treasure.gd`, `proposed:src/core/StratumTable.gd` (deleted after the move), `proposed:tests/unit/data/test_content_tables.gd`.
- Tests (optional; recommended for core logic): `proposed:tests/unit/data/test_content_tables.gd` (one test per table; odds rows sum to 1.0).
- Acceptance: `grep -n 'POINT_RANGES' src/core` gives 0 lines. `bash scripts/gates.sh g1 M3` exits 0.
- Evidence: `tests.txt`.
- MCP: resource tools. Do not renumber tileset atlas IDs (`src/ui/presenters/TrenchTileset.gd`).
- Risk: chunk text moves into `ChunkDef.parts`. Action: keep the text format of `ChunkTemplate` unchanged.

#### S3-04 Move LevelData and BackdropLayer to the data layer

- Goal: The two `Resource` scripts in presenters move to `src/data`.
- Closes: R-19.
- Files: `src/ui/presenters/LevelData.gd`, `src/ui/presenters/BackdropLayer.gd` (both move to `proposed:src/data/`), `assets/levels/lesson_1.tres`, `assets/levels/sample_level.tres`, `tests/unit/ui/test_level_authoring.gd`.
- Tests (optional; recommended for core logic): none new. `tests/unit/ui/test_level_authoring.gd` stays green.
- Acceptance: both `.tres` files load. `bash scripts/gates.sh g1 M3` exits 0.
- Evidence: `tests.txt`.
- MCP: move with the editor or the MCP so the `uid` stays. Reopen `assets/levels/lesson_1.tscn` with `scene_open` and check `editor_get_console`.
- Risk: a broken `.tres` reference. Action: check the `uid` of each moved script before the commit.

#### S3-05 Autoload hosts and screen IDs

- Goal: Add the `Profile`, `Audio` and `Run` autoloads as thin hosts. Use the 8 `StringName` screen IDs.
- Closes: R-13, R-14.
- Files: `proposed:src/save/ProfileHost.gd`, `proposed:src/audio/AudioHost.gd`, `proposed:src/audio/AudioDirector.gd`, `proposed:src/session/RunHost.gd`, `proposed:src/session/RunFlow.gd`, `project.godot` (`[autoload]`), `proposed:tests/unit/test_layers.gd`.
- Tests (optional; recommended for core logic): layer test rules of ARCHITECTURE.md section 3c (autoload names only in `Shell.gd`; no `get_node`, `get_tree().root` or `$` in the hosts).
- Acceptance: `bash scripts/gates.sh g1 M3` exits 0.
- Evidence: `tests.txt`.
- MCP: autoload tools, in the order `Profile`, `Audio`, `Run`.
- Risk: global state leaks between tests. Action: tests use the `RefCounted` objects, not the autoload nodes.

#### S3-06 InputMap and key remap

- Goal: Every key of ARCHITECTURE.md section 3e is an InputMap action. Settings can remap it. The map is saved in the profile.
- Closes: REQ-UI-012; R-16.
- Files: `project.godot` (`[input]`), `proposed:src/save/ProfileSave.gd`, `proposed:src/save/ProfileHost.gd`, `proposed:tests/unit/ui/test_input_map.gd`, `proposed:tests/unit/test_layers.gd` (raw key grep).
- Tests (optional; recommended for core logic): `proposed:tests/unit/ui/test_input_map.gd::test_req_ui_012_remapped_key_survives_restart` (save logic, so recommended).
- Acceptance: `grep -rn 'InputEventKey\|KEY_' src/ui` finds lines only in `SettingsScreen.gd`. `bash scripts/gates.sh g1 M3` exits 0.
- Evidence: `tests.txt`.
- MCP: input map tools for each action.
- Risk: the exact event fields for the profile. Action: verify in the 4.7 docs before use. Record the answer in BUILD_NOTES.

#### S3-07 The shell scene and the boot switch

- Goal: `Shell.tscn` is the only main scene at 1280x720 with backdrop, play column, side meters and conveyor strip.
- Closes: REQ-UI-002; R-12, R-15.
- Files: `proposed:src/ui/screens/Shell.tscn`, `proposed:src/ui/screens/Shell.gd`, `project.godot` (`run/main_scene`), `src/ui/tutorial/TutorialLesson1.gd` (no scene change to `Main.tscn`), `src/ui/tutorial/AbyssBackdrop.tscn`, `tests/unit/ui/test_ui_metrics.gd`.
- Tests (optional; recommended for core logic): none required. Suggested: `proposed:tests/unit/ui/test_shell_layout.gd::test_req_ui_002_shell_has_four_areas_at_1280x720`. This file stays after M5 (`tests/unit/ui/test_ui_metrics.gd` goes with `UiMetrics` in S5-06).
- Shell reads `LaunchOptions` (`src/ui/presenters/LaunchOptions.gd`): `--seed=N` starts a new run with that seed, `--demo` starts `DemoDriver`, `--shots=<dir>` takes screenshots. Later demos use these arguments with F5.
- Acceptance: F5 opens `Shell.tscn`. The boot path never reaches `src/ui/Main.tscn`. F5 with `--seed=7` starts a run with seed 7. `bash scripts/gates.sh g1 M3` exits 0.
- Evidence: `screen-dive.png` (first version; replaced in S3-09).
- MCP: `scene_open`, node tools in batch mode, `editor_save_scene`; `project_set_setting` for `application/run/main_scene`; `game_start` and the runtime screenshot.
- Risk: the boot path changes (high). Action: keep `TutorialLesson1` parts as Dive screen components. Confirm with a playtest before the commit.

#### S3-08 Menu screens: Title, Codex, Settings, Pause

- Goal: Four screen scenes with the named nodes and signals of ARCHITECTURE.md section 3d, each with a keyboard focus path.
- Closes: none (the screen count closes in S3-10).
- Files: `proposed:src/ui/screens/TitleScreen.tscn`, `proposed:src/ui/screens/TitleScreen.gd`, `proposed:src/ui/screens/CodexScreen.tscn`, `proposed:src/ui/screens/CodexScreen.gd`, `proposed:src/ui/screens/SettingsScreen.tscn`, `proposed:src/ui/screens/SettingsScreen.gd`, `proposed:src/ui/screens/PauseScreen.tscn`, `proposed:src/ui/screens/PauseScreen.gd`, `proposed:src/ui/presenters/TitleModel.gd`, `proposed:src/ui/presenters/CodexModel.gd`, `proposed:src/ui/presenters/SettingsModel.gd`, `proposed:src/ui/presenters/PauseModel.gd`.
- Tests (optional; recommended for core logic): none required (scenes). Evidence is the runtime screenshot.
- Acceptance: each scene opens with `scene_open` and has its named nodes. `bash scripts/gates.sh g1 M3` exits 0 (arch_lint included).
- Evidence: `screen-title.png`, `screen-codex.png`, `screen-settings.png`, `screen-pause.png`.
- MCP: scene and node tools for every node; `editor_save_scene`; reopen; `game_start` and the runtime screenshot of each screen.
- Risk: a screen builds nodes in code. Action: arch_lint fails on `.new()` in screens. Use `PackedScene.instantiate()` for repeated parts.

#### S3-09 Dive screen and Training lesson 1

- Goal: The Dive screen as a scene, built from the existing tutorial components. Training lesson 1 runs in it with `CoachOverlay`.
- Closes: none (the screen count closes in S3-10).
- Files: `proposed:src/ui/screens/DiveScreen.tscn`, `proposed:src/ui/screens/DiveScreen.gd`, `src/ui/tutorial/PlayColumn.tscn`, `src/ui/tutorial/ConveyorStrip.tscn`, `src/ui/tutorial/SideMeters.tscn`, `src/ui/tutorial/CoachOverlay.tscn`, `src/ui/tutorial/TutorialLesson1.gd`, `proposed:src/ui/presenters/DiveModel.gd`.
- Tests (optional; recommended for core logic): none required (scenes). Keep `tests/unit/ui/test_tutorial_lesson1_scene.gd` green, or port it to the Dive screen in the same commit.
- Acceptance: Title > New Run opens the Dive screen. Keys 1-5, Up/Down, Enter, Esc, F, B, G and Tab work. First launch runs lesson 1 in the Dive screen. `bash scripts/gates.sh g1 M3` exits 0.
- Evidence: `screen-dive.png`.
- MCP: scene and node tools; instance the existing tutorial scenes as components; `game_start`, simulated input and a runtime screenshot.
- Risk: `TutorialLesson1` reaches into children by long paths. Action: the Dive screen passes a `DiveModel` down and listens to signals. Remove the long paths in this slice.

#### S3-10 Bench, Stratum Result and Run End screens

- Goal: The other three play screens as scenes. All 8 screens open from the shell.
- Closes: REQ-UI-001; R-22.
- Files: `proposed:src/ui/screens/BenchScreen.tscn`, `proposed:src/ui/screens/BenchScreen.gd`, `proposed:src/ui/screens/StratumResultScreen.tscn`, `proposed:src/ui/screens/StratumResultScreen.gd`, `proposed:src/ui/screens/RunEndScreen.tscn`, `proposed:src/ui/screens/RunEndScreen.gd`, `proposed:src/ui/presenters/BenchModel.gd`, `proposed:src/ui/presenters/StratumResultModel.gd`, `proposed:src/ui/presenters/RunEndModel.gd`.
- Tests (optional; recommended for core logic): none required. Suggested: `tests/unit/ui/test_scenes_smoke.gd::test_req_ui_001_all_eight_screens_open`.
- Acceptance: Title > New Run > Dive > Sorting Bench > Stratum Result > Run End > Title works with mouse and keys. `bash scripts/gates.sh g1 M3` exits 0.
- Evidence: `screen-bench.png`, `screen-stratum_result.png`, `screen-run_end.png`.
- MCP: scene and node tools; `game_start`, simulated input and runtime screenshots.
- Risk: the climate sequence of the Run End (Vault win) is hard to reach in a playtest. Action: force the model flag with `runtime_set_property` for the screenshot.

#### S3-11 Retire the Stratum Brief and the legacy smoke tests

- Goal: Delete the Stratum Brief. Scene smoke tests use the new screens, not `Main.tscn`.
- Closes: R-20, R-21.
- Files: `src/ui/BriefOverlay.gd`, `src/ui/presenters/LevelBrief.gd`, `tests/unit/ui/test_level_brief.gd` (all deleted), `proposed:src/session/RunSession.gd`, `tests/unit/ui/test_scenes_smoke.gd`, `proposed:tests/unit/ui/scenes/`.
- Tests (optional; recommended for core logic): none required. Tests of deleted UI go with that UI.
- Acceptance: `grep -rn 'Main.tscn' tests` gives 0 lines. `bash scripts/gates.sh g2 M3` exits 0.
- Evidence: `tests.txt`, `mcp-audit.txt`.
- MCP: `editor_get_console` after the delete (no missing-script errors).
- Risk: a smoke test still needs the legacy shell. Action: delete that test only with the UI that it tests (owner policy). Record the deleted test names in BUILD_NOTES.

### M3 gate checklist

- [ ] G0: `bash scripts/gates.sh g0 M3` exits 0 (arch_lint runs from M3).
- [ ] G1: `bash scripts/gates.sh g1 M3` exits 0 after each slice.
- [ ] Take the 8 runtime screenshots `docs/evidence/M3/screen-<id>.png` (section 1.7).
- [ ] G2: `bash scripts/gates.sh g2 M3` exits 0. The sweep lines are informational.
- [ ] G3: the owner plays the demo and replies `continue`.

**Evidence list.** `docs/evidence/M3/tests.txt`, `docs/evidence/M3/mcp-audit.txt`, `docs/evidence/M3/screen-title.png`, `docs/evidence/M3/screen-dive.png`, `docs/evidence/M3/screen-bench.png`, `docs/evidence/M3/screen-stratum_result.png`, `docs/evidence/M3/screen-run_end.png`, `docs/evidence/M3/screen-codex.png`, `docs/evidence/M3/screen-settings.png`, `docs/evidence/M3/screen-pause.png`, `docs/evidence/M3/g2.txt`.

**DEMO GATE.** After G2 passes, the builder writes `docs/demo/M3.md` from the [DEMO.md](DEMO.md) template and STOPS until the owner replies `continue`.

Demo script (one shell, 8 screens):

- Do the reset step of [DEMO.md](DEMO.md) section 2.1 (a fresh profile).
- Press F5. Expected: Training lesson 1 opens in the 1280x720 shell (first launch). Select SKIP. Expected: the Title opens. Continue is disabled and says "No run saved".
- Use only Up, Down and Enter on the Title. Expected: focus moves and New Run starts a dive.
- In the dive, press 1-5, Up/Down, Enter, Esc, F, B, G and Tab. Expected: each key does the action of GDD section 7.4. Esc with no selection opens Pause.
- In Pause, open Settings. Remap `flush` to another key. Back, Resume. Expected: the new key flushes.
- Quit to Title. Expected: Continue is enabled. Select Continue. Expected: the dive restarts from its start.
- Surface with relics. Expected: the Sorting Bench screen opens. Archive All and Confirm. Expected: Stratum Result or the next dive.
- Lose a stratum (dive deep and black out on the last dive). Expected: Stratum Result, then Run End with the seed and the Archive Picks area.
- From the Title, open Codex. Expected: the grid of 20 entries; found relics show, others are silhouettes.
- Stop the game. Expected: no error in the Debugger > Errors tab.
- Not done yet: the art is the old look (M4). Painters still draw some parts (M5).

## M4 Art foundation

**Goal.** Lock the 16-colour palette and enforce it on every PNG with the art scripts. Import the pack art first. Add the Theme, the pixel settings, the local art kit, the 4 Sprite Fusion anchors, and then (after the owner sets the cap) the ledges, tool art, relics, backdrops, props, character poses and the submarine. The look is [ART_BIBLE.md](ART_BIBLE.md). The source of each sprite is [ASSET_REGISTRY.md](ASSET_REGISTRY.md).

**Read.** GDD sections 5.2, 5.9, 7.5, 8.1 and 8.2. ARCHITECTURE sections 3b (`TileDef`, `ToolDef`, `RelicDef`, `StratumDef`), 3f, 3j, the `UiKit` and `ChromeStyle` rows of 3g and the backlog rows R-23 to R-25 of section 5. [ART_BIBLE.md](ART_BIBLE.md), [ASSET_REGISTRY.md](ASSET_REGISTRY.md), [ASSETS.md](ASSETS.md) and the art prompt [prompts/20-art.md](prompts/20-art.md).

**Inputs needed from the owner** (see [SETUP.md](SETUP.md)):

- The Sprite Fusion MCP is connected and signed in (browser sign-in, no API key; [SETUP.md](SETUP.md) section 4). The builder can list its tools. Slices S4-01 to S4-05 need no Sprite Fusion.
- The owner approves the 4 anchors on `docs/evidence/M4/board.png` and sets the credit cap in [ASSETS.md](ASSETS.md) section 5.5 after slice S4-06. The builder stops after S4-06 (stop rule 3) until both are done.
- The ansimuz packs are in `assets/sprites/` (they are there today; ASSET_REGISTRY section 1).

**Budget.** Sprite Fusion credit cap: the value in [ASSETS.md](ASSETS.md) section 5.5 (the owner sets it after the 4 anchors of S4-06). Rule: stop at the credit cap. Only the anchor batch of S4-06 runs before the cap is set. Sprite Fusion makes only the rows marked `SF` in ASSET_REGISTRY. Slices S4-07 to S4-10 follow the spend order of [ART_BIBLE.md](ART_BIBLE.md) section 14. Log every request in [SPRITE_FUSION_LEDGER.md](SPRITE_FUSION_LEDGER.md), also a rejected one. Follow [ASSETS.md](ASSETS.md) and the art prompt `docs/prompts/20-art.md`.

**REQ coverage (6).** REQ-UI-014, REQ-ART-001, REQ-ART-002, REQ-ART-003, REQ-ART-004, REQ-ART-005. (REQ-ART-007 gets its ledge art in S4-07. M5 closes it with the layout.)

**Backlog.** R-23, R-24, R-25.

### Slices

#### S4-01 Palette and the art scripts

- Goal: The 16 colours of ART_BIBLE section 2.1 are the only colours in any PNG. The art scripts of ASSETS.md section 3 exist (`python3 -I`, standard library only). `palette_lock.py` fails on one off-palette pixel and on a pixel with partial alpha. `Palette.gd` holds the same 16 colours, read from the same table.
- Closes: REQ-ART-002.
- Files: `proposed:scripts/art/png_io.py`, `proposed:scripts/art/palette_lock.py`, `proposed:scripts/art/palette_remap.py`, `proposed:scripts/art/recolour.py`, `proposed:scripts/art/ramp_swap.py`, `proposed:scripts/art/art_audit.py`, `proposed:scripts/art/value_check.py`, `proposed:src/ui/theme/Palette.gd` (16 colours), `proposed:tests/fixtures/off_palette.png`, `proposed:tests/unit/ui/test_art_assets.gd`, `docs/BUILD_NOTES.md`.
- Tests (optional; recommended for core logic): suggested `proposed:tests/unit/ui/test_art_assets.gd::test_req_art_002_palette_lock_rejects_off_palette_pixel_and_partial_alpha`. The palette-lock command is the required check.
- Acceptance: `python3 -I scripts/art/palette_lock.py tests/fixtures` exits 1 and names the pixel. `python3 -I scripts/art/palette_lock.py assets/sprites` gives the list of pack files that still need a remap (they are not in the game yet). `bash scripts/gates.sh g1 M4` exits 0.
- Evidence: `palette-lock.txt` (the command output for the fixture and for all sprites).
- MCP: none. The scripts run from the shell.
- Risk: the scripts and `Palette.gd` drift apart. Action: both read the hex values from the table of ART_BIBLE section 2.1. There is no other palette list.

#### S4-02 Import the pack art

- Goal: The pack art that the game uses is in the folders of ASSETS.md section 2, on the palette: character frames (`recolour` with the map of ART_BIBLE section 5.1), FX, fish, rock pieces and walls, and the backdrop layers (`ramp` swap), per ASSET_REGISTRY sections 3, 4 (walls) and 5 (layers). A board scene shows them at 1:1.
- Closes: REQ-ART-001 (part; closed in S4-04), REQ-ART-004 (part; closed in S4-10).
- Files: `proposed:assets/sprites/characters/`, `proposed:assets/sprites/fx/`, `proposed:assets/sprites/fish/`, `proposed:assets/sprites/walls/`, `proposed:assets/sprites/backdrops/`, `proposed:scripts/art/` (a `compose` step, if one is needed), `proposed:tests/art/ArtBoard.tscn`, `docs/ASSET_REGISTRY.md` (section 11 rows only), `docs/BUILD_NOTES.md`.
- Tests (optional; recommended for core logic): none. `palette_lock.py` and `art_audit.py` are the checks.
- Acceptance: `python3 -I scripts/art/palette_lock.py assets/sprites` and `python3 -I scripts/art/art_audit.py` pass on the new folders. Each new PNG has a row in ASSET_REGISTRY section 11. `bash scripts/gates.sh g1 M4` exits 0.
- Evidence: the first `board.png` (a runtime screenshot of `ArtBoard.tscn` at 1280x720), `palette-lock.txt` (updated).
- MCP: Godot MCP to import the files and read `editor_get_console`; scene tools for `ArtBoard.tscn`; runtime screenshot.
- Risk: a pack file does not fit its row. Action: look at each file before use (prompt 20-art step A). Record a ruling and move the row to `SF` if it fails.

#### S4-03 Theme, palette tokens and fonts

- Goal: One `main_theme.tres` with the type variations of ARCHITECTURE.md section 3f. Colours come from `Palette.gd` (the 16 colours). One text-pair list meets WCAG AA. The pair list is ART_BIBLE section 2.4.
- Closes: REQ-UI-014; R-23, R-24.
- Files: `proposed:src/ui/theme/main_theme.tres`, `proposed:src/ui/theme/Palette.gd`, `proposed:src/ui/theme/number_font.tres`, `src/ui/draw/UiKit.gd` (becomes a thin wrapper, deleted in M5), `src/ui/tutorial/chrome/ChromeStyle.gd`, `src/ui/tutorial/CoachOverlay.tscn`, `project.godot` (`gui/theme/custom`), `tests/unit/ui/test_ui_kit.gd`.
- Tests (optional; recommended for core logic): keep `tests/unit/ui/test_ui_kit.gd` green. Suggested: `tests/unit/ui/test_ui_kit.gd::test_req_ui_014_one_pair_list_meets_wcag_aa`.
- Acceptance: `grep -rn 'add_theme_.*_override' src/ui/screens src/ui/components` gives 0 lines (both folders exist from M3). `bash scripts/gates.sh g1 M4` exits 0.
- Evidence: `screen-title.png` and `screen-dive.png` with the theme.
- MCP: resource tools for the theme; `project_set_setting` for the project theme (verify the setting name in the 4.7 docs before use).
- Risk: a pair fails the contrast test. Action: use a pair of ART_BIBLE section 2.4. Do not change the test. Do not add a colour (only the owner changes the palette).

#### S4-04 Pixel settings and native size

- Goal: Integer scale and pixel snap. Every sprite draws at its native size and scale 1. The M3 shell scales the 256x192 fantasy layers about 5x (`STRETCH_SCALE` in `AbyssBackdrop.gd`). Replace that with the native, tiled, ramp-swapped layers of S4-02.
- Closes: REQ-ART-001; R-25.
- Files: `project.godot` (`window/stretch/scale_mode`, `rendering/2d/snap/snap_2d_transforms_to_pixel`, `rendering/2d/snap/snap_2d_vertices_to_pixel`), `src/ui/tutorial/PlayColumn.tscn`, `src/ui/tutorial/SubmarineArt.gd`, `src/ui/tutorial/AbyssBackdrop.gd`, `src/ui/tutorial/AbyssBackdrop.tscn`, `proposed:tests/unit/ui/test_art_assets.gd`.
- Tests (optional; recommended for core logic): suggested `proposed:tests/unit/ui/test_art_assets.gd::test_req_art_001_sprite_native_size_and_scale`.
- Acceptance: a runtime screenshot at 1280x720 shows crisp pixels. No sprite node has a scale other than 1. No backdrop layer uses `STRETCH_SCALE`. `bash scripts/gates.sh g1 M4` exits 0.
- Evidence: `screen-dive.png` (updated).
- MCP: `project_set_setting` for each setting (verify each name in the 4.7 docs before use); `node_get_property` to read each sprite scale.
- Risk: the stretch aspect decision (ARCHITECTURE.md open question 2). Action: keep `expand`. A tiled layer must join at its edges (ART_BIBLE section 3).

#### S4-05 Local art kit

- Goal: Draw the UI parts by `script` (ASSET_REGISTRY section 6), with no credits: the cartridge frame (80x80) and its states (idle, hover, selected, dim), the deck, rollers (4 frames), 3 hatches and the lamp, the O2 pipe, the ledger plaque, the Power Cell rack, the satchel, the depth marks, the tooltip note (9-slice), the 9-slice buttons and panels, the 16 px glyphs (X, arrows, hatch, lamp, the 12 tile glyphs), the title wordmark plate, the light overlays (3 depth dim steps and 3 tunnel-vision frames, ART_BIBLE section 4.6), the scan ring frames and the 5 tier badges in the tier colours (ART_BIBLE section 6.1).
- Closes: none.
- Files: `proposed:scripts/art/` (the text maps and the kit script), `proposed:assets/sprites/ui/`, `proposed:assets/sprites/glyphs/`, `proposed:assets/sprites/fx/` (overlays, scan ring), `docs/ASSET_REGISTRY.md` (section 11 rows only), `proposed:tests/art/ArtBoard.tscn`, `docs/BUILD_NOTES.md`.
- Tests (optional; recommended for core logic): none. `palette_lock.py` and `art_audit.py` are the checks.
- Acceptance: each part of ASSET_REGISTRY section 6 marked `script` exists at its size and passes `palette_lock.py` and `art_audit.py`. The text pairs on the parts follow ART_BIBLE section 2.4. `bash scripts/gates.sh g1 M4` exits 0.
- Evidence: `board.png` (updated with the kit).
- MCP: Godot MCP import and `editor_get_console`; runtime screenshot of the board.
- Risk: the kit looks flat next to the pack art. Action: use the same outline (`ink`), light from the top left and 3 shades plus 1 highlight (ART_BIBLE section 14 prompt block).

#### S4-06 Sprite Fusion pre-flight and the 4 anchors

- Goal: Do the pre-flight of ASSETS.md section 5.3: check that the Sprite Fusion tools exist, record the credit cost of one request per tool and whether a local PNG can be an input. Make the first batch with no cap: the 4 anchors (1 relic, 1 tool art, 1 prop, 1 ledge), with the prompt block of ART_BIBLE section 14, tagged `no-oxygen-included`, then `snap_to_palette` and the local palette lock. Build the board. Write the credits used into ASSETS.md section 5.5. Fill ASSET_REGISTRY section 9 (stratum prop sets).
- Closes: none.
- Files: `docs/SPRITE_FUSION_LEDGER.md`, `docs/ASSETS.md` (tool list, cost per tool, local PNG input, credits used), `docs/ASSET_REGISTRY.md` (sections 9 and 11 only), `proposed:assets/sprites/relics/`, `proposed:assets/sprites/tools/`, `proposed:assets/sprites/props/`, `proposed:assets/sprites/ledges/`, `proposed:tests/art/ArtBoard.tscn`, `docs/BUILD_NOTES.md`.
- Tests (optional; recommended for core logic): none.
- Acceptance: the MCP tool list has the tools of ASSETS.md section 5.4. Each request has a ledger row (also rejected ones). The 4 anchors pass `palette_lock.py`. The cost per tool and the credits used are in ASSETS.md.
- Evidence: `board.png` (the 4 anchors at 1:1, beside the pack character and a pack ledge piece), the ledger rows, `mcp-audit.txt`.
- MCP: Sprite Fusion MCP (`generate_sprites`, then `snap_to_palette`) for the batch. Godot MCP to import the files, check `editor_get_console` and take the board screenshot.
- Risk: costs are unknown. Action: the batch is 4 sprites and runs with no cap. Then STOP (stop rule 3: the credit cap: stop at the credit cap). Continue only after the owner approves `board.png` and writes the cap in ASSETS.md section 5.5.

#### S4-07 Ledges and tile data

- Goal: 12 ledge sprites (64x64), one per tile type, each with a unique silhouette and its 16 px glyph: the `compose` and `SF` rows of ASSET_REGISTRY section 4. Ramp-swapped variants for each stratum. The tile data gets `sprite` and `stand_point`.
- Closes: none (REQ-ART-007 art part; M5 slice S5-01 closes REQ-ART-007 with the layout).
- Files: `proposed:assets/sprites/ledges/`, `proposed:scripts/art/` (the `compose` steps), `proposed:assets/data/tiles/` (set `sprite` and `stand_point`), `assets/tiles/trench_tileset.tres`, `docs/SPRITE_FUSION_LEDGER.md`, `docs/ASSET_REGISTRY.md` (section 11 rows only), `proposed:tests/art/ArtBoard.tscn`, `docs/BUILD_NOTES.md`.
- Tests (optional; recommended for core logic): none. `palette_lock.py`, `art_audit.py` and `value_check.py` are the checks.
- Acceptance: the 12 ledges pass the checks. Shrink the board screenshot to 160x90: each ledge type is told apart by silhouette (ART_BIBLE section 15, check 3). The character reads on each ledge top of each stratum (3:1, `value_check.py`). `bash scripts/gates.sh g1 M4` exits 0.
- Evidence: `board.png` (updated), `palette-lock.txt` (updated), the ledger rows.
- MCP: Sprite Fusion `generate_sprites_in_style` with the anchor ledge, then `snap_to_palette`. Godot tilemap tools for the tileset (never renumber atlas IDs). Resource tools to set each `sprite` and `stand_point` field.
- Risk: the credit cap ends the batch early. Action: stop at the credit cap. The `compose` ledges need no credits. List each missing ledge under "Known issues" in the demo file.

#### S4-08 Card art, tool art and relics

- Goal: 5 card arts (Tow Cable, Rebreather, Salvage, Sonar, Propellers) and 12 tool arts at 48x48, the hidden relic (one 64 px sprite for all tiers, plus the 32 px orb in the dive) and 15 relics at 64 px (ASSET_REGISTRY section 7). The data gets `sprite`.
- Closes: REQ-ART-005.
- Files: `proposed:assets/sprites/tools/`, `proposed:assets/sprites/relics/`, `proposed:assets/data/tools/` (set `sprite`), `proposed:assets/data/relics/` (set `sprite`), `docs/SPRITE_FUSION_LEDGER.md`, `docs/ASSET_REGISTRY.md` (section 11 rows only), `proposed:tests/art/ArtBoard.tscn`, `docs/BUILD_NOTES.md`.
- Tests (optional; recommended for core logic): suggested `proposed:tests/unit/ui/test_art_assets.gd::test_req_art_005_hidden_and_fifteen_relic_sprites`.
- Acceptance: the checks pass. Every Sprite Fusion sprite has a ledger row. `bash scripts/gates.sh g1 M4` exits 0.
- Evidence: `sprites-sheet.png` (a runtime screenshot of the board with the 5 card arts, the 12 tool arts, the hidden relic, the orb and the 15 relics at 1:1), `palette-lock.txt` (updated).
- MCP: Sprite Fusion `generate_sprites_in_style` with the anchor relic or the anchor tool art, `edit_sprite` for a fix, then `snap_to_palette`. Save each snapped file into the project yourself (Sprite Fusion does not keep snaps in its library). Resource tools to set each `sprite` field.
- Risk: the credit cap ends the batch early. Action: stop at the credit cap. Use the hidden relic sprite for a missing relic and list it under "Known issues" in the demo file.

#### S4-09 Backdrops, silhouettes, props, fish and rooms

- Goal: Each stratum has its ramp, its backdrop layers, one story silhouette and 3 story props (GDD section 5.9, ASSET_REGISTRY section 5). The wall props of ASSET_REGISTRY section 9 and the fish fill the shaft. The room backdrop for the other 7 screens has 3 variants (ART_BIBLE section 4.5). If credits remain: up to 2 extra story backdrops for each stratum.
- Closes: REQ-ART-003.
- Files: `proposed:assets/sprites/backdrops/`, `proposed:assets/sprites/props/`, `proposed:assets/sprites/fish/`, `proposed:assets/data/strata/` (set `palette` to the ramp, `backdrop`, `props`), `src/ui/tutorial/AbyssBackdrop.tscn`, `proposed:src/ui/presenters/StratumView.gd`, `proposed:src/ui/screens/Shell.gd`, `docs/SPRITE_FUSION_LEDGER.md`, `docs/ASSET_REGISTRY.md` (section 11 rows only), `docs/BUILD_NOTES.md`.
- Tests (optional; recommended for core logic): suggested `proposed:tests/unit/ui/test_art_assets.gd::test_req_art_003_each_stratum_has_ramp_backdrop_props`.
- Acceptance: the checks pass, `value_check.py` included (a backdrop uses only the 3 darkest colours of its ramp). A runtime screenshot per stratum shows its backdrop, silhouette and 3 props. `bash scripts/gates.sh g1 M4` exits 0.
- Evidence: `screen-dive.png` (one stratum), `mcp-audit.txt`, the ledger rows.
- MCP: Sprite Fusion for the `SF` rows (`generate_sprites_in_style` with the anchor prop, `animate_sprite` for a looped prop, then `snap_to_palette`; tag `no-oxygen-included`). Godot scene tools for `AbyssBackdrop.tscn`; runtime screenshots.
- Risk: the props tell no story. Action: follow the story beat of GDD section 5.9 for each prop. The owner judges at the demo. Items 6 to 8 of the spend order fall back to pack props and layers.

#### S4-10 Character poses, the submarine and the final registry check

- Goal: The 2 character poses (drown, collect treasure: 4 frames each, from the recoloured Idle f01, ART_BIBLE section 5.2) and the submarine (128). Then check that every PNG has a registry row and every Sprite Fusion sprite has a ledger row.
- Closes: REQ-ART-004.
- Files: `proposed:assets/sprites/characters/`, `proposed:assets/sprites/props/` (`sub_*`), `src/ui/tutorial/SubmarineArt.gd`, `docs/SPRITE_FUSION_LEDGER.md`, `docs/ASSET_REGISTRY.md` (section 11 rows only), `docs/BUILD_NOTES.md`.
- Tests (optional; recommended for core logic): suggested `proposed:tests/unit/ui/test_art_assets.gd::test_req_art_004_every_sprite_has_source_ledger`.
- Acceptance: `python3 -I scripts/art/art_audit.py --registry` exits 0. Every Sprite Fusion sprite has a ledger row. The ledger total is not above the cap. `bash scripts/gates.sh g1 M4` exits 0.
- Evidence: `board.png` (final), `palette-lock.txt` (final), the ledger rows.
- MCP: Sprite Fusion `edit_sprite` and `animate_sprite` for the poses, `generate_sprites_in_style` for the submarine, then `snap_to_palette`. Godot MCP import and runtime screenshot.
- Risk: the cap stops the poses. Action: stop at the credit cap. Use the fallbacks of ART_BIBLE section 5.2 (Hurt for drown, Spin for collect treasure) and list them under "Known issues".

### M4 gate checklist

- [ ] G0: `bash scripts/gates.sh g0 M4` exits 0.
- [ ] G1: `bash scripts/gates.sh g1 M4` exits 0 after each slice (it runs `palette_lock.py` and `art_audit.py` when they exist).
- [ ] Do the builder checklist of [ART_BIBLE.md](ART_BIBLE.md) section 15. Note each "no" in BUILD_NOTES.
- [ ] Take the 8 runtime screenshots `docs/evidence/M4/screen-<id>.png` (section 1.7).
- [ ] G2: `bash scripts/gates.sh g2 M4` exits 0. The sweep lines are informational.
- [ ] G3: the owner plays the demo and replies `continue`.

**Evidence list.** `docs/evidence/M4/tests.txt`, `docs/evidence/M4/mcp-audit.txt`, `docs/evidence/M4/palette-lock.txt`, `docs/evidence/M4/board.png`, `docs/evidence/M4/sprites-sheet.png`, the 8 `docs/evidence/M4/screen-<id>.png` files, `docs/evidence/M4/g2.txt`.

**DEMO GATE.** After G2 passes, the builder writes `docs/demo/M4.md` from the [DEMO.md](DEMO.md) template and STOPS until the owner replies `continue`.

Demo script (the new look):

- Open `docs/evidence/M4/board.png`. Expected: every new sprite at 1:1 beside the pack character and a pack ledge piece. No sprite has a different outline, light or pixel density.
- Open `docs/evidence/M4/palette-lock.txt`. Expected: all sprites pass the 16-colour rule. The fixture with one off-palette pixel fails.
- On the board, look at the 12 ledges, the character frames and the cartridge parts. Expected: each ledge has its own silhouette and glyph. The character reads on each ledge top.
- Press F5 with Main Run Args `--seed=7`. Expected: the Title uses the theme fonts and colours.
- Start a run. Expected: the Shallows backdrop with its silhouette and 3 props, at native size and tiled. Pixels are crisp at 1280x720. Resize the window. Expected: whole-pixel scale, no blur.
- Win stratum 1, or open the stratum screenshots. Expected: each of the 5 backdrops shows in the shell with its own ramp.
- Open the "Known issues" list of the demo file. Expected: every sprite that was not made (cap or fallback) is listed with its fallback.
- Open `docs/SPRITE_FUSION_LEDGER.md`. Expected: one row per request with the credits used. The total is not above the cap.
- Not done yet: the ledges, the character, the cartridges and the world HUD are not in the dive yet (M5). No audio change (M7).

## M5 UI migration

**Goal.** Authored component scenes and the Theme replace every painter of ARCHITECTURE.md section 3g, and they build the new look of [ART_BIBLE.md](ART_BIBLE.md): ledges on a rock face in an organic layout, the heavy character, the cartridge belt, the HUD as world objects, the light overlays, the relic reveal and the first juice pass. The legacy 270x480 shell and its pixel hit tests go.

**Read.** GDD sections 5.2, 5.3, 7.2, 7.3, 7.5 and 8.1. ARCHITECTURE sections 3a (presenters), 3d (components), 3f, 3g and the backlog rows R-26 and R-27 of section 5. [ART_BIBLE.md](ART_BIBLE.md) sections 2.3, 4 to 10 and 12. [ASSET_REGISTRY.md](ASSET_REGISTRY.md) (the sprite of each component). The art prompt [prompts/20-art.md](prompts/20-art.md) for an art fix.

**Inputs needed from the owner.** The editor is open with the MCP Toolkit "listening" for the whole milestone. The M4 sprites exist, or the M4 demo file lists their fallbacks.

**REQ coverage (12).** REQ-UI-005, REQ-UI-007, REQ-UI-011, REQ-UI-013, REQ-UI-017, REQ-ART-007, REQ-ART-008, REQ-ART-009, REQ-ART-010, REQ-ART-011, REQ-ART-012, REQ-ART-013.

**Backlog.** R-26, R-27.

Rules for M5:

- One component per commit, with a runtime screenshot of the screen that uses it.
- Delete a painter file in the same commit as its last caller.
- From M5, arch_lint fails when `src/ui/draw/` or `src/ui/tutorial/chrome/` still holds a painter. It applies at the end of the milestone (G2), so slices may run with a partial set.
- The core never sees the layout, the character motion or the juice. They are presenters and scenes only.
- In rule text and strings the belt item is a "card". In scene names and visual text it is a "cartridge".

### Slices

#### S5-01 Ledge tile, organic layout, wall props, RelicTile and TooltipPanel

- Goal: Each tile is a `Tile` scene that shows its 64x64 ledge sprite and 16 px glyph. `TrenchLayout` places each ledge from the run seed and the row number (sideways offset -56 to +56 px, row pitch 96 to 128 px, forks 144 px apart; ART_BIBLE section 4.2). Wall props fill the shaft (ART_BIBLE section 4.3). The preview signals of REQ-UI-003 move onto the ledge lip: `current`, `amber`, or `amber` stripes on `oxblood` plus the X glyph (ART_BIBLE section 2.3). Only the lip glows. There is no ghost character. Relic tiles show the orb, the tier badge in the tier colours and the scan stages of ART_BIBLE section 6.1 (scan ring, flare, Silt block, revealed tooltip). Tooltips are parchment notes and every in-world name has one.
- Closes: REQ-ART-007, REQ-ART-013. (REQ-UI-003 stays an M0 row: its test stays green and this slice moves its look to the lip.)
- Files: `proposed:src/ui/components/Tile.tscn`, `proposed:src/ui/components/RelicTile.tscn`, `proposed:src/ui/components/TooltipPanel.tscn`, `proposed:src/ui/components/WallProps.tscn`, `proposed:src/ui/components/ScanRing.tscn`, `proposed:src/ui/presenters/TileView.gd`, `src/ui/presenters/TrenchLayout.gd` (seeded offsets and row pitch), `src/ui/presenters/PreviewHighlights.gd`, `src/ui/presenters/TileBadges.gd`, `src/ui/presenters/DisplayNames.gd`, `src/ui/tutorial/PlayColumn.tscn`, `src/ui/tutorial/PlayColumn.gd`, `src/ui/draw/TilePainter.gd`, `src/ui/draw/BadgePainter.gd`, `src/ui/draw/TooltipPainter.gd` (the three painters are deleted), `tests/unit/ui/test_trench_layout.gd`.
- Tests (optional; recommended for core logic): suggested `tests/unit/ui/test_trench_layout.gd::test_req_art_007_layout_same_for_seed_and_within_ranges`, `tests/unit/ui/test_display_names.gd::test_req_ui_013_every_glossary_name_has_a_tooltip`. Keep `tests/unit/ui/test_preview_highlights.gd` and `tests/unit/ui/test_tile_badges.gd` green.
- Acceptance: one dive shows all 12 ledges. Two runs with the same seed give the same layout. A playtest at O2 6, 3 and 0 shows the three lip signals. A Sonar scan, a scan blocked by Silt and a revealed tooltip show. Hover each tile type: the tooltip shows. `bash scripts/gates.sh g1 M5` exits 0.
- Evidence: `ledges.png` (all 12 ledges in one dive), `signals.png` (the three lip signals), `scan.png` (a scan and a revealed tooltip), `screen-dive.png` (with a tooltip open).
- MCP: scene and node tools; `editor_save_scene`; reopen; runtime screenshot.
- Risk: the ledge above hides the character. Action: keep the minimum row pitch of 96 px. Compare the screenshot with the M4 board before the commit.

#### S5-02 CharacterView: states, hop, land, dive and bubbles

- Goal: The character is a `CharacterView` scene on the top face of its ledge (`stand_point`). It faces the camera and plays the state map of ART_BIBLE section 5.2 (idle, hop, land, dive past tiles, tool, hurt, drown, collect treasure). The move is a scripted tween from the turn result (ART_BIBLE section 5.3). There is no physics body. The helmet bursts bubbles.
- Closes: REQ-ART-008.
- Files: `proposed:src/ui/components/CharacterView.tscn`, `proposed:src/ui/components/CharacterView.gd`, `proposed:src/ui/components/BubbleBurst.tscn`, `proposed:src/ui/presenters/CharacterMotion.gd` (turn result to a list of moves), `src/ui/tutorial/PlayColumn.tscn`, `src/ui/tutorial/PlayColumn.gd`.
- Tests (optional; recommended for core logic): none required. Suggested: `proposed:tests/unit/ui/test_character_motion.gd::test_req_art_008_turn_result_maps_to_states`.
- Acceptance: a playtest shows each state. With the motion toggle off, the character moves at once and no particles play. `bash scripts/gates.sh g1 M5` exits 0.
- Evidence: `character.png` (a runtime screenshot sequence or one board of the states), `mcp-audit.txt`.
- MCP: scene tools for `CharacterView.tscn` (`AnimatedSprite2D` with the 32x38 frames); runtime screenshots.
- Risk: the tween and the turn result drift apart. Action: the presenter builds the moves only from the turn result. The core does not change.

#### S5-03 Cartridge, belt deck, hatches, play animation and ChipStrip

- Goal: The belt is a deck conveyor of 5 `Cartridge` scenes (80x80): slot plate, 48 px card art and Power Cell pips. Name, effect and numbers are in the tooltip. There is no slide preview. A hatch on the deck under Slots 3, 4 and 5 flushes; the Slot 5 hatch lamp lights for +1 Power Cell. A played cartridge lifts, arcs to the character, bursts bubbles, drops on Slot 1, and the others slide right (ART_BIBLE section 7). Input is click and keys only. There is no drag. The preview chips are a scene.
- Closes: REQ-ART-009, REQ-UI-005.
- Files: `proposed:src/ui/components/Cartridge.tscn`, `proposed:src/ui/components/ConveyorStrip.tscn` (moved from `src/ui/tutorial/ConveyorStrip.tscn`), `proposed:src/ui/components/ChipStrip.tscn`, `proposed:src/ui/presenters/CardView.gd`, `src/ui/presenters/FlushLabels.gd`, `src/ui/draw/ConveyorPainter.gd`, `src/ui/draw/CardArt.gd`, `src/ui/draw/PreviewPainter.gd`, `src/ui/tutorial/chrome/ConvoyCard.gd`, `src/ui/tutorial/chrome/BeltDeck.gd` (painters deleted; BeltDeck may stay a small `_draw` Control, ARCHITECTURE.md open question 7), `tests/unit/ui/test_flush_labels.gd`.
- Tests (optional; recommended for core logic): keep `tests/unit/ui/test_flush_labels.gd` green while the presenter exists. Suggested: `tests/unit/ui/test_flush_labels.gd::test_req_ui_005_hatches_under_slots_three_to_five_and_slot_five_lamp`.
- Acceptance: a playtest plays and flushes each slot. The default belt shows the parts of GDD section 7.2 and one tooltip. `bash scripts/gates.sh g1 M5` exits 0.
- Evidence: `belt.png` (the default belt with one tooltip), `screen-dive.png`.
- MCP: scene tools; `PackedScene` instances for the 5 cartridges; runtime screenshot.
- Risk: the arc and the slide break the turn order on screen. Action: use a `Tween` on the cartridge nodes after the turn result. Check it in a playtest.

#### S5-04 Dive HUD as world objects

- Goal: The O2 pipe, the ledger plaque, the satchel (backpack), the painted depth marks, the Power Cell rack and the tool slots are scenes, placed as objects in the world (ART_BIBLE section 10). The Dive HUD shows every element with the right value.
- Closes: REQ-ART-010, REQ-UI-007.
- Files: `proposed:src/ui/components/O2Gauge.tscn`, `proposed:src/ui/components/LedgerGauge.tscn`, `proposed:src/ui/components/BackpackSlot.tscn`, `proposed:src/ui/components/ToolSlot.tscn`, `proposed:src/ui/components/DepthTrack.tscn`, `proposed:src/ui/components/PowerCellRack.tscn`, `src/ui/draw/HudPainter.gd`, `src/ui/draw/LedgerPainter.gd`, `src/ui/draw/TrayPainter.gd`, `src/ui/tutorial/chrome/O2Gauge.gd`, `src/ui/tutorial/chrome/QuotaGauge.gd`, `src/ui/tutorial/chrome/DepthTrack.gd` (all deleted), `src/ui/tutorial/SideMeters.tscn`, `src/ui/tutorial/SideMeters.gd`, `tests/unit/ui/test_ledger_painter.gd` (moves to a `LedgerGauge` test or goes with the painter), `tests/unit/ui/test_hud_model.gd`.
- Tests (optional; recommended for core logic): keep `tests/unit/ui/test_hud_model.gd` and `tests/unit/ui/test_ledger_model.gd` green. Suggested: `tests/unit/ui/test_hud_model.gd::test_req_ui_007_dive_hud_shows_every_element`.
- Acceptance: a runtime screenshot shows the O2 pipe, the ledger plaque, the satchel, the depth marks and the Power Cell rack, and all HUD values of GDD section 7.2. `bash scripts/gates.sh g1 M5` exits 0.
- Evidence: `screen-dive.png`, `screen-bench.png` (the ledger gauge on the Bench).
- MCP: scene tools; runtime screenshot of the Dive and the Bench.
- Risk: the ledger gauge figures (`6+5/?/27`) change. Action: the `LedgerModel` presenter stays. Only the drawing moves.

#### S5-05 Juice pass 1 and light overlays

- Goal: Each event of the juice table of ART_BIBLE section 12 plays its motion, particles and camera shake. The depth dim (3 dither steps) and the low-O2 tunnel vision (3 steps) of ART_BIBLE section 4.6 show as PNG overlays. Every effect reads the `motion` and `screen_shake` flags of the settings model. If a hook does not exist yet, build it here. M7 slice S7-04 closes REQ-UI-015 and M7 tunes the values.
- Closes: REQ-ART-011, REQ-ART-012.
- Files: `proposed:src/ui/presenters/JuiceTable.gd` (event to motion, particles and shake), `src/ui/presenters/FeedbackCues.gd`, `proposed:src/ui/components/DitherOverlay.tscn`, `proposed:src/ui/components/TunnelVision.tscn`, `proposed:src/ui/components/BubbleBurst.tscn`, `proposed:src/ui/screens/DiveScreen.tscn`, `proposed:src/ui/screens/Shell.gd`, `src/ui/tutorial/AbyssBackdrop.tscn`.
- Tests (optional; recommended for core logic): none required. Suggested: `proposed:tests/unit/ui/test_juice_table.gd::test_req_art_011_every_event_has_a_row`.
- Acceptance: a playtest triggers each event with the toggles on and off. Screenshots at 3 depths and at O2 above half, at half and at 5 or less show each light step. `python3 -I scripts/art/palette_lock.py assets/sprites` passes on the overlays. `bash scripts/gates.sh g1 M5` exits 0.
- Evidence: `juice.md` (each event, on and off, "works" or the problem), `light-steps.png`.
- MCP: scene tools; particles (`CPUParticles2D` for Web; verify in the 4.7 docs before use); `runtime_set_property` for the toggles; runtime screenshots.
- Risk: particles are slow on Web. Action: use CPU particles with low counts. M7 checks the Web build.

#### S5-06 Blackout panel, PickCard, empty and error states, and the 7 room screens

- Goal: The blackout panel, the tray cards and the empty and error states of GDD section 7.3 are scenes and text. The 7 other screens are rooms of the submarine with the room backdrop and its variants (ART_BIBLE section 4.5). Every in-world name has a plain tooltip.
- Closes: REQ-UI-011, REQ-UI-013, REQ-UI-017.
- Files: `proposed:src/ui/components/PickCard.tscn`, `proposed:src/ui/components/CodexCard.tscn`, `proposed:src/ui/screens/DiveScreen.tscn` (`BlackoutPanel`), `src/ui/draw/RewardArt.gd` (deleted), all 8 `proposed:src/ui/screens/*Screen.tscn` (empty and error labels, room backdrops), `src/ui/presenters/ResultModel.gd`, `src/ui/presenters/DisplayNames.gd`.
- Tests (optional; recommended for core logic): none required. Suggested: `tests/unit/ui/test_result_model.gd::test_req_ui_011_blackout_panel_shows_dropped_relics`, `tests/unit/ui/test_scenes_smoke.gd::test_req_ui_017_empty_and_error_states_show_text`.
- Acceptance: force each state of GDD section 7.3 in a playtest (no run save, broken save, empty tray, no picks, key in use). Each text shows. Each of the 7 screens shows its room. `bash scripts/gates.sh g1 M5` exits 0.
- Evidence: `screen-run_end.png`, `screen-codex.png` (empty state), `screen-title.png` (error line).
- MCP: `runtime_set_property` or test saves in a temp folder to force each state; runtime screenshots.
- Risk: a forced state writes to the real profile. Action: copy the user folder first, or use a test profile path.

#### S5-07 Backdrop, play column, coach and the last painters

- Goal: Replace the atmosphere, trench and tutorial painters and the drawn chrome controls with scenes, sprites and particles.
- Closes: R-26.
- Files: `src/ui/draw/AtmospherePainter.gd`, `src/ui/draw/TrenchPainter.gd`, `src/ui/draw/TutorialPainter.gd`, `src/ui/draw/UiKit.gd`, `src/ui/tutorial/chrome/ChromeButton.gd`, `src/ui/tutorial/chrome/ChromeGlyph.gd`, `src/ui/tutorial/chrome/ChromeStyle.gd` (all deleted), `src/ui/tutorial/ShaftAtmosphere.gd`, `src/ui/tutorial/TerrainRim.gd`, `src/ui/tutorial/SubmarineArt.gd` (lose their `_draw`), `proposed:src/ui/components/PlayColumn.tscn`, `proposed:src/ui/components/CoachOverlay.tscn`.
- Tests (optional; recommended for core logic): port `tests/unit/ui/test_ui_kit.gd` from `UiKit` to `Palette.TEXT_PAIRS` and `main_theme.tres` before `UiKit.gd` goes. Keep the file name: SPEC.md names it for the contrast rows of M4 and M7, and GATES.md section 4.3 needs it.
- Acceptance: `grep -rn 'func _draw(' src/ui` lists only an allowed `BeltDeck` if kept. arch_lint has no painter FAIL. `bash scripts/gates.sh g1 M5` exits 0.
- Evidence: `screen-dive.png` (final), `screen-pause.png`, `screen-settings.png`.
- MCP: scene tools; particles (`CPUParticles2D` for Web; verify in the 4.7 docs before use); runtime screenshots.
- Risk: particles are slow on Web. Action: use CPU particles with low counts. M7 checks the Web build.

#### S5-08 Delete the legacy shell

- Goal: Delete the legacy screens, `Main` and `UiMetrics`. Keep the logical parts of `TapRouter`.
- Closes: R-27.
- Files: `src/ui/GameScreen.gd`, `src/ui/IntermissionScreen.gd`, `proposed:src/ui/LegacyBenchScreen.gd` (S1-02 name), `src/ui/ResultScreen.gd`, `src/ui/OfferOverlay.gd`, `src/ui/Main.gd`, `src/ui/Main.tscn`, `src/ui/UiMetrics.gd` (all deleted), `src/ui/presenters/TapRouter.gd` (keep `trench_tap`, `tray_tap`, `loot_tap`), `src/dev/DemoDriver.gd` (drives `Shell.tscn`), `tests/unit/ui/test_tap_router.gd`, `tests/unit/ui/test_ui_metrics.gd`.
- Tests (optional; recommended for core logic): none required. Tests of the deleted UI go with it. Record their names in BUILD_NOTES. Before you delete `tests/unit/ui/test_ui_metrics.gd`, move its shell-area check to `proposed:tests/unit/ui/test_shell_layout.gd` and change the test cell of the SPEC row for the shell (the one that names `test_ui_metrics.gd`) to the new path, in the same commit. Keep `tests/unit/ui/test_tap_router.gd` for the logical `TapRouter` parts.
- Acceptance: `grep -rn 'UiMetrics\|Main.tscn' src tests` gives 0 lines. `bash scripts/check_docs.sh` has no SPEC test-file FAIL. `bash scripts/gates.sh g2 M5` exits 0.
- Evidence: `tests.txt`, `mcp-audit.txt`, the 8 `screen-<id>.png` files.
- MCP: `editor_get_console` after the delete; `game_start` with `--demo --seed=7` to check that the demo driver works.
- Risk: `--demo` and `--shots` need the legacy shell. Action: move `DemoDriver` to the new shell in the same commit.

### M5 gate checklist

- [ ] G0: `bash scripts/gates.sh g0 M5` exits 0.
- [ ] G1: `bash scripts/gates.sh g1 M5` exits 0 after each slice (it runs `palette_lock.py` and `art_audit.py`).
- [ ] Do the builder checklist of [ART_BIBLE.md](ART_BIBLE.md) section 15. Note each "no" in BUILD_NOTES.
- [ ] Take the 8 runtime screenshots `docs/evidence/M5/screen-<id>.png` (section 1.7).
- [ ] G2: `bash scripts/gates.sh g2 M5` exits 0 (arch_lint painter check included). The sweep lines are informational.
- [ ] G3: the owner plays the demo and replies `continue`.

**Evidence list.** `docs/evidence/M5/tests.txt`, `docs/evidence/M5/mcp-audit.txt`, `docs/evidence/M5/ledges.png`, `docs/evidence/M5/signals.png`, `docs/evidence/M5/scan.png`, `docs/evidence/M5/character.png`, `docs/evidence/M5/belt.png`, `docs/evidence/M5/juice.md`, `docs/evidence/M5/light-steps.png`, the 8 `docs/evidence/M5/screen-<id>.png` files, `docs/evidence/M5/g2.txt`.

**DEMO GATE.** After G2 passes, the builder writes `docs/demo/M5.md` from the [DEMO.md](DEMO.md) template and STOPS until the owner replies `continue`.

Demo script (the new look in play):

- Open `res://src/ui/components/Cartridge.tscn` in the editor (made in S5-03). Expected: the named children (`Frame`, `ToolArt`, `SlotPlate`, `Pips`, `LevelTag`) are visible in the Scene dock and editable.
- Press F5. Start a run with seed 7. Expected: the ledges stick out of the rock face in a staggered layout. Wall props and fish fill the shaft. Start a second run with seed 7. Expected: the same layout.
- Watch the character. Expected: it faces the camera, breathes in idle, hops in slow arcs, squashes on landing and bursts bubbles.
- Select Propellers. Expected: only the reachable ledge lips glow (`current` for 6 or more O2, `amber` for 1-5, stripes and an X for a blackout). Click a lip, then click it again. Expected: the cartridge lifts, arcs to the character, bursts bubbles and drops on Slot 1. The others slide right.
- Click the hatch under Slot 5. Expected: the cartridge flushes and the lamp lights for +1 Power Cell. Click the deck under Slot 1. Expected: the cartridge shakes once with a plain-text reason.
- Play Sonar near a Silt Cloud. Expected: the ring sweeps out, reached orbs flare and show their tier badge, the orb in the silt flickers and stays hidden.
- Hover a ledge, a cartridge, a tool, the Power Cell rack and the ledger plaque. Expected: a parchment tooltip for each. The revealed relic tooltip shows its sprite, name and points.
- Check the HUD. Expected: the O2 pipe on the left wall, the ledger plaque on the hull, the satchel, the depth marks and the Power Cell rack, each with the right value.
- Dive deep, and let O2 fall. Expected: the backdrop dims in steps, and the dither frame grows in from the edge.
- In Settings, turn motion off. Expected: no particles, moves are instant.
- Black out on dive 1. Expected: the drown frames, the blackout panel with the dropped relics and points and `CONTINUE >>`.
- Open the Codex on a fresh profile. Expected: the relic cabinet room, "Dive to find relics" and 0%.
- Stop the game. Expected: no error in the Debugger.
- Not done yet: balance (M6), audio, light shafts, screen transitions, the shake tuning and the Web export (M7).

## M6 Balance and content

**Goal.** The careful bot hits the win band of each stratum. Quotas come from the sweep. The 4-slot belt experiment gives the owner the data to decide. The Training lessons follow GDD section 5.10.

**Read.** GDD sections 5.9, 5.10, 10.2 and 10.3. ARCHITECTURE backlog row R-28 of section 5. DECISIONS 0008.

**Inputs needed from the owner.**

- The owner decides the belt size (5 or 4) at the M6 demo, from the two sweep tables (GDD open question 4).
- If new sprites are needed (lesson props, missing relic sprites from M4), the Sprite Fusion MCP must be connected. Slice S6-05 makes them.

**Budget.** Sprite Fusion credit cap: the value in [ASSETS.md](ASSETS.md) section 5.5. Rule: stop at the credit cap. Log every request in [SPRITE_FUSION_LEDGER.md](SPRITE_FUSION_LEDGER.md).

**REQ coverage (3).** REQ-BELT-010, REQ-RUN-009, REQ-RUN-010.

**Backlog.** R-28.

From M6, gate G2 enforces the sweep bands of GDD section 10.2. A rate outside its band is a FAIL.

### Slices

#### S6-01 Sweep per stratum

- Goal: The sweep plays each stratum from its `StratumDef` and prints one summary line per stratum in a fixed format. It plays the careful bot (B1) with a fresh profile (3 starter tools), `BELT_SIZE` 5 and the real stratum depth, dives and quota (GDD section 10.2), not the old unreachable quota and cumulative haul.
- Closes: R-28.
- Files: `scripts/balance_sweep.gd`, `proposed:src/session/DemoBot.gd`.
- Tests (optional; recommended for core logic): none required for the script. The gate parses its output.
- Acceptance: `GODOT_MCP_RUNTIME=0 "$GODOT" --headless -s scripts/balance_sweep.gd -- --seeds=300 --stratum=1` prints a line that starts with `stratum 1:` and holds `quota Q`, `win rate W%` and `best first dive B`. Keep the old line format after the prefix: `stratum 1: depth 10, 3 dives, quota 27: win rate 92%, haul mean ..., best first dive 19`. `bash scripts/gates.sh g2 M6` can parse all 5 lines.
- Evidence: `sweep.txt` (first numbers, before tuning).
- MCP: none (headless script with `GODOT_MCP_RUNTIME=0`).
- Risk: the line format drifts and the gate cannot parse it. Action: from M6 gates.sh prints a FAIL with the raw lines. Fix the format, not the gate.

#### S6-02 Bot policy v2

- Goal: The careful and reckless bots follow rules B1 to B14 of GDD section 10.3, with a fresh profile (3 starter tools).
- Closes: none.
- Files: `proposed:src/session/DemoBot.gd`, `tests/unit/ui/test_demo_bot.gd`.
- Tests (optional; recommended for core logic): rule tests in `tests/unit/ui/test_demo_bot.gd` (bot policy is core logic for balance).
- Acceptance: `bash scripts/gates.sh g1 M6` exits 0.
- Evidence: `sweep.txt` (updated).
- MCP: none.
- Risk: the bot is stuck on hidden tiles. Action: rule B11 (most likely tier per zone). Record the stuck rate in BUILD_NOTES.

#### S6-03 Quota tuning

- Goal: Set each stratum quota so the careful bot is inside its band. No stratum is won on dive 1.
- Closes: REQ-RUN-009, REQ-RUN-010.
- Files: `proposed:assets/data/strata/` (`start_quota`, `careful_bot_target`), `proposed:assets/data/zone_odds.tres` (only if a quota alone cannot hit a band), `tests/unit/ui/test_level_balance.gd`.
- Tests (optional; recommended for core logic): `tests/unit/ui/test_level_balance.gd::test_req_run_009_careful_bot_win_rate_inside_band`, `tests/unit/ui/test_level_balance.gd::test_req_run_010_no_stratum_won_on_dive_one`. Replace the two old level tests of that file.
- Acceptance: `bash scripts/gates.sh g2 M6` has 5 PASS lines for the bands and 5 PASS lines for the first-dive bound.
- Evidence: `sweep-5-slot.txt` (the final 5-slot sweep).
- MCP: resource tools for the stratum files.
- Risk: no quota hits a band. Action: change the zone odds only after the quota. If 3 different changes fail, stop (stop rule: same gate fails 3 times) and give the owner the numbers.

#### S6-04 The 4-slot belt experiment

- Goal: Run the sweep with `BELT_SIZE` 4 and report a table for 5 slots and one for 4. The owner decides.
- Closes: REQ-BELT-010.
- Files: `scripts/balance_sweep.gd` (`--belt-size=4`), `proposed:assets/data/start_values.tres` (unchanged unless the owner decides 4), `proposed:tests/unit/core/test_balance_sweep.gd`.
- Tests (optional; recommended for core logic): `proposed:tests/unit/core/test_balance_sweep.gd::test_req_belt_010_sweep_reports_both_belt_sizes`.
- Acceptance: `sweep-4-slot.txt` has the same 5 stratum lines as the 5-slot file. The belt stays 5 until the owner decides.
- Evidence: `sweep-4-slot.txt`, a short table in the demo file (stratum, 5-slot rate, 4-slot rate).
- MCP: none.
- Risk: the builder changes the belt on its own. Action: never. The belt size is the owner's decision (DECISIONS 0008).

#### S6-05 Training lessons rewritten

- Goal: Lessons 1 to 4 match GDD section 5.10 (belts, trenches, prompts, hidden tiles).
- Closes: none.
- Files: `src/core/TutorialCampaign.gd`, `src/core/TutorialLevel.gd`, `assets/levels/lesson_1.tscn`, `assets/levels/lesson_1.tres`, `proposed:assets/levels/` (lessons 2-4), `src/ui/presenters/TutorialCoach.gd`, `tests/unit/core/test_tutorial_campaign.gd`. Only if a lesson needs new art: `proposed:assets/sprites/props/` (lesson props) and `proposed:assets/sprites/relics/` with `proposed:assets/data/relics/` (`sprite` field; a relic sprite that M4 left as the shared hidden badge), each with a ledger row and the palette lock of [ASSETS.md](ASSETS.md).
- Tests (optional; recommended for core logic): keep `tests/unit/core/test_tutorial_campaign.gd` green. Add checks for the scripted tiers of each lesson.
- Acceptance: each lesson can be won and lost in a playtest. `bash scripts/gates.sh g1 M6` exits 0.
- Evidence: `mcp-audit.txt`, one runtime screenshot per lesson (`lesson-1.png` to `lesson-4.png`).
- MCP: tilemap tools to paint lessons 2-4 (never renumber atlas IDs); `game_start` with each lesson.
- Risk: lesson prompts lock input on the wrong tile. Action: play each lesson through with simulated input before the commit.

### M6 gate checklist

- [ ] G0: `bash scripts/gates.sh g0 M6` exits 0.
- [ ] G1: `bash scripts/gates.sh g1 M6` exits 0 after each slice.
- [ ] Take the 8 runtime screenshots `docs/evidence/M6/screen-<id>.png` (section 1.7).
- [ ] G2: `bash scripts/gates.sh g2 M6` exits 0. The sweep bands are enforced.
- [ ] G3: the owner plays the demo, decides the belt size and replies `continue`.

**Evidence list.** `docs/evidence/M6/tests.txt`, `docs/evidence/M6/mcp-audit.txt`, `docs/evidence/M6/sweep-5-slot.txt`, `docs/evidence/M6/sweep-4-slot.txt`, the 8 `docs/evidence/M6/screen-<id>.png` files, `docs/evidence/M6/g2.txt`.

**DEMO GATE.** After G2 passes, the builder writes `docs/demo/M6.md` from the [DEMO.md](DEMO.md) template and STOPS until the owner replies `continue`.

Demo script (balance and lessons):

- Read the sweep table in the demo file. Expected: each careful-bot rate is inside its band (90-100, 70-80, 60-70, 50-60, 40-50).
- Read the 5-slot and 4-slot tables. Decide the belt size. Reply with the decision and `continue`.
- Do the reset step of [DEMO.md](DEMO.md) section 2.1 (a fresh profile). Press F5. Expected: lesson 1 with only 1-2 dot relics. Play it through.
- From Title > Training, play lessons 2, 3 and 4. Expected: Sonar, fork and hazard prompts of GDD section 5.10. SKIP works in each.
- Start a run with Main Run Args `--seed=7`. Play stratum 1 two times. Expected: dive 1 alone never meets the quota. The quota feels reachable in 3 dives.
- Stop the game. Expected: no error in the Debugger.
- Not done yet: audio, settings toggles and the Web export (M7).

## M7 Polish

**Goal.** Audio through one host and buses, the motion and shake toggles, a keyboard path on every screen, a clean full run, the Web export, a feel pass (juice values, light shafts, transitions, shake) and the `v1` tag command for the owner (the owner tags; the builder never tags).

**Read.** GDD sections 7.3, 7.4, 7.5, 8.3 and 10.4. ARCHITECTURE sections 3e, 3h, 3i, 3j and the backlog rows R-29 to R-31 of section 5. For S7-08 only: [ART_BIBLE.md](ART_BIBLE.md) sections 4.6 and 12.

**Inputs needed from the owner.**

- The ansimuz music files are in `assets/audio/music/` with the license file, on the owner's machine only (see [SETUP.md](SETUP.md) step 8). `.gitignore` keeps them out of git because of the license; the builder never commits them. Without them, S7-03 builds the "no music" path only and the demo lists music under "Known issues".
- Godot 4.7.2 export templates for Web are installed (see `scripts/export_web.sh`).
- A browser for the Web check.

**Budget.** Sprite Fusion credit cap: the value in [ASSETS.md](ASSETS.md) section 5.5. Rule: stop at the credit cap. Log every request in [SPRITE_FUSION_LEDGER.md](SPRITE_FUSION_LEDGER.md).

**REQ coverage (11).** REQ-UI-015, REQ-AUDIO-001, REQ-AUDIO-002, REQ-AUDIO-003, REQ-AUDIO-004, REQ-AUDIO-005, REQ-UI-018, REQ-UI-019, REQ-UI-020, REQ-UI-021, REQ-UI-022.

**Backlog.** R-29, R-30, R-31.

### Slices

#### S7-01 Audio host, buses and volumes

- Goal: The `Audio` autoload owns the players and the buses. Settings sliders set the bus volumes and the profile keeps them.
- Closes: REQ-AUDIO-005; R-29.
- Files: `proposed:src/audio/AudioHost.tscn`, `proposed:src/audio/AudioHost.gd`, `proposed:src/audio/AudioDirector.gd`, `proposed:assets/data/audio_bus_layout.tres`, `project.godot` (the default bus layout setting, and the `Audio` autoload changes from `AudioHost.gd` to `AudioHost.tscn`), `src/ui/Feedback.gd` (deleted), `proposed:src/save/ProfileSave.gd`, `proposed:tests/unit/ui/test_settings.gd`.
- Tests (optional; recommended for core logic): `proposed:tests/unit/ui/test_settings.gd::test_req_audio_005_volumes_persist_in_profile` (save logic, so recommended).
- Acceptance: `grep -rn 'AudioStreamPlayer.new' src` gives 0 lines. `bash scripts/gates.sh g1 M7` exits 0.
- Evidence: `screen-settings.png`.
- MCP: scene tools for `AudioHost.tscn` (players `Sfx1` to `Sfx6`, `Heartbeat`, `AmbientA`, `AmbientB`, `Music`); `project_set_setting` for the default bus layout (verify the name in the 4.7 docs before use).
- Risk: tests start real audio. Action: tests use `AudioDirector` (a `RefCounted`) with a fake bus.

#### S7-02 SFX bank as data

- Goal: 25 `SfxDef` files, one per GDD section 8.3 event. The recipes stay as the fallback stream. No voice files.
- Closes: REQ-AUDIO-001, REQ-AUDIO-004; R-30.
- Files: `proposed:assets/data/sfx/` (25 files), `src/ui/audio/SfxBank.gd`, `src/ui/presenters/FeedbackCues.gd`, `tests/unit/ui/test_sfx_bank.gd`, `tests/unit/ui/test_feedback_cues.gd`.
- Tests (optional; recommended for core logic): keep `tests/unit/ui/test_sfx_bank.gd` green. Suggested: `tests/unit/ui/test_sfx_bank.gd::test_req_audio_001_every_sfx_event_plays`, `proposed:tests/unit/ui/test_art_assets.gd::test_req_audio_004_asset_list_has_no_voice_files`.
- Acceptance: each event plays in a playtest. `bash scripts/gates.sh g1 M7` exits 0.
- Evidence: `mcp-audit.txt` (the playtest calls).
- MCP: resource tools for the 25 files; `game_start` and `editor_get_console`.
- Risk: `int` cue IDs remain in callers. Action: map cues to `StringName` events in a presenter, not in `AudioHost`.

#### S7-03 Ambient loops and music

- Goal: Each stratum plays its own ambient loop with a crossfade. The game runs with no music files. With them, Settings > Credits shows the credit line.
- Closes: REQ-AUDIO-002, REQ-AUDIO-003.
- Files: `proposed:assets/audio/ambient/` (5 loops), `assets/audio/music/` (the owner's local files: read them, never commit them; only `README.md` is tracked), `proposed:assets/data/strata/` (`ambient_loop`), `proposed:src/audio/AudioDirector.gd`, `proposed:src/ui/screens/SettingsScreen.tscn` (`CreditsPanel`).
- Tests (optional; recommended for core logic): none required. Suggested: `tests/unit/ui/test_sfx_bank.gd::test_req_audio_002_each_stratum_plays_its_ambient_loop`, `tests/unit/ui/test_scenes_smoke.gd::test_req_audio_003_runs_without_music_and_shows_credits`.
- Acceptance: a playtest with the music folder empty has no error in `editor_get_console`. With the files, the credit line shows.
- Evidence: `screen-settings.png` (credits).
- MCP: resource tools; `game_start`; `editor_get_console`.
- Risk: the music files are missing. Action: build the "no music" path. Do not stop for it. List it under "Known issues".

#### S7-04 Motion and shake toggles

- Goal: Settings toggles stop the screen shake and the motion effects (ambient motion, slams, the shell fade).
- Closes: REQ-UI-015.
- Files: `proposed:src/ui/screens/SettingsScreen.tscn`, `proposed:src/ui/screens/Shell.gd`, `proposed:src/ui/components/LedgerGauge.tscn`, `src/ui/tutorial/AbyssBackdrop.tscn`, `proposed:tests/unit/ui/test_settings.gd`.
- Tests (optional; recommended for core logic): none required. Suggested: `proposed:tests/unit/ui/test_settings.gd::test_req_ui_015_motion_and_shake_toggles_stop_effects`.
- Acceptance: with motion off, a playtest shows no particles, no slam and no fade.
- Evidence: two runtime screenshots (`motion-on.png`, `motion-off.png`).
- MCP: `runtime_set_property` to toggle; runtime screenshots.
- Risk: an effect ignores the setting. Action: every effect reads one `motion` flag from the settings model.

#### S7-05 Keyboard path on every screen

- Goal: Each of the 8 screens can be reached, used and left with keys only.
- Closes: REQ-UI-020.
- Files: all 8 `proposed:src/ui/screens/*Screen.tscn` (focus neighbours), `proposed:src/ui/screens/*Screen.gd`, `docs/evidence/M7/keyboard-paths.md` (new).
- Tests (optional; recommended for core logic): none required. Suggested: `tests/unit/ui/test_scenes_smoke.gd::test_req_ui_020_every_screen_works_with_keys_only`.
- Acceptance: `keyboard-paths.md` lists each screen, each action of GDD section 7.3 and the key used, each marked "works" after a playtest with simulated key input.
- Evidence: `keyboard-paths.md`.
- MCP: runtime simulated input tools for each key; `editor_get_console`.
- Risk: focus is lost after a modal closes. Action: each screen grabs focus in `show_state`.

#### S7-06 Full run and final contrast check

- Goal: A scripted bot run from Title to Run End over 5 strata logs no error and no warning. The contrast and text tests pass.
- Closes: REQ-UI-018, REQ-UI-019.
- Files: `tests/unit/ui/test_full_run.gd`, `src/dev/DemoDriver.gd`, `tests/unit/ui/test_ui_kit.gd`, `docs/evidence/M7/full-run.txt` (new).
- Tests (optional; recommended for core logic): `tests/unit/ui/test_full_run.gd::test_req_ui_018_scripted_five_strata_run_clean`. Keep `tests/unit/ui/test_ui_kit.gd` and `tests/unit/ui/test_ui_text_is_font_safe.gd` green (suggested: `tests/unit/ui/test_ui_kit.gd::test_req_ui_019_contrast_tests_pass_in_final_gate`).
- Acceptance: `full-run.txt` (the console log of a `--demo --seed=7` run to Run End) has no `SCRIPT ERROR`, `ERROR:` or `WARNING:` line. `bash scripts/gates.sh g1 M7` exits 0.
- Evidence: `full-run.txt`, `sweep.txt` (final).
- MCP: `game_start` with `--demo --seed=7`; `editor_get_console` saved to `full-run.txt`.
- Risk: the bot loses stratum 1 and the run is short. Action: try seeds until the bot wins all 5 strata. Record the seed in the demo file.

#### S7-07 Web export

- Goal: The Web export builds, opens in a browser, starts a run and saves. Dev drivers are not in the build.
- Closes: REQ-UI-021; R-31.
- Files: `export_presets.cfg` (exclude `src/dev/*`), `src/ui/presenters/LaunchOptions.gd` (`--demo` only in the dev build), `scripts/export_web.sh`, `docs/evidence/ui-021-web-export.md` (new), `docs/evidence/M7/web-export.txt` (new).
- Tests (optional; recommended for core logic): none. This row is manual.
- Acceptance: `bash scripts/export_web.sh` exits 0. In a browser, a run starts, the page reloads, and Continue restores the run.
- Evidence: `web-export.txt` (the export output), `docs/evidence/ui-021-web-export.md` (browser, date, steps, result).
- MCP: none for the export (headless with `GODOT_MCP_RUNTIME=0`).
- Risk: the save rename fails in browser storage. Action: test it in this slice. If it fails, write directly with a backup copy and record the ruling.

#### S7-08 Feel pass

- Goal: Tune the values of the juice table of ART_BIBLE section 12 with the owner's notes from the M5 demo. Add the light shafts (ART_BIBLE section 4.6: dither bands in `current`, from the top left, fading with depth), the screen transitions and the shake tuning. The depth dim and the tunnel vision stay as built in M5. REQ-ART-011 and REQ-ART-012 stay closed in M5.
- Closes: none.
- Files: `proposed:src/ui/presenters/JuiceTable.gd`, `proposed:src/ui/components/LightShafts.tscn`, `proposed:assets/sprites/fx/` (light shaft bands, `script` art), `proposed:scripts/art/` (the band script), `proposed:src/ui/screens/Shell.gd` (`Fade` and the transitions), `src/ui/tutorial/AbyssBackdrop.tscn`, `docs/ASSET_REGISTRY.md` (section 11 rows only), `docs/BUILD_NOTES.md`.
- Tests (optional; recommended for core logic): none required.
- Acceptance: the light shafts, the transitions and the shake follow the motion and shake toggles. `python3 -I scripts/art/palette_lock.py assets/sprites` passes. `bash scripts/gates.sh g1 M7` exits 0.
- Evidence: `feel.md` (each changed value, old and new), `light-shafts.png`.
- MCP: scene tools; `runtime_set_property` for the toggles; runtime screenshots.
- Risk: tuning has no end. Action: change only the values that the owner named at the M5 demo, plus the three extras. Park other ideas in BUILD_NOTES.

#### S7-09 Evidence screenshots and the v1 tag command

- Goal: One 1280x720 screenshot per screen, linked from the demo file. Write the `v1` tag command for the owner in the demo file. The builder does not tag.
- Closes: REQ-UI-022.
- Files: the 8 `docs/evidence/M7/screen-<id>.png` files, `docs/evidence/ui-022-screenshots.md` (new), `docs/BUILD_NOTES.md`.
- Tests (optional; recommended for core logic): none. This row is manual.
- Acceptance: the 8 files exist at 1280x720. `docs/evidence/ui-022-screenshots.md` lists them. `bash scripts/gates.sh g2 M7` exits 0.
- Evidence: the screenshots, `ui-022-screenshots.md`, `mcp-audit.txt`.
- MCP: `game_start` and the runtime screenshot tool for each screen.
- Risk: the tag goes on the wrong commit. Action: the builder does not tag. The demo file gives the command `git tag v1 <merge commit>`. The owner runs it after the merge.

### M7 gate checklist

- [ ] G0: `bash scripts/gates.sh g0 M7` exits 0.
- [ ] G1: `bash scripts/gates.sh g1 M7` exits 0 after each slice.
- [ ] Take the 8 runtime screenshots `docs/evidence/M7/screen-<id>.png` (section 1.7).
- [ ] G2: `bash scripts/gates.sh g2 M7` exits 0, with every polish line of [GATES.md](GATES.md) section 4.3: full 5-stratum run, bot win bands, contrast and text tests, keyboard paths, evidence screenshots, Web export.
- [ ] G3: the owner plays the demo and replies `continue`.

**Evidence list.** `docs/evidence/M7/tests.txt`, `docs/evidence/M7/mcp-audit.txt`, `docs/evidence/M7/sweep.txt`, `docs/evidence/M7/full-run.txt`, `docs/evidence/M7/keyboard-paths.md`, `docs/evidence/M7/web-export.txt`, `docs/evidence/M7/feel.md`, `docs/evidence/M7/light-shafts.png`, the 8 `docs/evidence/M7/screen-<id>.png` files, `docs/evidence/ui-021-web-export.md`, `docs/evidence/ui-022-screenshots.md`, `docs/evidence/M7/g2.txt`.

**DEMO GATE.** After G2 passes, the builder writes `docs/demo/M7.md` from the [DEMO.md](DEMO.md) template and STOPS until the owner replies `continue`.

Demo script (the full game):

- Do the reset step of [DEMO.md](DEMO.md) section 2.1 (a fresh profile). Press F5.
- Play lesson 1, then a full run with keys only (no mouse). Expected: each screen works with keys.
- Listen. Expected: card, slide, pick-up, reveal, blackout, surface and stamp sounds. Each stratum has its own ambient loop.
- Dive. Expected: light shafts from the top left that fade with depth, and screen transitions between screens.
- In Settings, turn motion off and screen shake off. Expected: no particles, no slam, no shake, no light shaft motion.
- In Settings, set music to 0 and SFX to half. Quit and start again. Expected: the volumes stay.
- In Settings > Credits. Expected: the music credit line (or "Known issues" says the music files are missing).
- Win or lose the run. On Run End, spend an Archive Pick. Expected: the tool shows as unlocked in the next run's trays.
- Open `docs/evidence/ui-021-web-export.md`. Optional: run `bash scripts/export_web.sh` and open the build in a browser.
- Open the 8 screenshots from the demo file links.
- If all steps work, reply `continue`. Then the owner (not the builder) merges the M7 pull request and runs the tag command from the demo file.

## If a milestone is blocked

| Blocker | Action | Who |
| :--- | :--- | :--- |
| Godot 4.7.2 is missing or the wrong version (`gates.sh` exits 2) | Stop. Tell the owner the exact `TOOL MISSING` line. | Owner installs it ([SETUP.md](SETUP.md)) |
| The Godot MCP Toolkit does not connect | Stop. Do not hand-write scenes to work around it in M3 to M5. Report which SETUP check fails. | Owner |
| The Sprite Fusion MCP is not logged in | Stop the art slice. Do other slices of the milestone that need no art. | Owner logs in |
| The credit cap is reached or not set | Stop at the credit cap. List the sprites not made. | Owner sets or raises the cap |
| Music files are missing | Build the "no music" path. Do not stop. List it under "Known issues". | Owner adds the files |
| Web export templates are missing | Stop S7-07. Do the other M7 slices. | Owner installs the templates |
| A rule in GDD or SPEC conflicts with the locked rules or a DECISIONS record | Stop. Quote both texts. Do not choose. | Owner |
| The same gate fails 3 times with different fixes | Stop. Give the three fixes and the gate output. | Owner |
| The sweep cannot hit a band | Stop after 3 different tuning changes. Give the numbers. | Owner |
| The existing suite is red before any change | Stop. List the red tests. Do not change code to make them green. | Owner |
| An action outside the repo, or an irreversible command, is needed | Stop. Describe the command and why. | Owner |
| The owner does not reply to a demo | Wait. Do not start the next milestone. | Owner |
