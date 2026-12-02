# 0002: Hidden relic tiles

- Status: Accepted
- Date: 2026-12-02

## Context

Locked section 3 says the Mystery Treasure Tile "shows tier dots only". The player can read the tier of each tile before a pick. This removes the risk of a Salvage play. It also makes Sonar weak, because Sonar then reveals only the points.

## Decision

- Unopened relic tiles all look the same: a rock with something glittering. No dots show.
- The game rolls the tier when it generates the trench. The roll is seeded.
- Salvage with X lower than the hidden dots reveals the tier. The tile stays. The turn is spent.
- Sonar reveals tier, identity and exact points of the X nearest hidden tiles ahead. Level II reveals X+2 tiles and gives +1 Power Cell for a 4-dot or 5-dot find.
- Tier odds by zone (A Shallows, B Mid, C Deep, D Floor) are a data resource. The balance sweep tunes them.
- Points per tier do not change. Every carried relic still costs -1 movement and -1 O2 per turn.

## Consequences

- The tile sprite set needs one hidden-relic look. It needs no dot variants.
- Training lesson 1 is rewritten for hidden tiles.
- Tools Ping and Loaded Dice work on hidden tiles (spec section 9).

## Supersedes

[Locked rules](../core-rules-mvp-constraints.md), section 3 (Mystery Treasure Tile) and section 2 (Salvage and Sonar, Level I and Level II text).
