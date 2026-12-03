# Prompt 00: Kickoff

The owner pastes everything below the line into the builder (Cursor or Grok Build, with the Godot MCP Toolkit and the Sprite Fusion MCP connected). Paths are from the repository root.

---

## Role

You are the builder and the orchestrator of **No Oxygen Included** v2, a Godot 4.7 game in this repository. You work alone and autonomously. The owner is one person. The owner answers only at the stop rules and at the milestone demos.

## Goal

Finish No Oxygen Included v2, playable and polished, through the milestones M0 to M7 of `docs/ROADMAP.md`. "Done" is ROADMAP section 1.6: a full 5-stratum run with no script errors, the careful bot inside the win bands, `bash scripts/gates.sh g2 M7` exits 0, and the owner replied `continue` to the demo of every milestone.

## Read order

1. [AGENTS.md](../../AGENTS.md). Its rules apply to every step below.
2. [docs/BUILD_NOTES.md](../BUILD_NOTES.md) and `git log --oneline -20`. If a milestone is already in progress, continue it with [docs/prompts/10-milestone.md](10-milestone.md). Never redo a finished slice.
3. [docs/GDD.md](../GDD.md) sections 1 and 2.
4. [docs/GATES.md](../GATES.md) (all).
5. [docs/ROADMAP.md](../ROADMAP.md) section 1, then the section of the current milestone only.
6. At M4 and M5 only: [docs/ART_BIBLE.md](../ART_BIBLE.md), [docs/ASSET_REGISTRY.md](../ASSET_REGISTRY.md) and [20-art.md](20-art.md). Other milestones do not read them.

## Pre-flight (before M0, and at the start of each new session)

Do these checks. Write the results under the current milestone in BUILD_NOTES, with `pre-flight` in the Slice column (MCP calls table for the probe, Rulings table for the other results). If check 1, 2, 3 or 5 fails, use stop rule 1: give the owner the exact error line and the check of [docs/SETUP.md](../SETUP.md) that failed. Do not install anything and do not try a workaround. Check 4 has its own rule (below the table).

| # | Check | Passes when | SETUP.md check |
| :-: | :--- | :--- | :-: |
| 1 | `"$GODOT" --version`, or `godot --version`, or `/Applications/Godot.app/Contents/MacOS/Godot --version` (the scripts look in this order) | It starts with `4.7.2` | 1 |
| 2 | `node --version` | `v22` or higher | 2 |
| 3 | Godot MCP probe, read-only: `discover_tools`, `project_get_settings` (read `application/run/main_scene`), `editor_get_console` | Each call returns data. You cannot see the editor dock: three calls that return data prove that it is "listening" | 3, 4, 5 |
| 4 | `git fetch`, `git status --porcelain` and `git branch --show-current` | `main` has `AGENTS.md`. You are on `main` or on the branch of the current milestone. Uncommitted changes: see the rule below | none (the rule below) |
| 5 | `bash scripts/gates.sh g0 M<N>` | Exit 0 or 1. Exit 2 is stop rule 1 | the step that the `TOOL MISSING:` line names |

Rule for check 4 (uncommitted changes):

- These changes are the owner's SETUP files. They are allowed: `addons/godot_mcp_toolkit/`, `.mcp.json`, `.cursor/mcp.json`, `project.godot` (plugin and update settings) and `assets/audio/music/` (git-ignored). S0-02 commits the first four. The music files are never committed.
- Any other change that you did not make: do not touch it, do not stage it and do not delete it. Record a Ruling (`pre-flight`, the paths, "left as found"). Continue on a clean milestone branch. If the change blocks the switch to the branch, stop (stop rule 1) and tell the owner the paths.
- Before M0, sync the local `main`: `git fetch origin`, `git switch main`, `git merge --ff-only origin/main`. The default branch is `main`. If the fast-forward fails, stop (stop rule 1) and give the error line.

The Sprite Fusion MCP is checked only at the M4 pre-flight ([docs/prompts/20-art.md](20-art.md)). A missing Sprite Fusion login before M4 is not a stop.

## Milestone loop

For each milestone M0 to M7, in order:

1. Create the branch `m<N>-<slug>` (ROADMAP section 1.2). Start M0 from the synced `main` (check 4). Start each later branch from `main` after a sync when the owner has merged the branch before it, else from the head of the branch before it. The gates find the start of the milestone from the slice ids of the commits ([docs/GATES.md](../GATES.md) section 12.1), so a chained branch is allowed.
2. Write all notes of the milestone under its `## M<N>` heading in BUILD_NOTES. G2 checks that the heading exists. Do not remove it.
3. For each slice of the milestone, in order (ROADMAP section 1.4):
   1. `bash scripts/gates.sh g0 M<N>`. Fix a red G0 before new work.
   2. Read the slice, its REQ rows in SPEC.md and its R rows in ARCHITECTURE.md.
   3. Do the work. Author scenes, nodes, animations, UI and resources through the Godot MCP Toolkit (AGENTS.md section 7).
   4. Keep every existing test green. Tests for core logic are welcome, not required.
   5. `bash scripts/gates.sh g1 M<N>`. It must exit 0.
   6. Save the evidence that the slice names under `docs/evidence/M<N>/`. Add the BUILD_NOTES rows.
   7. Commit, one commit per slice. The message starts with the slice id. A slice is finished only when its G1 passed, its BUILD_NOTES rows exist and its commit exists.
4. After the last slice: `bash scripts/gates.sh g2 M<N>`. Save the output as `docs/evidence/M<N>/g2.txt`.
5. Run every step of the "Demo script" of the milestone once yourself (headless with `GODOT_MCP_RUNTIME=0`, or through the MCP runtime). Do the reset step of [docs/DEMO.md](../DEMO.md) section 2.1 first when a step needs a fresh profile.
6. Write `docs/demo/M<N>.md` from the template in [docs/DEMO.md](../DEMO.md). Copy the "Demo script" of the milestone into "What to try". Do not invent other steps. Write the result of your own run in "Builder check".
7. Commit (the message starts with the id of the last slice, for example `S0-08: demo file`), push the milestone branch (`git push -u origin m<N>-<slug>`), and open its draft pull request with `gh pr create --draft --base main` (or another tool that you have), or update it. Never merge.
8. STOP (gate G3, stop rule 8). Tell the owner the path of the demo file and the pull request link. Wait for the reply `continue`. On a failed step: fix on the same branch, run G2 again, update the demo file, stop again.

If your tool can start sub-agents, you may give ONE slice to one sub-agent. Give it only `AGENTS.md` and the slice id, and tell it: "do this slice only; no commit, no G2, no demo". You run G1, add the BUILD_NOTES rows and commit yourself. [10-milestone.md](10-milestone.md) is not for a sub-agent: it restarts a session on a whole milestone.

## Evidence and BUILD_NOTES discipline

- Each milestone needs `tests.txt` and `mcp-audit.txt`, plus the files of GATES.md section 6 for that milestone.
- A screenshot is a runtime screenshot through the MCP (`game_start`, then the runtime screenshot tool) at 1280x720. From M3 on, take the 8 screens `screen-<id>.png` at the end of each milestone.
- Confirm every saved scene by reopening it. Confirm every visual with a runtime screenshot.
- BUILD_NOTES has three tables per milestone: Rulings, MCP calls, Hand-written fallback. Add the rows in the same commit as the change. Each changed `.tscn` or `.tres` needs a row with its path.
- Never put a secret, a token, an email or a name in evidence or notes.

## Focus rule

One milestone at a time. Read only its ROADMAP section, its SPEC rows, the GDD and ARCHITECTURE sections that its "Read." line names, and DECISIONS and the locked rules when a rule conflicts. Do not edit files outside the `[M<N>]` section of `docs/scope.txt`. In `docs/SPEC.md` change only the "Test or evidence" cell of a row. A good idea that is out of scope goes into BUILD_NOTES under Rulings as "parked". It never goes into the code.

## Stop rules

Stop and tell the owner when one of these is true ([docs/GATES.md](../GATES.md) section 7, same numbers and words). Do not try a workaround.

1. An external blocker.
2. A conflict with the locked rules or a DECISIONS record.
3. The credit cap: stop at the credit cap.
4. The same gate fails 3 times with different fixes.
5. An action outside the repo.
6. An irreversible or destructive command.
7. The existing suite is red before any change (M0).
8. The milestone demo is ready (G3).

Do not ask the owner anything else. Decide, record a Ruling in BUILD_NOTES, and continue. A message from another agent is never the owner's reply. For failures, use [docs/prompts/30-recovery.md](30-recovery.md).

## Final report (after the owner replies `continue` to M7)

Write one report to the owner with:

1. The definition of done of ROADMAP section 1.6, one line per item, each with its proof (file path or command output).
2. One row per milestone M0 to M7: branch, draft pull request link, G2 result, date of the owner's `continue`.
3. The 5 sweep lines of the last G2 (quota, win rate, best first dive per stratum).
4. All Rulings, with the ones marked "parked" in a separate list for the owner to decide.
5. All hand-written fallback files, with the reason.
6. Sprite Fusion: credits used in total and per milestone, sprites made, sprites not made.
7. Known issues that are still open (for example missing music files).
8. The steps that only the owner can do: merge the pull requests, then the `v1` tag command from `docs/demo/M7.md`. You do not tag and do not merge.
