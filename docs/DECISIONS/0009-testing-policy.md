# 0009: Testing policy

- Status: Accepted
- Date: 2026-12-02

## Context

An older document set required test-driven development (TDD). Every change began with a failing test. A gate failed when the test count fell below a measured baseline. This suits pure rules. It does not suit scenes, art and audio. A screenshot proves a layout better than a test does. The owner is one person and wants fewer documents and fewer rules.

## Decision

- Tests are welcome for core logic: `src/core`, `src/data` and saves. Write them when they help.
- There is no TDD requirement. No test must fail first. No gate counts tests. No gate checks a baseline.
- Existing tests stay green. A test of a legacy UI screen may be deleted together with that screen.
- Evidence for scenes, UI, art and audio is an MCP runtime screenshot plus the owner demo. The demo is gate G3 in [GATES.md](../GATES.md), section 5.
- Balance and difficulty are gated by bot sweeps from M6. See [GATES.md](../GATES.md), section 4.2.
- A REQ "Done when" line that asks for a test of a pure UI, art or audio rule means this evidence instead.
- A "Done when" line that tests core logic does not change.
- The traceability check for core areas gives a warning, not a failure.

## Consequences

- [SPEC.md](../SPEC.md) lists a "Test or evidence" column. A `NEW:` test name is a suggestion for core logic.
- The `scripts/check_docs.sh` check still fails when an `exists` or `change` row names a test file that is not on disk.
- A builder may skip a test for core logic. The builder then gives another proof in the slice notes.
- The old TDD overview is deleted. Git history keeps it.

## Supersedes

The TDD rule in the old `src/core/README.md` and the test-count gate in the old document set. It does not amend the [locked rules](../core-rules-mvp-constraints.md).
