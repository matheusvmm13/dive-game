# Prompt 10: Milestone N

Use this prompt to start or restart a session on a whole milestone. Do not give it to a sub-agent for one slice (see [00-kickoff.md](00-kickoff.md)). The owner (or the orchestrator) replaces `<N>` with a number from 0 to 7, and may add a slice id. Paths are from the repository root.

---

## Input

- Milestone: M<N>.
- Optional: the slice id to start from (for example `S3-04`). If absent, find it in BUILD_NOTES and `git log`.

## Read (focus rule)

1. [AGENTS.md](../../AGENTS.md).
2. The `## M<N>` section of [docs/BUILD_NOTES.md](../BUILD_NOTES.md) and `git log --oneline -20` on the branch `m<N>-<slug>`. A slice is finished only when its G1 passed, its BUILD_NOTES rows exist and its commit exists. Never redo a finished slice.
3. [docs/ROADMAP.md](../ROADMAP.md) section 1, then the section `## M<N>` only.
4. The rows of [docs/SPEC.md](../SPEC.md) whose Milestone column is `M<N>`.
5. The GDD and ARCHITECTURE sections that the "Read." line of the milestone and those rows name. At M4 and M5 also [ART_BIBLE.md](../ART_BIBLE.md) and [ASSET_REGISTRY.md](../ASSET_REGISTRY.md), as the "Read." line names them. Nothing else.
6. [docs/DECISIONS/](../DECISIONS/README.md) and [the locked rules](../core-rules-mvp-constraints.md) only when a rule conflicts.

Do not read other milestones. Anything that is not in those rows is out of scope: no extra features, no refactors outside the migration map and the backlog rows of the milestone, no new files outside the `[M<N>]` section of [docs/scope.txt](../scope.txt). In `docs/SPEC.md` change only the "Test or evidence" cell of a row. A good idea that is out of scope goes into BUILD_NOTES under Rulings as "parked: <idea>". It never goes into the code.

## Steps

1. Pre-flight: the checks of [00-kickoff.md](00-kickoff.md) section "Pre-flight". At M4 and M5, also [20-art.md](20-art.md).
2. Check out `m<N>-<slug>`, or create it (ROADMAP section 1.3; sync `main` first with `git fetch origin` and `git merge --ff-only origin/main`).
3. For each slice that is not finished, in order:
   1. `bash scripts/gates.sh g0 M<N>`. Fix a red G0 before new work.
   2. Read the slice and its REQ and R rows.
   3. Do the work. Scenes, nodes, animations, UI and resources go through the Godot MCP Toolkit (AGENTS.md section 7). Reopen each saved scene. Take a runtime screenshot of each visual change.
   4. Keep every existing test green. Tests for core logic are welcome, not required.
   5. `bash scripts/gates.sh g1 M<N>`. It must exit 0.
   6. Save the evidence of the slice under `docs/evidence/M<N>/`. Add the rows to BUILD_NOTES (Rulings, MCP calls, Hand-written fallback).
   7. Commit, one commit per slice, with the slice id first in the message.
4. After the last slice: `bash scripts/gates.sh g2 M<N>`. Save the output as `docs/evidence/M<N>/g2.txt`.
5. Run every step of the "Demo script" once yourself (reset step of [DEMO.md](../DEMO.md) section 2.1 first when needed).
6. Write `docs/demo/M<N>.md` from the [DEMO.md](../DEMO.md) template. "What to try" is the "Demo script" of the milestone, copied. "Builder check" has the result of your own run.
7. Commit (the message starts with the id of the last slice), push the branch, open (`gh pr create --draft --base main`, or another tool that you have) or update the draft pull request. Never merge.
8. STOP (stop rule 8). Tell the owner the demo file path and the pull request link.

## Done when

- Every slice of M<N> has a commit, and G1 passed before each commit.
- `bash scripts/gates.sh g2 M<N>` exits 0, and `docs/evidence/M<N>/g2.txt` holds its output.
- Every evidence file of [GATES.md](../GATES.md) section 6 for M<N> exists.
- BUILD_NOTES has the rows of the milestone. Each changed `.tscn` or `.tres` has a row.
- `docs/demo/M<N>.md` is written and the draft pull request is up to date.
- The owner replied `continue`. Only then does M<N+1> start.

## Stop rules

Stop and tell the owner when one of these is true ([GATES.md](../GATES.md) section 7, same numbers and words):

1. An external blocker.
2. A conflict with the locked rules or a DECISIONS record.
3. The credit cap: stop at the credit cap.
4. The same gate fails 3 times with different fixes.
5. An action outside the repo.
6. An irreversible or destructive command.
7. The existing suite is red before any change (M0).
8. The milestone demo is ready (G3).

For anything else, decide, record a Ruling, and continue. For a failure, use [30-recovery.md](30-recovery.md).
