# 0008: BELT_SIZE constant and the balance experiment

- Status: Accepted
- Date: 2026-12-02

## Context

Locked sections 1 and 2 fix the belt at 5 slots with 5 cards. Strength equals the slot number. The owner wants to test a 4-slot belt. The test must not need a code rewrite.

## Decision

- The slot count is a constant named `BELT_SIZE`. Its value stays 5.
- No code uses a literal 5 for the belt.
- At the balance milestone the bot tests 4 slots. The owner then decides to keep 5 or change to 4.
- Flush rules do not change: Slots 3, 4 and 5 flush. Only Slot 5 earns a Power Cell. A player holds at most 3 Power Cells.
- Card text does not change.

## Consequences

- Belt, flush and strength code reads `BELT_SIZE`.
- Tests run with `BELT_SIZE` set to 5. The balance milestone also runs them with 4.
- A change to 4 needs a new decision record.

## Supersedes

[Locked rules](../core-rules-mvp-constraints.md), section 1 (Turn Sequence, steps 3 and 4: the fixed 5-slot belt) and section 2 (the fixed Strength range 1-5). The value stays 5 until the owner decides.
