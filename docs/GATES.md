# Gates

This file defines the gates G0 to G3, the stop rules and the evidence. [ROADMAP.md](ROADMAP.md) says when to run each gate. `scripts/gates.sh` runs G0, G1 and G2. The owner runs G3.

## 1. Summary

| Gate | When | Command | Who |
| :-: | :--- | :--- | :--- |
| G0 | At the start of each slice and before each commit | `bash scripts/gates.sh g0 M<N>` | Builder (script) |
| G1 | When a slice is done | `bash scripts/gates.sh g1 M<N>` | Builder (script) |
| G2 | When a milestone is done | `bash scripts/gates.sh g2 M<N>` | Builder (script) |
| G3 | After G2 of each milestone | The owner plays the demo and replies `continue` | Owner (blocking) |

Each gate includes the gates before it: G1 runs G0, G2 runs G1.

The milestone argument is `M0` to `M7`. If it is absent, the script reads `$MILESTONE`, then the branch name `m<N>-<slug>`. G2 fails with no milestone.

| Exit code | Meaning | Builder action |
| :-: | :--- | :--- |
| 0 | All checks passed. `WARN:` and `SKIP:` lines are allowed. | Continue. |
| 1 | One or more `FAIL:` lines. | Fix and run the gate again (section 8). |
| 2 | A required tool is missing: `TOOL MISSING: godot (install Godot 4.7.2 and set GODOT)`, or `TOOL MISSING: python3` when an art script exists (G1 checks 3 and 4). Exit 2 wins over exit 1. The script runs every check that needs no Godot first, so the `FAIL:` lines before it are also real. | Stop (section 7, external blocker). |

Every line of the script output starts with `PASS:`, `FAIL:`, `WARN:`, `SKIP:` or `TOOL MISSING:`, or it is an indented detail line under a FAIL. `SKIP:` is used only for an art check whose script is not built yet (G1 checks 3 and 4). The last line is a summary.

The script exports `GODOT_MCP_RUNTIME=0` before any Godot call. The Godot MCP Toolkit runtime autoload then never starts in a gate run.

The script finds Godot in this order: `$GODOT`, `godot` on `PATH`, `/Applications/Godot*.app/Contents/MacOS/Godot`. `scripts/run_tests.sh` and `scripts/export_web.sh` find Godot in the same way (the shared function `find_godot` in `scripts/gate_lib.sh`) and set `GODOT_MCP_RUNTIME=0` themselves. You can run them directly. When they find no Godot, they print `TOOL MISSING: godot (install Godot 4.7.2 and set GODOT)` and exit 2.

## 2. G0: the slice start gate

Command: `bash scripts/gates.sh g0 M<N>`. Who: the builder, at the start of each slice and before each commit.

| # | Check | Passes when | Fails when | Needs Godot |
| :-: | :--- | :--- | :--- | :-: |
| 1 | `bash scripts/check_docs.sh` | It exits 0 | It exits 1. Its lines show under `docs:`. | no |
| 2 | Core purity grep | No script in `src/core` has `extends Node`, `Node2D`, `Node3D`, `Control`, `CanvasItem`, `CanvasLayer`, `Container`, `Resource`, `Sprite2D`, `TileMapLayer`, `Label`, `Button`, `Panel`, `Window` or `Viewport` | One script has it. The file and line show under `core:`. | no |
| 3 | `GODOT_MCP_RUNTIME=0` in the scripts (backlog R-01) | `scripts/run_tests.sh`, `scripts/export_web.sh` and the CI workflow file (when present) set it | One file does not set it | no |
| 4 | `bash scripts/arch_lint.sh M<N>`, when the file is present | It exits 0, or the milestone is before M3 | It exits 1 at M3 or later. Its lines show under `arch:`. | no |
| 5 | Godot version | `godot --version` starts with `4.7.2` | Another version | yes |
| 6 | `bash scripts/run_tests.sh` | The full existing suite is green: "All tests passed", no script error, no ignored script | Any failing test, parse error or ignored test file. The last 30 lines show under `tests:`. | yes |

While `scripts/arch_lint.sh` is absent, G0 prints a WARN and goes on. In G2 the script runs with `--final`: a screen scene that is still missing fails, and (from M5) a painter that is still in `src/ui/draw/` or `src/ui/tutorial/chrome/` fails. Section 12 has the rules.

## 3. G1: the slice done gate

Command: `bash scripts/gates.sh g1 M<N>`. Who: the builder, when a slice is done and before its commit.

G1 runs all G0 checks, then these:

| # | Check | Passes when | Fails when |
| :-: | :--- | :--- | :--- |
| 1 | `bash scripts/scope_guard.sh M<N>`, when the file is present | Every changed path is inside the milestone scope | A path is outside the scope |
| 2 | Traceability scan (WARN only) | Always passes. It counts the core-area REQ rows with a milestone up to the current one that have no existing test path in SPEC.md and no test function named `req_<area>_<nnn>` in `tests/`. It prints one line: `WARN: traceability: N core rows have no test yet (optional): <first ids>`, or a PASS line when N is 0. Core areas: LOOP, BELT, CARD, TILE, RELIC, BENCH, TOOL, RUN, SAVE. Without `python3` it prints a WARN and skips. | Never fails. |
| 3 | Palette lock, from M4: `python3 -I scripts/art/palette_lock.py assets/sprites` ([ART_BIBLE.md](ART_BIBLE.md) section 13) | It exits 0: every pixel of every PNG is one of the 16 colours or alpha 0. Before slice S4-01 builds the script, the line is `SKIP: ... not built yet`. | It exits with any other code. Its lines show under `art:`. |
| 4 | Art audit, from M4: `python3 -I scripts/art/art_audit.py` | It exits 0: names, folders and sizes match, no partial alpha. Before the script exists, the line is `SKIP: ... not built yet`. | It exits with any other code. Its lines show under `art:`. |

Checks 3 and 4 use the function `art_check` in `scripts/gate_lib.sh`. A SKIP happens only while the script file does not exist. Once the file exists, the check always runs: a gate never gets weaker. `scripts/test_guardrails.sh` tests this.

Owner policy: tests are optional. They are recommended for core logic (`src/core`, `proposed:src/data`, saves). UI, scenes, art and audio need no tests. Their proof is an MCP runtime screenshot and the owner demo. The existing suite must stay green (G0 check 6). A test of legacy UI may go only with the UI that it tests.

## 4. G2: the milestone gate

Command: `bash scripts/gates.sh g2 M<N>`. Who: the builder, after the last slice of the milestone. Save the output as `docs/evidence/M<N>/g2.txt`.

### 4.1 Checks

G2 runs all G1 checks, then these:

| # | Check | Passes when | Fails when |
| :-: | :--- | :--- | :--- |
| 1 | Milestone known | `M0` to `M7` is given or found | No milestone |
| 2 | Evidence files | Each file of section 6 for the milestone exists and is not empty | A file is missing or empty |
| 3 | `docs/BUILD_NOTES.md` is current | It has the heading `## M<N>`. From M1: that section also has at least one filled table row (a row with no placeholder text such as `<...>` or `TODO`). | The heading is missing, or (from M1) the section has no filled row |
| 4 | `docs/SPRITE_FUSION_LEDGER.md` exists | The file exists | The file is missing |
| 5 | Balance sweep | Before M6: always (the numbers print as WARN lines, informational). From M6: section 4.2. | From M6: a rate outside its band, a first-dive haul not below the quota, or a line that cannot be parsed |
| 6 | Web export | `bash scripts/export_web.sh` builds `build/web/index.html` | At M7 only: the build fails. Before M7 a failure is a WARN (the export templates may be missing). |
| 7 | Polish checklist | At M7 only: section 4.3 | At M7: one polish line fails |

The script cannot check that the ledger has a row for every request. The review checks that.

### 4.2 Sweep bands (from M6)

The sweep runs once per stratum: `GODOT_MCP_RUNTIME=0 "$GODOT" --headless -s scripts/balance_sweep.gd -- --seeds=300 --stratum=<n>`. `SWEEP_SEEDS` changes the seed count for a quick local run. G2 of record uses 300.

The script reads the first line that starts with `stratum <n>:`. It takes `quota Q`, `win rate W%` and `best first dive B` from it. Slice S6-01 makes the sweep print this format. Today the sweep prints the same line with the prefix `level <n>:` (see the header and `_report` in `scripts/balance_sweep.gd`).

| Stratum | Accepted band (GDD 10.2) | Also |
| :--- | :-: | :--- |
| 1 Shallows | 90-100% | B is below Q |
| 2 Streets | 70-80% | B is below Q |
| 3 Tunnels | 60-70% | B is below Q |
| 4 Foundations | 50-60% | B is below Q |
| 5 Vault | 40-50% | B is below Q |

If the script cannot parse a line, it prints a FAIL with the raw lines (from M6). The builder fixes the sweep output format, not the gate.

Before M6, G2 runs the current sweep with `--level=0` to `--level=3` and prints each summary line as a WARN. These numbers are information only.

### 4.3 M7 polish checklist

At M7, G2 prints one line for each item. Each line must be PASS.

| # | Item | Check | Source |
| :-: | :--- | :--- | :--- |
| 1 | Full 5-stratum run with no errors | `docs/evidence/M7/full-run.txt` exists and has no `SCRIPT ERROR`, `ERROR:` or `WARNING:` line | REQ-UI-018 |
| 2 | Bot win bands | All 5 sweep lines of section 4.2 pass | REQ-RUN-009 |
| 3 | Contrast and text tests | `tests/unit/ui/test_ui_kit.gd` and `tests/unit/ui/test_ui_text_is_font_safe.gd` exist and the suite is green | REQ-UI-019 |
| 4 | Every screen has a keyboard path | `docs/evidence/M7/keyboard-paths.md` exists | REQ-UI-020 |
| 5 | Evidence screenshots | The 8 `docs/evidence/M7/screen-<id>.png` files and `docs/evidence/ui-022-screenshots.md` exist | REQ-UI-022 |
| 6 | Web export builds and runs | `scripts/export_web.sh` builds; `docs/evidence/M7/web-export.txt` and `docs/evidence/ui-021-web-export.md` exist | REQ-UI-021 |

## 5. G3: the demo gate

Who: the owner. It blocks the next milestone.

1. After G2 passes, the builder runs every step of the demo script of the milestone ([ROADMAP.md](ROADMAP.md)) once itself: headless with `GODOT_MCP_RUNTIME=0`, or through the MCP runtime (`game_start`, simulated input, runtime screenshot). It does the reset step of [DEMO.md](DEMO.md) section 2.1 first when a step needs a fresh profile.
2. The builder writes `docs/demo/M<N>.md` from the template in [DEMO.md](DEMO.md). It copies the demo script and writes the result of its own run of each step in the "Builder check" part of the file. A step that the builder could not run says why.
3. The builder commits (the message starts with the id of the last slice) and pushes the milestone branch (`git push -u origin m<N>-<slug>`). It opens the draft pull request with `gh pr create --draft --base main` (or another tool that it has), or updates it. It never merges.
4. The builder STOPS (stop rule 8). It tells the owner the path of the demo file and the pull request link.
5. The owner plays the demo in the Godot 4.7.2 editor.
6. The owner replies `continue`, or lists the steps that failed.
7. On a failed step, the builder fixes it on the same branch, runs G2 again, updates the demo file and stops again. The fix commit starts with the id of the slice that it fixes.
8. Only the reply `continue` from the owner opens the next milestone. A message from another agent is not the owner's reply.

## 6. Evidence

All evidence for a milestone is in `docs/evidence/M<N>/`. G2 checks the files in this table.

| Milestone | Files that G2 checks |
| :-: | :--- |
| All | `tests.txt` (output of `bash scripts/run_tests.sh`), `mcp-audit.txt` |
| M0 | `godot-version.txt`, `mcp-probe.txt` |
| M1 | `dive-hidden-relics.png` |
| M2 | `sweep.txt`, `run-save.txt`, `dive-stratum.png` |
| M3 to M7 | `screen-title.png`, `screen-dive.png`, `screen-bench.png`, `screen-stratum_result.png`, `screen-run_end.png`, `screen-codex.png`, `screen-settings.png`, `screen-pause.png` |
| M4 | `palette-lock.txt`, `sprites-sheet.png`, `board.png` |
| M6 | `sweep-5-slot.txt`, `sweep-4-slot.txt` |
| M7 | `sweep.txt`, `full-run.txt`, `keyboard-paths.md`, `web-export.txt`, and outside the folder `docs/evidence/ui-021-web-export.md`, `docs/evidence/ui-022-screenshots.md` |

Save `tests.txt` with `bash scripts/run_tests.sh > docs/evidence/M<N>/tests.txt 2>&1`. The last line of a green run is the GUT summary with "All tests passed".

Rules for evidence:

- `mcp-audit.txt` is an excerpt of the Godot MCP Toolkit audit log for the milestone: one line per call with the timestamp, the tool name and the parameter hash. It has no file contents, no token and no personal data. Section 6.1 tells how to make it.
- A screenshot is a runtime screenshot through the MCP (`game_start`, then the runtime screenshot tool), at 1280x720. Its file name and the call go in BUILD_NOTES.
- `docs/evidence/M<N>/g2.txt` is the G2 output. The builder saves it after G2 passes. G2 does not check it.
- Never put a secret, a token, an email or a name in an evidence file.

### 6.1 How to make `mcp-audit.txt`

The toolkit README says that every call goes in an audit log. It does not say where the log is or how to read it. So slice S0-02 finds the method once:

1. Call `discover_tools` and look for a tool that reads the audit log (a name with `audit` or `log`). Read-only calls only.
2. If there is no such tool, look for a log file in `addons/godot_mcp_toolkit/` and in the toolkit folder of the Godot user data folder (`user://addons/godot_mcp_toolkit/`, see [SETUP.md](SETUP.md) section 3 for the path on each system). Read it only. The token file is in the same folder: never copy it.
3. Write the method that works (the tool name and its parameters, or the file path and the line format) in the M0 Rulings of BUILD_NOTES and in [SETUP.md](SETUP.md) section 3.

Each milestone then exports the calls of that milestone with that method. One line per call: `<timestamp> <tool name> <parameter hash>`. Remove every other field. Never copy file contents, a token or a parameter value.

If S0-02 finds no tool and no readable log file, the builder writes `mcp-audit.txt` from the MCP calls table of its own `## M<N>` section in BUILD_NOTES:

- The first line is `source: BUILD_NOTES MCP calls table (the toolkit audit log is not readable)`.
- Then one line per row: `<date> <tool name> <parameter hash>`. The parameter hash is the first 12 hex characters of `printf '%s' '<What cell of the row>' | shasum -a 256`.

If the milestone made no MCP call, the file has the source line and the line `no MCP calls in M<N>`. The file is then not empty, and G2 check 2 can pass.

## 7. Stop rules

The builder stops and tells the owner when one of these is true. It does not try a workaround. This table is the one list of stop rules. AGENTS.md, ROADMAP.md section 1.8 and the prompts in `docs/prompts/` copy the column "Stop rule" with the same numbers and the same words.

| # | Stop rule | Examples | What the builder tells the owner |
| :-: | :--- | :--- | :--- |
| 1 | An external blocker. | No MCP connection, a missing login (also `gh auth status` fails when the builder opens the pull request), no Godot 4.7.2 binary (`gates.sh` exit 2), no Sprite Fusion credits, missing Web export templates | The exact error line and the [SETUP.md](SETUP.md) step |
| 2 | A conflict with the locked rules or a DECISIONS record. | A GDD or SPEC line asks for a rule that the locked rules forbid and no DECISIONS record amends | Both texts, quoted, with their files |
| 3 | The credit cap: stop at the credit cap. | The next Sprite Fusion request would pass the cap. Or the cap is not set and the first batch of slice S4-06 is done. The first batch of S4-06 (the 4 anchors: 1 relic, 1 tool art, 1 prop, 1 ledge; ASSETS.md section 5.3) is the only work that runs before the cap is set. After it, the builder writes the credits used into [ASSETS.md](ASSETS.md) section 5.5 and stops until the owner approves the anchors on `docs/evidence/M4/board.png` and sets the cap there. | Credits used, sprites made, sprites not made |
| 4 | The same gate fails 3 times with different fixes. | G1 fails on the same check after 3 different changes | The 3 fixes and the last gate output |
| 5 | An action outside the repo. | Installing software, changing system settings, writing outside the repository folder (the Godot `user://` folder in a playtest is allowed) | The action and why it is needed |
| 6 | An irreversible or destructive command. | `git push --force`, a push to `main`, a merge, deleting a branch, `rm -rf` outside `build/`, deleting the user's save files, a tag | The command and why it is needed |
| 7 | The existing suite is red before any change (M0). | `run_tests.sh` fails on the code as found, before the builder changed anything | The red tests. The builder does not change game code to make them green. |
| 8 | The milestone demo is ready (G3). | G2 passed and the demo file is written | The path of the demo file and the draft pull request link |

At M0 the builder changes no game code (`src/`). A new M0 test that finds a real rule gap, or a layer check that finds a violation in today's code, is not committed red. The builder records it in the M0 Rulings of BUILD_NOTES as `moved to M1: <gap, test name>`. The fix and the test go to M1. M1 reads these rows first.

Music files that are missing are not a stop. The builder builds the "no music" path and lists it under "Known issues".

## 8. Retry limits

| Case | Limit | Then |
| :--- | :--- | :--- |
| A gate check fails | 3 different fixes for the same check | Stop (rule 4) |
| The same fix twice | Not allowed. A fix that did not work does not count again. | Try a different fix |
| A test fails, then passes with no change (flaky) | Run it 1 more time to confirm. Record it in BUILD_NOTES. | Fix the flaky test in the same slice. If it stays flaky after 3 fixes, stop. |
| `gates.sh` exits 2 | 0 retries | Stop (rule 1) |
| The sweep misses a band (M6) | 3 different tuning changes | Stop with the numbers (rule 4) |
| An MCP call fails | 2 retries of the same call | Check the editor console. Then use the hand-written fallback (logged in BUILD_NOTES) or stop (rule 1). |

## 9. Rulings

A ruling is a decision that the builder makes alone (section 10). The builder records each ruling in [BUILD_NOTES.md](BUILD_NOTES.md) in the "Rulings" table, in the same commit as the change.

| Column | Content |
| :--- | :--- |
| Date | `YYYY-MM-DD` |
| Slice | For example `S2-03` (the milestone is the `## M<N>` heading). Use `pre-flight` for a pre-flight result. |
| Ruling | The decision in one sentence |
| Why | The reason in one sentence |
| Cost if wrong | What breaks or must be redone if the owner disagrees |

The three BUILD_NOTES tables all start with the columns `Date` and `Slice`: Rulings (`Date | Slice | Ruling | Why | Cost if wrong`), MCP calls (`Date | Slice | Tool | What | Evidence file`) and Hand-written fallback (`Date | Slice | File | Why the MCP could not`). Each slice adds at least one row. A slice with no decision adds a Rulings row `done: <result in one line>`.

The owner can reverse a ruling at any demo. A reversed ruling gets a new row; the old row stays.

## 10. What the builder may decide alone, and what it must ask

| The builder may decide alone (and records a ruling when it changes behaviour) | The builder must ask the owner |
| :--- | :--- |
| Private names and file splits inside a slice | A change to the ID, rule, status or milestone of a SPEC row (these never change). `docs/SPEC.md` is in the scope of every milestone, but only the "Test or evidence" cell of a row may change (when a test moves). The builder changes it in the same commit and runs `check_docs.sh`. `scope_guard.sh` fails on a change to any other cell. |
| Splitting a slice into two sessions | A change to the locked rules or a DECISIONS record (never edit the locked rules) |
| The test structure, and which optional tests to write | A sacred rule of GDD (turn order, drain formula, no shop, no AI opponents, Archive or Scrap) |
| A layout detail inside the scene tree of ARCHITECTURE.md section 3d | The belt size (DECISIONS 0008) |
| The defaults that ARCHITECTURE.md section 6 marks "designer's call" | The Sprite Fusion credit cap |
| A hand-written `.tscn` or `.tres` when the MCP has no tool for it (logged as "Hand-written fallback") | A new addon, a new dependency or a toolkit update |
| A small placement or tuning rule that a test needs (logged as a ruling) | Deleting a test that is not a test of deleted legacy UI |
| Deleting the tests of legacy UI together with that UI | Any item of the stop rules (section 7) |
| | A change to CI, branch rules or the gate script that makes a gate weaker |

## 11. What the gates cannot prove

| Gap | Why a script cannot prove it | What covers it |
| :--- | :--- | :--- |
| The builder used the Godot MCP Toolkit for scenes and resources | A file looks the same when written by hand. `arch_lint.sh` checks only the outcome (named nodes, no node trees in code, a BUILD_NOTES line for each changed scene). | `docs/evidence/M<N>/mcp-audit.txt` (audit log excerpt), the "MCP calls" and "Hand-written fallback" lists in BUILD_NOTES, and the owner opening scenes in the editor at the demo |
| Visual quality (look, readability, pixel crispness, story in the props) | Tests check sizes, palette and contrast, not taste | Runtime screenshots in the evidence and the owner demo |
| Fun and feel (tension, pacing, the greed-versus-air choice) | The bot win rates are only a proxy | The owner demo of each milestone, mainly M6 and M7 |
| Audio quality and mix | Tests check that each event plays, not how it sounds | The owner demo at M7 |
| The Web build in a real browser | The script builds it but cannot open a browser | `docs/evidence/ui-021-web-export.md` (a human records the result) and the owner demo |
| A test asserts the right rule | A test can pass and still assert the wrong rule | The SPEC row text, code review in the pull request, and the owner demo |
| The ledger has a row for every Sprite Fusion request | The script sees only the file | The review of the pull request against the Sprite Fusion account history |

## 12. Guardrails

A guardrail is a rule that keeps the builder inside its task. Only a script can enforce a rule. A prompt only advises.

### 12.1 The guardrails

| Guardrail | Type | Where it runs | What it checks |
| :--- | :--- | :--- | :--- |
| Locked rules file is unchanged | Enforced by script | G0 (`check_docs.sh` hash), G1 (`scope_guard.sh`) | The hash of `docs/core-rules-mvp-constraints.md` matches. No scope section allows that file or its hash file. |
| Milestone scope | Enforced by script | G1 (`scripts/scope_guard.sh M<N>`) | Each changed path (against the start of the milestone, plus untracked files) matches a glob of the `[M<N>]` section of `docs/scope.txt`. Paths under `assets/audio/music/` (the owner's local music files) are skipped. |
| Start of the milestone (base ref) | Enforced by script | `scope_guard.sh` and `arch_lint.sh` (function `milestone_base` in `scripts/gate_lib.sh`) | The base is the newest commit on HEAD whose subject does not start with `S<N>-`. Every commit of milestone N starts with a slice id of milestone N: also the commit of the demo file (the id of the last slice) and a fix after a failed demo step (the id of the slice that it fixes). So the base is the commit that the milestone branch started from, also when the branch is chained on the unmerged branch of the milestone before it. If every commit on HEAD is a slice commit, the base is the merge-base with the default branch. A base-ref argument overrides both. |
| SPEC rows | Enforced by script | G1 (`scope_guard.sh`) | When `docs/SPEC.md` changed, each REQ row has the same ID, Rule, Status and Milestone cells as at the base. No row is added or removed. Only the "Test or evidence" cell may change. |
| Layers: `src/core` has no Node, Control or Resource base | Enforced by script | G0 (core purity grep) | Section 2, check 2 |
| MCP scene outcome | Enforced by script | G0 from M3 (`scripts/arch_lint.sh M<N>`), G2 with `--final` | Section 12.2 |
| No painters after M5 | Enforced by script | G2 from M5 (`arch_lint.sh --final`) | `src/ui/draw/` and `src/ui/tutorial/chrome/` have no `.gd` file (a small `BeltDeck.gd` may stay) |
| `GODOT_MCP_RUNTIME=0` in scripts | Enforced by script | G0 | Section 2, check 3 |
| Palette lock and art audit | Enforced by script from M4 | G1 (`art_check` in `scripts/gate_lib.sh`) | Section 3, checks 3 and 4. `SKIP` only while the script file does not exist. |
| Evidence files exist and are not empty | Enforced by script | G2 | Section 6. The script checks the file, not what it says. |
| The builder used the MCP for scenes and resources | Advisory only (the outcome is enforced) | Owner demo, review | The `mcp-audit.txt` excerpt, the BUILD_NOTES lists and the owner opening scenes in the editor |
| Every evidence screenshot is a runtime screenshot | Advisory only | Owner demo, review | The BUILD_NOTES row of the screenshot call |
| Prompts, AGENTS.md and the stop rules (section 7) | Advisory only | The builder reads them | Nothing. The scripts above are the only enforcement. |
| `addons/godot_mcp_toolkit/` is not edited | Enforced by script from M1 | G1 | Only the `[M0]` section allows the folder (plugin install). |

There is no gate CI workflow and no PR template. The existing `.github/workflows/tests.yml` runs the suite only. The builder runs `bash scripts/gates.sh` locally and pastes its output in the draft pull request.

### 12.2 What `arch_lint.sh` checks

It prints `arch_lint: inactive before M3` before M3. From M3 it fails when:

| Rule | Fails when |
| :-: | :--- |
| (a) | A screen of the Screens table of ARCHITECTURE.md section 3d (from M5 also a component of the Components table) has a `.tscn` that lacks a named node of its table row. With `--final` (G2): the `.tscn` does not exist. A slice gate lets a scene be missing, because the scenes come slice by slice. |
| (b) | A script under `src/ui/screens/` or `src/ui/components/` builds nodes in code: `Control.new()`, `Label.new()`, `Button.new()`, `TextureRect.new()` (and the other UI classes), `_draw(` or `@tool`. `PackedScene.instantiate()` is allowed. |
| (c) | A `.tscn` or `.tres` (outside `addons/`) changed, and its path is not in a row of the "MCP calls" or "Hand-written fallback" table under `## M<N>` in `docs/BUILD_NOTES.md`. |

A script cannot prove who made a `.tscn`. These rules check the result that MCP scene authoring gives: named nodes, no node tree in code and a log line for each file.

### 12.3 MCP evidence rule

- Each milestone saves `docs/evidence/M<N>/mcp-audit.txt`. It is an excerpt of the toolkit audit log: timestamp, tool name and parameter hash for each call. It has no file contents. Section 6.1 tells how to make it.
- Every evidence screenshot is a runtime screenshot taken through the MCP (`game_start`, then the runtime screenshot tool).
- Tool use itself is proven only by the audit excerpt and the owner demo. A script can check that the excerpt exists and is not empty. It cannot check that the excerpt is true.

### 12.4 Test the guardrails

`bash scripts/test_guardrails.sh` tests `scope_guard.sh`, `arch_lint.sh` and `gate_lib.sh` in a temporary git repo (one pass case and one violation for each rule, chained milestone branches, the SPEC row check, the BUILD_NOTES row check). It also runs `run_tests.sh` and `export_web.sh` with a fake `godot` to check that they find Godot and set `GODOT_MCP_RUNTIME=0`. It needs no network and no Godot. Run it after any change to `scripts/scope_guard.sh`, `scripts/arch_lint.sh`, `scripts/gate_lib.sh`, `scripts/run_tests.sh`, `scripts/export_web.sh` or `docs/scope.txt`.
