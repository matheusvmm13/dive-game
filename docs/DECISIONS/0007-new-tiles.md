# 0007: New tiles

- Status: Accepted
- Date: 2026-12-02

## Context

Locked section 3 lists six tile types. Five strata need more variety. The new tiles must add no new currency and no AI opponent.

## Decision

- **Sealed Case:** not a relic. A Salvage play with X of 2 or more opens it. It gives +1 Power Cell, uses no Backpack Slot and causes no drain. It becomes Empty Sand. It appears once in strata 2-4 and twice in the Vault.
- **Silt Cloud (Streets):** Sonar cannot read a relic tile inside it.
- **Cable Snag (Tunnels):** entering costs 1 extra movement every time. It never clears.
- **Toxic Pocket (Foundations):** crossing or stopping costs -2 O2.
- The Vault has no new hazard. It mixes all tiles and adds the 5-dot hoard.

## Consequences

- The tile data and the tile sprite set grow by four entries.
- The tool Charge Pick clears a Cable Snag within 1 tile at no movement cost.
- Each new tile needs a plain tooltip and a shape plus colour cue.

## Supersedes

[Locked rules](../core-rules-mvp-constraints.md), section 3 (Trench Tiles and Terrain). This record adds tiles. It removes none.
