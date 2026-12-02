# Prompt 30: Recovery

Use this prompt when something fails, or when a session starts with no memory of the work. The limits come from [docs/GATES.md](../GATES.md) section 8. Paths are from the repository root.

---

## Input

- The milestone M<N> and the slice id, if known.
- The failure: the gate output, the test name, the MCP call, or "lost context".

## Case 1: a gate fails

1. Read every `FAIL:` line and the indented detail lines under it. Fix the first failing check first.
2. Make one fix. Run the same gate again.
3. Record each fix that you try in BUILD_NOTES (a Rulings row: what you changed and why).
4. A fix that did not work does not count again. Do not try the same fix twice.
5. After 3 different fixes for the same check, stop (stop rule 4). Give the owner the 3 fixes and the last gate output.
6. Exit code 2 (`TOOL MISSING:`): 0 retries. Stop (stop rule 1) with the exact line and the [docs/SETUP.md](../SETUP.md) step.
7. Never make a gate weaker to make it pass: no change to `scripts/gates.sh`, the CI workflow or a test assertion to hide a failure. That needs the owner ([GATES.md](../GATES.md) section 10).

## Case 2: a flaky test

A test fails, then passes with no change.

1. Run the suite 1 more time to confirm.
2. Record the test name and both results in BUILD_NOTES.
3. Fix the flaky test in the same slice (for example a fixed seed, a temp folder for `user://`, no wall-clock time).
4. If it stays flaky after 3 different fixes, stop (stop rule 4).

## Case 3: an MCP call fails

1. Retry the same call 2 times at most.
2. Read the editor console (`editor_get_console`) and the error text. Check that the editor is open and the dock says "listening". Call `discover_tools` for the tool group.
3. If the MCP has no tool for the change: hand-write the `.tscn` or `.tres`, run `godot --headless --import` with `GODOT_MCP_RUNTIME=0`, reopen the scene through the MCP, and log the file under "Hand-written fallback" in BUILD_NOTES with the reason.
4. If the MCP is not connected at all: stop (stop rule 1). In M3 to M5, do not hand-write scenes to work around a missing connection.
5. A Sprite Fusion call fails: add a ledger row for it anyway (Accepted: no). Then follow [20-art.md](20-art.md).

## Case 4: a stuck builder

You made 3 attempts at the same problem, and none worked.

1. Stop. Do not start a 4th attempt and do not change the plan of the slice.
2. Tell the owner: the problem in one line, the 3 attempts, the last output, and the file you think is the cause.
3. Commit nothing that is broken. Leave uncommitted work as it is. Never run `git reset --hard`, `git stash drop`, `git clean` or a force-push.

## Case 5: lost context

A new session, a context reset, or you do not know what is done.

1. Re-read [AGENTS.md](../../AGENTS.md).
2. Read the `## M<N>` section of [docs/BUILD_NOTES.md](../BUILD_NOTES.md).
3. Run `git branch --show-current`, `git status` and `git log --oneline -20`. A slice is finished only when all three are true: its G1 passed, its BUILD_NOTES rows exist, and its commit exists (one commit per slice, message starts with the slice id). Never redo a finished slice. A slice with work but no commit is not finished: go to step 5.
4. Check for `docs/demo/M<N>.md`. If it exists and the owner has not replied `continue`, you are at gate G3: wait.
5. Uncommitted changes: run G1. If G1 passes and the changes match the next slice, finish that slice. Otherwise stop and describe the changes to the owner. Do not delete them.
6. Continue with [10-milestone.md](10-milestone.md) from the first slice that is not finished.

## Done when

The gate that failed exits 0, or you have stopped with a stop rule and told the owner what [GATES.md](../GATES.md) section 7 asks for.

## Stop rules

Same numbers and words as [GATES.md](../GATES.md) section 7:

1. An external blocker.
2. A conflict with the locked rules or a DECISIONS record.
3. The credit cap: stop at the credit cap.
4. The same gate fails 3 times with different fixes.
5. An action outside the repo.
6. An irreversible or destructive command.
7. The existing suite is red before any change (M0).
8. The milestone demo is ready (G3).
