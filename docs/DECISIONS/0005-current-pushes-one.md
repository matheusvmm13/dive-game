# 0005: Ocean Current always pushes 1 tile

- Status: Accepted
- Date: 2026-12-02

## Context

Locked section 3 says an Ocean Current pushes the diver 1 tile in the arrow direction. The old snapshot added a strength parameter. A stronger current pushed more than 1 tile.

## Decision

- An Ocean Current always pushes the diver 1 tile in the arrow direction.
- The strength parameter is removed from the tile data and from the code.
- The tool Hydro Anchor flips the direction of a current within 4 tiles. It does not change the push distance.

## Consequences

- This record confirms the locked text. It removes the extra from the old snapshot.
- Trench data has no current strength field.
- Tests check a push of exactly 1 tile.

## Supersedes

[Locked rules](../core-rules-mvp-constraints.md), section 3 (Ocean Current). The locked text stays valid. This record removes the old extra only.
