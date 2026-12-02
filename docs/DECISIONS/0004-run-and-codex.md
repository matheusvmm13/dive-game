# 0004: Run of 5 strata, Archive Picks, Codex

- Status: Accepted
- Date: 2026-12-02

## Context

Locked section 1 describes single levels with X dives each. A blackout on the last dive ends the run, with RETRY LEVEL or NEW LEVEL. The game has no long goal and no memory between runs.

## Decision

- A run is 5 strata: Shallows, Streets, Tunnels, Foundations, Vault. Depth in tiles is 10, 14, 18, 18, 18. Dives are 3, 3, 3, 4, 4.
- The balance sweep sets the quota per stratum. The careful-bot win targets are 90% or more, about 75%, 65%, 55% and 45%.
- Lasting upgrades carry to the next stratum. Tools do not carry.
- A lost stratum ends the run. There is no retry level. A seed can be entered on purpose.
- The run autosaves at the start of each dive, at the Sorting Bench, at stratum end and on quit. A quit during a dive restores the start of that dive with the same seed.
- The Codex holds lore only. It unlocks by discovery.
- Archive Picks: 1 pick per 2 new relic types found (at most 7), plus 1 pick for the first clear of stratum 3 and 1 for the first clear of stratum 5. That is 9 picks, one for each locked tool. The player spends each pick at the Run End screen to unlock a tool. No AP are spent.

## Consequences

- The game needs a run save, a profile save and a Codex screen.
- The Run End screen shows AP banked, relics found, Codex entries and the seed.

## Supersedes

[Locked rules](../core-rules-mvp-constraints.md), section 1 (Level Structure and the END RUN options) and section 4 (progression economy).
