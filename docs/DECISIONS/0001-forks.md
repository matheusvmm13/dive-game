# 0001: Forks kept in generated trenches

- Status: Accepted
- Date: 2026-12-02

## Context

The locked rules do not list forks in section 3 (Trench Tiles) or section 1 (structure). Forks exist in the old snapshot. The owner asked to keep them. Forks teach route choice and give the player a route decision in a trench.

## Decision

Generated trenches keep forks. A fork is a split in the route. The player picks one branch. Training lesson 3 (fork) teaches this. Training is in the Title menu.

## Consequences

- The trench generator keeps making forks.
- The GDD lists forks in the tile table (see spec section 10).
- Tests must cover fork generation with a seed.
- Forks add no new rule to the turn order or to the drain formula.

## Supersedes

[Locked rules](../core-rules-mvp-constraints.md), section 3 (Trench Tiles and Terrain) and section 1 (Game Structure). This record adds forks. It removes no locked text.
