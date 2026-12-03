# No Oxygen Included: Game Design Document (v2)

Codename: Trench Shift. Engine: Godot **4.7.2**, GDScript, GUT 9.7.1. Date: 2026-12-02.

**Authority.** The [locked rules](core-rules-mvp-constraints.md) win over everything. The [decision records](DECISIONS/README.md) amend the locked rules. This GDD comes next. Then [SPEC.md](SPEC.md), then [ROADMAP.md](ROADMAP.md), then the concept images. The old snapshot is only in git history. Do not build from it.

**How to read the rules.** Each testable rule is one line with a stable ID, a statement and a "Done when" check. [SPEC.md](SPEC.md) maps each ID to a test. A "designer's call" is a gap that this document fills. Section 11 lists every designer's call. The owner can change them.

**Names.** This document uses the v2 names ([0006](DECISIONS/0006-naming.md)). Section 12 lists the old names.

## 1. Pitch and pillars

**Pitch.** You are a diver for the Archive. The Archive is a surface settlement. It rebuilds knowledge of "the Before". You dive through 5 strata of a drowned city. You recover relics: objects from about 1995-2015. Each relic you carry costs air. Each turn is a small puzzle on a 5-slot belt of cards. You go deeper for better relics, or you go home with what you have.

| Item | Value |
| :--- | :--- |
| Title | No Oxygen Included |
| Codename | Trench Shift |
| Genre | Single-player, turn-based, push-your-luck roguelite |
| Platforms | PC and Web |
| Base resolution | 1280x720 (16:9) |
| Input | Mouse first. Full keyboard control. No gamepad, no touch in v1 |
| Session | 8-12 minutes per stratum. 45-60 minutes per run |

| Pillar | Meaning | Rules that serve it |
| :--- | :--- | :--- |
| 1. Greed versus air | Each relic you carry costs 1 O2 per turn and 1 movement. You decide when to turn back. | Drain formula, hidden tiers, Lost Loot |
| 2. A puzzle every turn | Slot position is card strength. A used card goes back to Slot 1. You plan the belt. | Belt, flush, Power Cells, tools |
| 3. A world you piece together | Relics and strata tell the story of the Before. There is no dialogue. | Codex, flavor lines, backdrops and props |

**Sacred rules.** These never change without the owner:

- No AI opponents.
- No shop. Archive Points (AP) are the only metric. There is no currency to spend.
- Turn order: drain, boost/tool, action or flush, belt shift, tile trigger.
- Drain is `1 + relics carried`.
- Archive or Scrap choice at the Sorting Bench.

**Out of scope for v1:** multiplayer, daily seeds, leaderboards, gamepad, touch, voices, endless mode, ascensions, enemies, shops, other languages, achievements, trench mutators.

## 2. Player experience

| Moment | What the player does | What the player feels |
| :--- | :--- | :--- |
| Dive start | Reads the belt and the trench. Picks a first card. | Calm. A plan forms. |
| Find a hidden relic | Tries Salvage, or scans with Sonar first. | Curiosity. "Is it a 1 or a 4?" |
| Carry relics | Watches O2 drop faster with each relic. | Tension. Greed against air. |
| Turn back | Uses Tow Cable or Propellers up. | Relief or regret. |
| Blackout | Loses the carried relics to Lost Loot at the trench floor. | Loss, and a goal for the next dive. |
| Sorting Bench | Archives relics for AP, or scraps them for tools and upgrades. | A trade-off: points now or power later. |
| Stratum Result | Sees the quota met, or the run end. | Progress or a clean end. |
| Codex | Reads relic flavor and stratum story beats. | A world that grows across runs. |

- A new player learns the core in Training lesson 1 (first launch only).
- A run has 5 strata. A lost stratum ends the run. There is no retry of a stratum.
- The Codex and unlocked tools stay between runs. Nothing else stays.
- Every in-world name has a plain tooltip (for example, "Power Cell: +1 strength for one card").

## 3. Core loop as state machine

### 3.1 Run flow

```mermaid
stateDiagram-v2
    state "Sorting Bench" as SortingBench
    state "Stratum Result" as StratumResult
    state "Run End" as RunEnd
    [*] --> Training: first launch
    [*] --> Title: later launches
    Training --> Title: lesson done or SKIP
    Training --> Training: lesson lost, RETRY LESSON
    Title --> Training: Training
    Title --> Dive: New Run
    Title --> Dive: Continue, dive-start or stratum-end save (resumes at the start of the next dive)
    Title --> SortingBench: Continue, Bench save
    Title --> Codex: Codex
    Codex --> Title: Back
    Title --> Settings: Settings
    Settings --> Title: Back, opened from Title
    Dive --> Pause: Esc with no selection
    Pause --> Dive: Resume
    Pause --> Settings: Settings
    Settings --> Pause: Back, opened from Pause
    Pause --> Title: Quit to Title
    Dive --> SortingBench: surfaced with relics
    Dive --> Dive: blackout or empty surface, dives left
    Dive --> StratumResult: last dive ends without a Bench
    SortingBench --> Dive: Confirm, quota not met, dives left
    SortingBench --> StratumResult: Confirm, quota met or no dives left
    StratumResult --> Dive: stratum won, next stratum
    StratumResult --> RunEnd: stratum lost, or stratum 5 won
    RunEnd --> Title: Done
```

| State | Screen | Enter when | Leave when |
| :--- | :--- | :--- | :--- |
| Title | Title | Game starts (not first launch), or a screen goes back | The player picks a menu item |
| Training | Dive (with coach prompts) | First launch, or Title > Training | Lesson done, or SKIP |
| Dive | Dive | A dive starts | The dive ends (surface or blackout), or Esc |
| Sorting Bench | Sorting Bench | Safe surface with 1 or more relics | Confirm |
| Stratum Result | Stratum Result | The stratum is won or lost | The player presses the one button |
| Run End | Run End | A stratum is lost, or stratum 5 is won | Done |
| Codex | Codex | Title > Codex | Back |
| Settings | Settings | Title > Settings or Pause > Settings | Back (to the screen that opened it) |
| Pause | Pause | Esc in a dive with no selection | Resume, Settings or Quit to Title |

**Blackout.** O2 reaches 0. The dive ends at once. The carried relics drop into Lost Loot at the bottom of the trench. The Sorting Bench does not open.

**Surfacing.** The diver moves from a depth above 0 to Depth 0 (the submarine) with O2 above 0. The dive ends at once. If the backpack has relics, the Sorting Bench opens. If the backpack is empty, the Bench is skipped.

**Lost Loot recovery.** Lost Loot stays on the trench floor for the next dive of the same stratum. The diver can pick it up with Salvage and surface with it. If the diver surfaces with it, the Sorting Bench gets every relic inside it.

**Run flow.** A stratum gives a fixed number of dives. The player must reach the stratum quota in AP.

- Quota met at a Sorting Bench Confirm: the stratum is won at once, even with dives left.
- A dive ends with no dives left and the quota is not met: the stratum is lost. This includes a blackout on the last dive of a stratum.
- A lost stratum ends the run.
- Stratum 5 won: the run is won and ends.

### 3.2 One turn

```mermaid
stateDiagram-v2
    state "1 Drain" as Drain
    state "2 Boost and tool" as Boost
    state "3 Action or flush" as Action
    state "4 Belt shift" as Shift
    state "5 Tile trigger" as Trigger
    [*] --> Drain: turn starts
    Drain --> Blackout: O2 is 0
    Drain --> Boost: O2 above 0
    Boost --> Action: optional step done
    Action --> Surface: diver reaches Depth 0
    Action --> Blackout: O2 is 0
    Action --> Shift: card played or flushed
    Shift --> Trigger
    Trigger --> Surface: push reaches Depth 0
    Trigger --> Blackout: O2 is 0
    Trigger --> Drain: next turn
    Surface --> [*]
    Blackout --> [*]
```

| Step | What happens |
| :--- | :--- |
| 1 Drain | Lose `1 + relics carried` O2. At 0 O2, blackout. |
| 2 Boost and tool (optional) | Spend Power Cells (+1 strength each). Play at most 1 tool. Both are allowed in one turn. |
| 3 Action or flush | Play 1 belt card at strength X, or flush a card from Slot 3, 4 or 5. |
| 4 Belt shift | The used or flushed card goes to Slot 1. The cards to its left move one slot right. |
| 5 Tile trigger | Resolve end-of-turn terrain (Ocean Current push). Then the next turn starts at step 1. |

When the diver surfaces, the dive ends and the rest of the turn does not run.

## 4. Rules

### 4.1 Turn and dive (LOOP)

**REQ-LOOP-001** A turn runs the five steps in this order: drain, boost/tool, action or flush, belt shift, tile trigger. Drain (step 1) runs at the start of every turn, before the player chooses a play. It does not depend on movement: a turn spent on Salvage, Sonar, Rebreather, a flush or a tool still drains. Every turn has one action or one flush, so a turn is never free. Done when: a unit test records the step order of one turn and it equals the list, and a test plays a flush and Sonar (no move) and O2 drops by the drain value in both.

**REQ-LOOP-002** Step 1 drains `1 + relics carried` O2. Each relic inside carried Lost Loot counts as one relic. A relic made drain-free by Ballast Balloon counts as 0. Done when: tests with 0, 1, 3 relics and with carried Lost Loot of 2 relics show drains of 1, 2, 4 and 3.

**REQ-LOOP-003** When O2 reaches 0 at any step, the dive ends at once as a blackout. O2 never goes below 0. Done when: a test drains O2 from 1 to 0 and the dive outcome is blackout with O2 equal to 0.

**REQ-LOOP-004** A move that takes the diver from a depth above 0 to Depth 0 with O2 above 0 is a safe surface. The dive ends at once. Steps 4 and 5 do not run. Done when: a test moves the diver to Depth 0 and the outcome is surfaced and no tile trigger ran.

**REQ-LOOP-005** Each dive starts at Depth 0 with O2 equal to Max O2 (25 plus upgrades), an empty backpack of 3 slots, and the belt in the default order. Done when: a test starts dive 1 and dive 2 and reads these values.

**REQ-LOOP-006** Any legal play is allowed at Depth 0. There is no submarine lock. Done when: a test plays Rebreather and a flush at Depth 0 and both resolve.

**REQ-LOOP-007** A refused action or tool changes no state. Done when: a test tries an illegal play and a deep compare of the dive state before and after shows no change.

**REQ-LOOP-008** On a blackout, every carried relic drops into Lost Loot. The Sorting Bench does not open. Done when: a test blacks out with 2 relics and Lost Loot holds those 2 relics and the run is not in the Bench state.

**REQ-LOOP-009** A trench has at most one Lost Loot. It sits on the bottom tile of the trench. If the bottom tile has a hazard, the hazard stays and Lost Loot sits one tile below it. If a fork ends the trench, Lost Loot sits below the fork. New blackout drops join the existing Lost Loot. Done when: tests cover a plain bottom, a hazard bottom, a fork bottom and two blackouts in a row.

**REQ-LOOP-010** A safe surface with an empty backpack skips the Sorting Bench. Done when: a test surfaces with no relics and the run goes to the next dive or the Stratum Result.

**REQ-LOOP-011** Between dives the trench collapses: every Empty Sand tile vanishes and deeper tiles slide up. All other tiles stay. Done when: a test collapses a trench with 3 Empty Sand tiles and its length drops by 3 and the order of the other tiles is the same.

**REQ-LOOP-012** The trench persists between the dives of one stratum. A new stratum builds a new trench. Lost Loot does not carry to a new stratum. Done when: a test ends a stratum with Lost Loot on the floor and the next stratum's trench has no Lost Loot.

**REQ-LOOP-013** After a dive ends, the next dive starts when the stratum has dives left and its quota is not met. Done when: a test of a 3-dive stratum runs dives 1, 2 and 3 in order and stops after dive 3.

**REQ-LOOP-014** Early win: when a Sorting Bench Confirm takes the stratum AP to the quota or above, the stratum is won at once, even with dives left. Done when: a test meets the quota on dive 2 of 3 and the stratum state is won.

**REQ-LOOP-015** When the last dive of a stratum ends and the quota is not met, the stratum is lost. This covers a blackout on the last dive and a Confirm below quota on the last dive. Done when: tests for both cases show the stratum state lost and the run state ended.

### 4.2 Belt and Power Cells (BELT)

**REQ-BELT-001** The belt slot count is the constant `BELT_SIZE`. Its value is 5. No code uses a literal 5 for the belt ([0008](DECISIONS/0008-belt-size.md)). Done when: a grep finds no literal belt size in the belt, flush and strength code, and the tests pass with `BELT_SIZE` equal to 5.

**REQ-BELT-002** A card's strength X is its slot number plus the Power Cells spent on it this turn. Done when: a test plays Slot 3 with 2 Power Cells and X equals 5.

**REQ-BELT-003** Each dive starts with the belt in this order: Slot 1 Tow Cable, Slot 2 Rebreather, Slot 3 Salvage, Slot 4 Sonar, Slot 5 Propellers. Done when: a test reads the belt at the start of every dive.

**REQ-BELT-004** Belt shift: the played or flushed card goes to Slot 1. The cards that were to its left move one slot right. The cards to its right do not move. Done when: a test plays Slot 4 and the new order equals the expected list.

**REQ-BELT-005** Flush: the player can flush the card in Slot 3, 4 or 5 to Slot 1 without its effect. Slots 1 and 2 cannot flush. A flush spends no Power Cells. Done when: tests flush Slots 3, 4 and 5 and refuse Slots 1 and 2.

**REQ-BELT-006** Only the Slot 5 flush earns +1 Power Cell. A flush of Slot 3 or 4 earns none. At the Power Cell cap, a Slot 5 flush still shifts the belt and the Power Cell is lost. Done when: tests check the Power Cell count after each flush, also at the cap.

**REQ-BELT-007** The player holds at most 3 Power Cells. Each +1 Power Cell Slot upgrade raises the cap by 1. Done when: a test gains 5 Power Cells with no upgrade and holds 3, and holds 4 with one upgrade.

**REQ-BELT-008** Power Cells are spent only in step 2. Each gives +1 strength to the card played in step 3. The only limit is the number held. Done when: a test spends 3 Power Cells in one turn and X rises by 3.

**REQ-BELT-009** Power Cells carry between the dives of one stratum. A new stratum and a new run start with 0 Power Cells (designer's call). Done when: a test ends dive 1 with 2 Power Cells and starts dive 2 with 2, and the next stratum starts with 0.

**REQ-BELT-010** At the balance milestone the balance sweep also runs with `BELT_SIZE` equal to 4 and reports both results. The owner decides. A change to 4 needs a new decision record. Done when: the sweep report has one table for 5 slots and one for 4 slots.

**REQ-BELT-011** A shorter belt (Training lessons with 3 or 4 cards) flushes only the slots it has. A 3-card belt can flush Slot 3 only and earns no Power Cell. A 4-card belt can flush Slots 3 and 4 and earns no Power Cell. Done when: tests flush each slot of a 3-card and a 4-card belt and the Power Cell count stays the same.

### 4.3 Cards (CARD)

Card text is fixed by locked section 2 and amended for hidden relics by [0002](DECISIONS/0002-hidden-relics.md). Section 5.1 has the full card table.

**REQ-CARD-001** Propellers Level I: move up to `X - weight` tiles up or down, minimum 1 when X is above 0. Weight is the relics carried plus the Thermal Vent penalty from the previous turn (+1 for each vent entered). Moving 0 tiles is legal. Done when: tests with 0, 2 and 4 relics at X equal to 3 give budgets 3, 1 and 1, and a test with 0 relics after a vent at X equal to 3 gives 2.

**REQ-CARD-002** Propellers Level II: ignore weight. Move up to X tiles up or down. Done when: a test with 3 relics at X equal to 4 gives a budget of 4.

**REQ-CARD-003** Salvage Level I pick-up: pick up the relic on the current tile when its dots are X or less and a Backpack Slot is free. The tile becomes Empty Sand. Done when: a test picks up a 2-dot relic at X equal to 2 and the tile is Empty Sand.

**REQ-CARD-004** Salvage on a hidden relic with X lower than its dots: the tier is revealed, the tile stays, and the turn is spent (the card goes to Slot 1 and steps 4 and 5 run). Done when: a test plays Salvage at X equal to 2 on a hidden 4-dot tile and the tile shows tier 4, the relic is still on the tile and the belt shifted.

**REQ-CARD-005** Salvage is refused, with a message and no turn spent, in these cases: a revealed relic with dots above X, and any relic (hidden or revealed) when the backpack is full. A hidden relic that is too heavy with a full backpack is refused for the full backpack and stays hidden (designer's call). Done when: tests try each case; the play is refused, the message shows ("Backpack is full" or the strength reason), the belt does not shift and the tile stays hidden.

**REQ-CARD-006** Salvage Level I drop: drop 1 carried relic onto the current Empty Sand tile for +X O2, up to Max O2. The relic stays on that tile with its tier shown. Done when: a test drops a relic at X equal to 3 and O2 rises by 3 (capped) and the tile holds the relic.

**REQ-CARD-007** Salvage Level II: pick up when dots are X+2 or less. A pick-up of a relic with 4 or more dots also draws 1 tool. The drop gives +X+2 O2. Done when: tests pick up a 4-dot relic at X equal to 2 with a tool draw, and drop for X+2 O2.

**REQ-CARD-008** Rebreather Level I: +X O2, up to Max O2. Done when: a test at O2 20 of 25 with X equal to 4 gives 24, and with X equal to 7 gives 25.

**REQ-CARD-009** Rebreather Level II: +X O2 and the next turn ignores the relic part of the drain. The base drain of 1 stays. Done when: a test with 2 relics plays Rebreather II and the next drain is 1.

**REQ-CARD-010** Sonar Level I: reveal the tier, identity and exact points of the X nearest hidden relic tiles ahead. "Ahead" is deeper along the route. Already revealed tiles are not counted. Done when: a test with 4 hidden tiles below plays Sonar at X equal to 2 and the 2 nearest are revealed with tier, identity and points.

**REQ-CARD-011** Sonar Level II: reveal X+2 tiles. If a 4-dot or 5-dot tile is revealed, gain +1 Power Cell. Done when: a test reveals a 5-dot tile with Sonar II and the Power Cell count rises by 1.

**REQ-CARD-012** Tow Cable Level I: pull the diver up to X tiles up. It ignores weight. It costs 1 O2 per tile actually moved. A Brittle Coral smash costs a pull point but no O2. Done when: a test pulls 3 tiles and O2 drops by 3, and a pull through coral costs one pull point and no O2 for the smash.

**REQ-CARD-013** Tow Cable Level II: pull up to X+2 tiles up. It costs 1 O2 per 2 tiles moved, rounded up. Done when: tests pull 3 tiles for 2 O2 and 4 tiles for 2 O2.

**REQ-CARD-014** A Tow Cable pull may never take the last O2. A pull whose cost is equal to or more than the current O2 is refused. Done when: a test at O2 3 refuses a 3-tile Level I pull and accepts a 2-tile pull.

**REQ-CARD-015** Level II is the only card upgrade. It has one step and no branches. A Level II card shows the name with " II" (for example "Tow Cable II") and the Level II text. Done when: a test upgrades Sonar and its name is "Sonar II" and a second upgrade of Sonar is not offered.

### 4.4 Tiles, trench and forks (TILE)

Section 5.2 has the tile table.

**REQ-TILE-001** All unopened relic tiles look the same: a rock with something glittering. No dots show ([0002](DECISIONS/0002-hidden-relics.md)). Done when: a presenter test returns the same badge for hidden tiles of tiers 1 to 5.

**REQ-TILE-002** The generator rolls each relic tile's tier from the zone odds table (section 5.6), with the trench seed. The same seed gives the same tiers. Done when: a test builds the same seed twice and the tier lists are equal, and a 10000-roll test per zone is within 2 percentage points of each odds value.

**REQ-TILE-003** Empty Sand costs 1 movement to cross. It vanishes between dives. Done when: a walk-planning unit test (`tests/unit`, the walk plan tests) moves 3 points over 3 sand tiles and ends 3 tiles deeper, and a collapse test removes every sand tile.

**REQ-TILE-004** Ocean Current: a turn that ends on it pushes the diver exactly 1 tile in the arrow direction. The push stops before Brittle Coral, a Cable Snag (designer's call) or the trench end. A push never chains into a second current. A push onto a Thermal Vent or a Toxic Pocket triggers it. A push to Depth 0 is a safe surface. The tile has no strength field ([0005](DECISIONS/0005-current-pushes-one.md)). Done when: tests cover a plain push, a blocked push, no chain, a vent push and a push to Depth 0.

**REQ-TILE-005** Brittle Coral blocks movement. One extra movement point from the card in play smashes it. It then becomes Empty Sand permanently. A current push does not smash coral. Done when: a test moves 2 points down onto coral and ends on the coral tile with the coral gone.

**REQ-TILE-006** Thermal Vent: entering it (crossing or stopping) restores +2 O2, up to Max O2, and adds +1 weight on the next turn. Standing still does not trigger it again. A vent never goes dormant. Done when: tests cross a vent, stop on a vent, stay on it one more turn and enter it on a second dive.

**REQ-TILE-007** Lost Loot takes 1 Backpack Slot. Pick-up needs Salvage strength equal to or above its highest dot. It counts every relic inside for drain and weight. A Salvage drop from it drops only one relic. Its relics show their tiers and points. A surface with it sends every relic inside to the Sorting Bench. Done when: tests cover pick-up gating, drain, a single drop and the Bench rows.

**REQ-TILE-008** Sealed Case: a Salvage play with X of 2 or more opens it. It gives +1 Power Cell. It uses no Backpack Slot and adds no drain. It then becomes Empty Sand. It appears once per trench in strata 2-4 and twice in the Vault ([0007](DECISIONS/0007-new-tiles.md)). Done when: tests open a case at X equal to 2, refuse it at X equal to 1, and count cases per stratum.

**REQ-TILE-009** Silt Cloud (Streets): Sonar cannot read a relic tile inside it. That tile counts toward X but stays hidden (designer's call). Done when: a test plays Sonar at X equal to 2 with the nearest hidden tile in a cloud and only the second tile is revealed.

**REQ-TILE-010** Cable Snag (Tunnels): entering it costs 1 extra movement every time. A Tow Cable pull pays this extra point as a pull point with no O2 (designer's call). It never clears. Only the tool Charge Pick removes it. Done when: tests enter the same snag twice and pay the extra point each time.

**REQ-TILE-011** Toxic Pocket (Foundations): entering it (crossing or stopping) costs 2 O2. Standing still does not trigger it again (designer's call, same timing as a vent). This loss can cause a blackout. Done when: tests cross a pocket, stop on it and black out on it at 2 O2.

**REQ-TILE-012** A fork is two parallel lanes for a few rows ([0001](DECISIONS/0001-forks.md)). The diver walks one route: the plain tiles plus the lane in use. Depth counts along the route. Sonar, tools that count tiles, and walking see the route only. Done when: a test walks through a fork and the depth of the first tile after the fork equals the plain tiles plus the lane length.

**REQ-TILE-013** The player picks a lane by moving into it from the tile before the fork or from higher up. The lane is locked once the diver is inside the fork. The planner offers both lanes as separate destinations, and the turn carries the lane choice. A lane with no tiles cannot be picked. Done when: tests pick each lane, refuse a lane change inside the fork and refuse an empty lane.

**REQ-TILE-014** Between dives each lane's Empty Sand vanishes on its own. A fork with one empty lane unwraps into the tiles of the other lane. A fork with both lanes empty disappears. The rest of the trench is drawn below the longer lane. Done when: collapse tests cover one empty lane, two empty lanes and unequal lanes.

**REQ-TILE-015** The generator builds the trench from a seed by stitching hand-authored chunks of 2-4 tiles in zones A to D (section 5.7). The same seed always builds the same trench. Done when: a test builds 100 seeds twice each and every pair is equal.

**REQ-TILE-016** Every generated trench has exactly one fork. It is in Zone B. Its two lanes have equal length, so depth equals the display row on a fresh trench. Done when: a test over 100 seeds finds one fork per trench, in depths 5-10, with equal lanes.

**REQ-TILE-017** Trench depth is 10, 14 or 18 tiles. 10 tiles is Zone A plus Zone B. 14 tiles is A plus B plus one trimmed deep chunk (4 tall). 18 tiles is A plus B plus C plus D. For one seed, the first 10 tiles are the same at depth 10, 14 and 18. Done when: a test builds one seed at the three depths and compares the shared tiles.

**REQ-TILE-018** Each signature hazard appears in its own stratum and in the Vault only. Counts per trench: Silt Cloud 3 (covers 3 relic tiles in zones B-C), Cable Snag 2, Toxic Pocket 2, Vault 1 of each. Cable Snag and Toxic Pocket replace Empty Sand tiles in zones B-D. The balance sweep can tune the counts (designer's call). Done when: a test over 100 seeds counts each hazard per stratum.

### 4.5 Relics (RELIC)

**REQ-RELIC-001** The game has 15 relics, 3 per tier. Each relic is data with: name, tier, one flavor line, sprite and tool affinity (section 5.4). Done when: a test loads the relic data and finds 15 entries, 3 per tier, each with all fields.

**REQ-RELIC-002** Points per tier: 1-dot 2-3, 2-dot 4-6, 3-dot 7-10, 4-dot 12-15, 5-dot 18-24. The generator rolls exact points inside the tier range with the seed, after the chunk stitch. Done when: a test over 1000 relics finds every value inside its range and both ends of each range.

**REQ-RELIC-003** Every carried relic costs -1 movement (Propellers Level I) and -1 O2 per turn. Done when: a unit test carries 1, 2 and 3 relics and finds the Propellers budget falls by 1 and the next drain rises by 1 for each relic, and the Dive HUD shows the matching `-N O2/TURN`.

**REQ-RELIC-004** The generator picks a relic's identity at random among the 3 relics of its tier, with the seed. Identity has no rule effect except the tool affinity. Done when: a test over 1000 relics finds all 15 identities and no identity outside its tier.

**REQ-RELIC-005** Sonar reveals a relic's tier, identity and exact points. Ping and Loaded Dice reveal tier and identity only. A Salvage pick-up, or a failed Salvage, reveals the tier (a pick-up also reveals identity). Exact points show only through Sonar, a face-up Lost Loot (it shows its relics' points) and the Sorting Bench. Done when: tests check the known tier, identity and points flags after Sonar, Ping, Loaded Dice, a pick-up, a failed Salvage, a Lost Loot pick-up and the Bench.

**REQ-RELIC-006** In the Vault, the relic tiles of the Zone D jackpot chunk are 5-dot (the 5-dot hoard, designer's call). Done when: a test over 100 Vault seeds finds only 5-dot relics in depths 17-18.

### 4.6 Sorting Bench (BENCH)

Section 5.8 has the tray rules as a table.

**REQ-BENCH-001** The Sorting Bench opens after a safe surface with 1 or more relics. It never opens after a blackout. Done when: tests surface with relics (opens), surface empty (skips) and black out (does not open).

**REQ-BENCH-002** Each relic gets one row. A carried Lost Loot gives one row per relic inside it (designer's call). Done when: a test surfaces with 1 relic and a Lost Loot of 2 and the Bench has 3 rows.

**REQ-BENCH-003** Each relic is Archived or Scrapped. Archive: its points count toward the stratum quota as AP. Scrap: it scores nothing and gives one pick from a tray of 3. The choice can change until Confirm. Done when: a test toggles a relic and the AP preview follows the current choice.

**REQ-BENCH-004** The tray of a 1-2 dot relic offers 3 distinct unlocked Common tools, or fewer if fewer Common tools are unlocked. Option 1 is the relic's affinity tool when it is unlocked; else a random unlocked Common tool. Done when: a test scraps a 2-dot relic and every option is a distinct unlocked Common tool, and with 2 Commons unlocked the tray shows 2.

**REQ-BENCH-005** The tray of a 3-5 dot relic offers up to 3 distinct options from this set: (a) one tool option, (b) +3 Max O2, (c) +1 Power Cell Slot, (d) a Level II upgrade for a card still at Level I (only if one exists). The tool option is always in the tray when it exists. The other places are random among the available options (b) to (d). Passive Suit Modules do not exist ([0003](DECISIONS/0003-remove-modules.md)). Done when: a test over 200 trays finds only options from the set, no repeat inside a tray, the tool option in every tray that has one, and no Level II option when every card is at Level II.

**REQ-BENCH-006** Tools and boosts can repeat across the trays of one bench. The hand can hold copies of one tool, and the hand limit of 3 applies. Only a Level II upgrade for one card cannot be picked for two relics on the same bench. Done when: a test with 3 scrapped relics and only 3 Commons unlocked lets each relic pick a tool, and a test refuses the same Level II pick on two relics.

**REQ-BENCH-007** The tray draws tools only from unlocked tools (designer's call). Done when: a test with only the 3 starter tools unlocked finds no other tool in 200 trays.

**REQ-BENCH-008** The tool option of a 3-5 dot tray is the relic's affinity tool when that tool is unlocked (any tier). Else it is a random unlocked Rare tool. Else it is a random unlocked Common tool. If no tool is unlocked, the tool option is absent. Done when: tests check the tool option with the affinity unlocked, with the affinity locked and a Rare unlocked, with only Commons unlocked, and with no tools unlocked.

**REQ-BENCH-009** When fewer than 3 options exist, the tray shows fewer. A tray with 0 options disables Scrap for that relic (designer's call). Done when: tests build a 3-5 dot tray with no tool unlocked and every card at Level II (2 options), and a 1-2 dot tray with 1 Common unlocked (1 option).

**REQ-BENCH-010** The game builds a relic's tray once. Toggling between Archive and Scrap does not reroll it. Done when: a test toggles a relic 3 times and the tray is the same.

**REQ-BENCH-011** Confirm is enabled only when every relic is assigned and every scrapped relic has a pick. On Confirm, Archived AP add to the stratum total and each pick is applied. Done when: tests check the Confirm state with one relic unassigned and with a Scrap without a pick.

**REQ-BENCH-012** An "Archive All" button archives every relic that has no choice yet. Done when: a test with 4 unassigned relics presses it and all 4 are Archived.

**REQ-BENCH-013** A tool pick with a full hand of 3 is a keep-one offer: the player swaps it for a tool in hand or declines it. Done when: a test with a full hand picks a tool and can swap or decline.

### 4.7 Tools (TOOL)

Section 5.5 has the tool table.

**REQ-TOOL-001** The game has 12 tools as data: type, tier (Common or Rare), effect and its one number. Done when: a test loads the tool data and finds 12 entries, 6 Common and 6 Rare.

**REQ-TOOL-002** A tool is single use and free: it does not shift the belt. It is played in step 2. At most 1 tool is played per turn. Done when: tests play a tool and the belt is the same, and a second tool in the same turn is refused.

**REQ-TOOL-003** The hand holds at most 3 tools. The hand is empty at the start of every run. The hand is cleared at the end of every stratum. Tools stay in hand between the dives of one stratum. Done when: tests check the hand at run start, between dives and after a stratum.

**REQ-TOOL-004** A tool never changes the turn order or the drain formula and never gives AP. Done when: a test plays every tool and the AP total is the same and the step order is the same.

**REQ-TOOL-005** A tool that costs O2 must leave at least 1 O2. A refused tool is not spent. Done when: a test at O2 2 refuses Emergency Overclock and the tool stays in hand.

**REQ-TOOL-006** Tools come from the Sorting Bench tray and from the Salvage Level II draw. The Salvage Level II draw is a keep-one offer of 1 random unlocked tool (designer's call). Done when: a test picks up a 4-dot relic with Salvage II and gets an offer of an unlocked tool.

**REQ-TOOL-007** Spare Tank: +5 O2, up to Max O2. If O2 is 6 or less before use, also +1 Power Cell. Done when: tests at O2 6 and O2 7 check O2 and Power Cells.

**REQ-TOOL-008** Thermal Siphon: +4 O2, up to Max O2, when the diver is on or next to a Thermal Vent. Otherwise it is refused. Done when: tests on a vent, next to a vent and 2 tiles away.

**REQ-TOOL-009** Reverse Gear: swap the cards in the first and the last belt slot. Done when: a test swaps Slots 1 and 5 of the default belt.

**REQ-TOOL-010** Emergency Overclock: -2 O2 and +2 Power Cells (capped). It needs more than 2 O2. Done when: tests at O2 3 and O2 2.

**REQ-TOOL-011** Conveyor Clutch: move one card 2 slots right, clamped at the last slot. The cards it passes move one slot left. A card in the last slot cannot move. Done when: tests move Slot 2 to Slot 4, Slot 4 to Slot 5 and refuse Slot 5.

**REQ-TOOL-012** Ping: reveal the tier and identity of the nearest hidden relic tile ahead. It never reveals exact points. A Silt Cloud does not block Ping (designer's call). Done when: a test pings with 2 hidden tiles below; only the nearest shows tier and identity, and its points stay unknown.

**REQ-TOOL-013** Loaded Dice: pick one hidden relic tile within 3 tiles of the diver. Re-roll its tier from its zone odds with the run RNG, then roll its identity and points, then reveal its tier and identity. Its points stay unknown (designer's call on the re-roll source). Done when: a seeded test re-rolls a tile, the new tier and identity are shown and the points are not.

**REQ-TOOL-014** Ballast Balloon: one carried relic is weightless and adds no O2 drain for the rest of this dive. Done when: a test with 2 relics uses it on one and the drain is 2 and the weight is 1.

**REQ-TOOL-015** Magnetic Grapple: pick up a relic from a tile within 2 tiles of the diver. It needs a free Backpack Slot. It does not check the tier. It does not work on Lost Loot or a Sealed Case. Done when: tests grab a 5-dot relic 2 tiles away and refuse 3 tiles away and with a full pack.

**REQ-TOOL-016** Lift Bag: +1 Backpack Slot for this dive. Done when: a test carries 4 relics after it and the next dive has 3 slots.

**REQ-TOOL-017** Hydro Anchor: flip the direction of an Ocean Current within 4 tiles. The push stays 1 tile. Done when: tests flip a current 4 tiles away and refuse 5 tiles away.

**REQ-TOOL-018** Charge Pick: smash a Brittle Coral or clear a Cable Snag within 1 tile, at no movement cost. The tile becomes Empty Sand. Done when: tests clear coral and a snag next to the diver.

### 4.8 Run and strata (RUN)

**REQ-RUN-001** A run is 5 strata in this order: Shallows, Streets, Tunnels, Foundations, Vault. Depth and dives per stratum are in section 5.9 ([0004](DECISIONS/0004-run-and-codex.md)). Done when: a test reads the stratum data and the run order.

**REQ-RUN-002** Each stratum has a quota in AP. The quota is data. The balance sweep sets it. Only AP Archived in that stratum count toward its quota. The run AP total is the sum over all strata. Done when: a test archives AP in stratum 1 and stratum 2 starts at 0 AP toward its quota.

**REQ-RUN-003** Lasting upgrades (+3 Max O2, +1 Power Cell Slot, Level II cards) carry to the next stratum. Tools and Power Cells do not. Done when: a test takes each lasting upgrade in stratum 1 and reads it in stratum 2.

**REQ-RUN-004** A lost stratum ends the run. There is no retry of a stratum. Done when: a test loses stratum 2 and the run state is ended with no retry action.

**REQ-RUN-005** A new run gets a random seed. The player can type a seed on purpose. The trench seed of each stratum comes from the run seed and the stratum number. The same run seed gives the same 5 trenches. Done when: a test starts two runs with one seed and the 5 trenches are equal.

**REQ-RUN-006** Winning stratum 5 wins and ends the run. Done when: a test wins stratum 5 and the run state is won.

**REQ-RUN-007** Training lesson 1 runs on the first launch only. Lessons 2-4 start from Title > Training. The player can skip any lesson. Done when: a test of the profile flag opens lesson 1 on first launch and the Title on the next launch.

**REQ-RUN-008** Training finds do not unlock Codex entries or count toward Archive Picks (designer's call). Done when: a test plays lesson 1 and the Codex is unchanged.

### 4.9 Codex and Archive Picks (CODEX)

**REQ-CODEX-001** The Codex holds lore only: 15 relic entries and 5 stratum entries. It has no rule effect. Done when: a test loads the Codex data and finds 20 entries.

**REQ-CODEX-002** A relic entry unlocks when a relic of that type first reaches the Sorting Bench in a run (designer's call: "found" means surfaced). It shows the relic's name, tier, sprite and flavor line. Done when: a test surfaces a new relic and its entry is unlocked and marked NEW.

**REQ-CODEX-003** A stratum entry unlocks when the player starts the first dive of that stratum (designer's call). It shows the stratum's story beat. Done when: a test starts stratum 2 and its entry is unlocked.

**REQ-CODEX-004** The Codex persists across runs in the profile save. Done when: a test unlocks an entry, ends the run, starts a new run and the entry is still unlocked.

**REQ-CODEX-005** When all three 5-dot relic types are found (across runs), winning the Vault shows a short wordless image sequence of the three climate records. Done when: a test with all three found wins the Vault and the sequence plays; with two found it does not.

**REQ-CODEX-006** Archive Picks: the player earns one pick per 2 new relic types found (at most 7 from 15 types), plus 1 pick the first time the player clears stratum 3, plus 1 pick the first time the player clears stratum 5. That is 9 picks in all, one for each locked tool. "New" and "first time" count across all runs. The odd relic-type count carries over in the profile (designer's call). Done when: tests find 3 new types and earn 1 pick with 1 carried, then 1 more type earns a second pick; a first clear of stratum 3 and of stratum 5 each earns 1 pick and a second clear earns none; a profile with all 15 types and both clears has earned 9 picks.

**REQ-CODEX-007** The player spends each Archive Pick at the Run End screen to unlock one locked tool. No AP are spent. Unspent picks stay in the profile (designer's call). Done when: a test spends a pick and the tool is unlocked in the next run.

**REQ-CODEX-008** Three Common tools are unlocked from the start: Spare Tank, Reverse Gear, Emergency Overclock. The other 9 tools start locked (designer's call, owner may change). Done when: a test with a fresh profile finds exactly these 3 unlocked.

### 4.10 Save (SAVE)

**REQ-SAVE-001** The run autosaves at the start of each dive, when the Sorting Bench opens, after each Bench Confirm, at each stratum end and on quit. The save is in `user://`. On Web, `user://` is browser storage. Done when: a test triggers each save point and the save file has the matching state.

**REQ-SAVE-002** Title > Continue loads the run save. A quit during a dive restores the start of that dive: the same trench, seed and RNG state, belt, O2, Power Cells, tool hand and Lost Loot as at the dive-start save. Turns played in that dive are lost. Done when: a test plays 3 turns, quits, continues, and the dive state equals the dive-start state, and the same actions give the same results.

**REQ-SAVE-003** The run save is deleted when the Run End screen opens. Done when: a test ends a run and no run save exists.

**REQ-SAVE-004** A profile save, apart from the run save, holds: Codex entries, unlocked tools, unspent Archive Picks, the carry-over relic count, the first-clear flags of strata 3 and 5, the Training flag and the settings. It persists across runs. Done when: a test writes the profile, restarts and reads the same values.

**REQ-SAVE-005** Each save file has a version number. A save that cannot be read is not loaded. The Title shows an error line and Continue is disabled. Done when: a test with a broken run save shows the error state and no crash.

## 5. Content tables

All tables in this section are data. The builder stores them as `Resource` files (see [ARCHITECTURE.md](ARCHITECTURE.md)). Code reads the data. Code does not hold copies of these numbers.

### 5.1 Cards

X is the card strength (slot number plus Power Cells spent). Text follows locked section 2 with the [0002](DECISIONS/0002-hidden-relics.md) and [0006](DECISIONS/0006-naming.md) amendments.

| Card | Level I | Level II |
| :--- | :--- | :--- |
| Propellers | Move up to `X - weight` tiles down or up (min 1 if X > 0). Weight is the relics carried plus the Thermal Vent penalty from the previous turn. | Ignore relic weight. Move up to X tiles freely. |
| Salvage | Pick up the relic (or Lost Loot) on the current tile with dots <= X. On a hidden relic with dots > X: the tier is revealed, the tile stays, the turn is spent. **Or** drop 1 carried relic onto an Empty Sand tile for +X O2. | Pick up with dots <= X+2 (draw 1 tool if dots >= 4). **Or** drop 1 for +X+2 O2. |
| Rebreather | Restore +X O2 (up to Max O2). | Restore +X O2 and ignore relic O2 drain on the next turn. |
| Sonar | Reveal tier, identity and exact points of the X nearest hidden relic tiles ahead. | Reveal X+2 tiles. +1 Power Cell if a 4-dot or 5-dot tile is revealed. |
| Tow Cable | Pull X tiles upward (ignores weight; costs 1 O2 per tile pulled). | Pull X+2 tiles upward (ignores weight; costs 1 O2 per 2 tiles pulled, rounded up). |

Default belt at the start of every dive: Tow Cable (1), Rebreather (2), Salvage (3), Sonar (4), Propellers (5).

### 5.2 Tiles

| Tile | Where | Rule | Ledge look ([ART_BIBLE](ART_BIBLE.md) section 6) | Caption |
| :--- | :--- | :--- | :--- | :--- |
| Hidden relic | All strata | Rock with a glitter. No dots. Tier set at generation. Salvage X >= dots picks it up. Becomes Empty Sand. | A glowing orb buried in the front face. All tiers look the same. | `HIDDEN RELIC` |
| Revealed relic | All strata | Same rules. The tier shows. | Same ledge. The orb shows the tier shape (section 5.3), numeral, one pip per dot | `RELIC 8 PTS` or `RELIC ? PTS` |
| Empty Sand | All strata | Costs 1 movement. Vanishes between dives. | Plain ledge with an `amber` sandy top | (none) |
| Ocean Current | All strata | End a turn here: pushed exactly 1 tile in the arrow direction. | Flow lines and arrows on the front that point the push way | `CURRENT` |
| Brittle Coral | All strata | Blocks. 1 extra movement smashes it. Then Empty Sand for good. | Coral grows on the ledge | `CORAL +1 MOVE` |
| Thermal Vent | All strata | Enter: +2 O2, +1 weight next turn. | A vent hole in the top face and a steam column | `VENT +2 O2` |
| Lost Loot | Trench floor | All blackout drops. 1 Backpack Slot. Salvage X >= highest dot. Pays all points if surfaced. | A scatter of dropped relics on the top | `LOST LOOT x3 37 PTS` |
| Sealed Case | Strata 2-4 (1), Vault (2) | Salvage X >= 2 opens it: +1 Power Cell, no slot, no drain. Becomes Empty Sand. | A locked case set in the rock | `CASE +1 CELL` |
| Silt Cloud | Streets, Vault | Sonar cannot read a relic tile inside it. | A drifting silt puff over the ledge | `SILT: NO SONAR` |
| Cable Snag | Tunnels, Vault | Enter: 1 extra movement, every time. Never clears. | A cable wraps the ledge and hangs loose | `SNAG +1 MOVE` |
| Toxic Pocket | Foundations, Vault | Enter (cross or stop): -2 O2. | A pocket in the front face that bubbles | `TOXIC -2 O2` |
| Fork | Zone B of every trench | Two parallel lanes. Pick one. Locked once inside. | Two ledges side by side with a split marker, short captions | (lane captions) |

Each tile type is one 64x64 ledge sprite with a unique silhouette and a 16 px glyph on its front face. This replaces the old colour-and-shape badge.

### 5.3 Tiers and points

| Tier | Points | Badge shape | Badge colour | Numeral |
| :---: | :---: | :--- | :--- | :---: |
| 1-dot | 2-3 | Circle | `current` | I |
| 2-dot | 4-6 | Diamond | `sage` | II |
| 3-dot | 7-10 | Triangle | `amber` | III |
| 4-dot | 12-15 | Square | `gold` | IV |
| 5-dot | 18-24 | Star (drawn shape) | `parchment` | V |

The badge colours are the tier ramp of [ART_BIBLE.md](ART_BIBLE.md) section 6.1. The numeral is drawn in `ink` on the colour. The scan and reveal stages are in ART_BIBLE section 6.1.

Every carried relic costs -1 movement and -1 O2 per turn, whatever its tier.

### 5.4 Relics

The **Tool affinity** column is a **draft, owner edits**. Rules for the draft: a 1-2 dot relic maps to a Common tool. A 3-5 dot relic maps to any tool. Each of the 12 tools is the affinity of at least one relic.

| # | Relic | Tier | Flavor line | Tool affinity (draft, owner edits) |
| :-: | :--- | :-: | :--- | :--- |
| 1 | USB stick | 1 | 256 MB. The label says "BACKUP FINAL 2". | Spare Tank (C) |
| 2 | Burned CD | 1 | "Road Trip Mix" in marker. Track 7 is scratched out. | Reverse Gear (C) |
| 3 | Wired earbuds | 1 | Tangled. They were tangled before the flood, too. | Charge Pick (C) |
| 4 | Flip phone | 2 | One bar of signal. One bar of pride. | Ping (C) |
| 5 | Digital camera | 2 | 4 megapixels. The last photo is a thumb. | Thermal Siphon (C) |
| 6 | Game Boy Advance | 2 | The save file holds 99 of everything. Someone had time. | Emergency Overclock (C) |
| 7 | iPod | 3 | The click wheel still clicks. The playlist is "Do Not Shuffle". | Conveyor Clutch (R) |
| 8 | Camcorder | 3 | A birthday on tape. The dog gets the cake in the end. | Loaded Dice (R) |
| 9 | Netbook | 3 | A ten-inch screen. Built for email and patience. | Lift Bag (R) |
| 10 | Games console | 4 | Two controllers. Somebody was always player two. | Magnetic Grapple (R) |
| 11 | External hard drive | 4 | 500 GB of a folder named "Misc". It weighs less than it holds. | Ballast Balloon (R) |
| 12 | GPS unit | 4 | Last route: "Turn around when possible." Good advice, late. | Ping (C) |
| 13 | Weather-station logger | 5 | Ten years of wind and rain, one line per hour. It saw this coming. | Hydro Anchor (R) |
| 14 | Seed-vault drive | 5 | An index of every seed in the vault. A spare for the whole world. | Spare Tank (C) |
| 15 | Tape archive | 5 | Climate records on magnetic tape. Heavy. Worth it. Be kind, rewind. | Reverse Gear (C) |

The three 5-dot relics (13-15) each hold a climate record. The Vault final needs all three (rule CODEX-005).

Coverage check: Spare Tank (1, 14), Thermal Siphon (5), Reverse Gear (2, 15), Emergency Overclock (6), Conveyor Clutch (7), Ping (4, 12), Loaded Dice (8), Ballast Balloon (11), Magnetic Grapple (10), Lift Bag (9), Hydro Anchor (13), Charge Pick (3). All 12 tools are used.

### 5.5 Tools

C is Common. R is Rare. Each tool does one thing with one number.

| Type | Tool | Tier | Effect | Number | Unlocked at start |
| :--- | :--- | :-: | :--- | :-: | :-: |
| Air | Spare Tank | C | +5 O2. If O2 is 6 or less, also +1 Power Cell. | 5 | Yes |
| Air | Thermal Siphon | C | +4 O2 when on or next to a Thermal Vent. | 4 | No |
| Tempo | Reverse Gear | C | Swap belt slots 1 and 5 (the first and the last slot). | - | Yes |
| Tempo | Emergency Overclock | C | -2 O2, +2 Power Cells (needs more than 2 O2). | 2 | Yes |
| Tempo | Conveyor Clutch | R | Slide one card 2 slots right. | 2 | No |
| Scout | Ping | C | Reveal tier and identity of the nearest hidden tile ahead. | 1 | No |
| Scout | Loaded Dice | R | Re-roll one hidden tile's tier within 3 tiles, then reveal it. | 3 | No |
| Loot | Ballast Balloon | R | One carried relic is weightless and costs no O2. | 1 | No |
| Loot | Magnetic Grapple | R | Pick up a relic within 2 tiles. | 2 | No |
| Loot | Lift Bag | R | +1 Backpack Slot for this dive. | 1 | No |
| Terrain | Hydro Anchor | R | Flip an Ocean Current within 4 tiles. | 4 | No |
| Terrain | Charge Pick | C | Smash a Brittle Coral or clear a Cable Snag within 1 tile, at no movement cost. | 1 | No |

Hand rules: single use, free (no belt shift), played in step 2, 1 per turn, hand of 3, never changes the turn order or the drain formula, never gives AP, the hand does not carry between strata.

Ping, Loaded Dice, Lift Bag and Charge Pick are new in v2. The other 8 tools exist in the current code under older identifiers (section 12).

### 5.6 Tier odds by zone

Data resource. The balance sweep tunes it.

| Zone | Depths (18-tile trench) | 1-dot | 2-dot | 3-dot | 4-dot | 5-dot |
| :--- | :---: | :-: | :-: | :-: | :-: | :-: |
| A Shallows | 1-4 | 60% | 40% | 0% | 0% | 0% |
| B Mid | 5-10 | 15% | 40% | 40% | 5% | 0% |
| C Deep | 11-16 | 0% | 10% | 40% | 40% | 10% |
| D Floor | 17-18 | 0% | 0% | 10% | 45% | 45% |

### 5.7 Chunk generation

The generator stitches hand-authored chunks of 2-4 tiles. Each pick and each roll uses the trench seed.

| Zone | Depths | Picks |
| :--- | :---: | :--- |
| A Shallows | 1-4 | 1 entry chunk: relic tiles, no hazards |
| B Mid-Trench | 5-10 | 1 fork chunk and 1 obstacle chunk (coral or a current, plus relic tiles), in random order |
| C Deep | 11-16 | 2 different high-risk chunks: a vent and relic tiles each |
| D Floor | 17-18 | 1 jackpot chunk: a relic hoard with an up-current right above it |

| Trench depth | Stitch |
| :---: | :--- |
| 10 | Zone A + Zone B |
| 14 | Zone A + Zone B + one trimmed deep chunk (4 tall: a vent and relic tiles) |
| 18 | Zones A + B + C + D (4 + 6 + 6 + 2) |

- Pipeline: seeded RNG. Pick A to D (no chunk twice). Stitch into the trench graph (fork parts use the fork data). Roll each relic tile's tier from the zone odds (section 5.6). Roll identity and points. Place Sealed Cases and signature hazards (rules TILE-008 and TILE-018).
- Every seed draws the same seven chunk picks (A, B, B, C, C, D, trimmed C). So the first 10 tiles are the same at depth 10, 14 and 18. Nothing is padded with Empty Sand.
- A fork part is a pair of equal lanes. A chunk is as tall on either route.
- Chunk pool (12): `A_ENTRY_01` Sandy Steps, `A_ENTRY_02` Kelp Drift, `B_FORK_01` The Greedy Fork, `B_FORK_02` Coral Split, `B_OBS_01` Coral Gate, `B_OBS_02` Rip Current, `C_RISK_01` Vent Stack, `C_RISK_02` Boiler Shelf, `C_LITE_01` Warm Ledge, `C_LITE_02` Cinder Step (the two 4-tall chunks for the 14-tile trench), `D_JACKPOT_01` Guarded Hoard, `D_JACKPOT_02` Undertow Cache. The pool target is 12-15.
- A relic tile in chunk text marks a place for a relic. The tier digit in the old chunk text is not used. The zone odds set the tier (designer's call).
- Trench mutators (High Tide, Crystal Clear, Dense Pressure, Coral Bloom) are out of scope.

### 5.8 Sorting Bench tray

| Relic tier | Tray pool | Option 1 | Options 2 and 3 | Guarantees |
| :--- | :--- | :--- | :--- | :--- |
| 1-2 dot | Unlocked Common tools | Affinity tool if unlocked, else a random unlocked Common tool | Random unlocked Common tools | Distinct inside the tray. Fewer than 3 if fewer Commons are unlocked. |
| 3-5 dot | (a) one tool option, (b) +3 Max O2, (c) +1 Power Cell Slot, (d) Level II upgrade for a card still at Level I (only if one exists) | The tool option: affinity tool if unlocked (any tier), else a random unlocked Rare tool, else a random unlocked Common tool, else absent | Random among the available options (b) to (d) | Up to 3 distinct options. Fewer if fewer exist. |

| Rule | Value |
| :--- | :--- |
| Tools offered | Only unlocked tools (designer's call) |
| Fewer than 3 options | Show fewer. 0 options disables Scrap for that relic. |
| Repeats | No repeat inside one tray. Tools and boosts can repeat across trays of one bench. One Level II upgrade cannot be picked for two relics on one bench. A Level II card the run has is not offered. |
| Reroll | None. A tray is built once per relic. |
| Tool pick with a full hand | Keep-one offer: swap or decline |

### 5.9 Strata

| # | Stratum | Depth (tiles) | Dives | Careful-bot win target | Start quota (AP) | Palette | Backdrop silhouette | 3 props | Story beat | Signature hazard |
| :-: | :--- | :-: | :-: | :-: | :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | Shallows | 10 | 3 | 90% or more | 27 | `deep`, `trench`, `sea`, `current`, `parchment` (accent `gold`) | Drowned rooftops and an empty billboard frame | Satellite dish, rooftop water tank, bus-stop sign | People painted arrows on the roofs. The arrows point inland. | Brittle Coral and currents (no new tile) |
| 2 | Streets | 14 | 3 | about 75% | 32 | `ink-plum`, `kelp`, `moss`, `sage`, `parchment` (accent `amber`) | A row of shopfronts with a bent traffic light | Traffic light, phone booth, shopping trolley | Sandbags sit at every door. The water came in anyway. | Silt Cloud |
| 3 | Tunnels | 18 | 3 | about 65% | 32 | `ink`, `deep`, `kelp-teal`, `trench`, `current` (accent `sage`) | A metro tunnel mouth with rails | Station sign, ticket gate, stopped escalator | A train waits with its doors open. Nobody is inside. | Cable Snag |
| 4 | Foundations | 18 | 4 | about 55% | 44 | `ink-plum`, `oxblood`, `bronze`, `brass`, `amber` (accent `gold`) | Concrete piles and a pump hall | Pump valve, generator, server rack | The pumps ran until the end. Their switches are still on. | Toxic Pocket |
| 5 | Vault | 18 | 4 | about 45% | 44 | `ink`, `deep`, `kelp-teal`, `brass`, `gold` (accent `parchment`) | A round vault door, half open | Tape shelf, sealed door wheel, climate display panel | Someone sealed the records in. Someone meant them to be found. | All hazards mixed, plus the 5-dot hoard |

- Start quota is a starting value only (designer's call). It comes from the old formula `12 x dives - 4`, with the 10-tile cap of 27. The balance sweep replaces it (section 10).
- The Palette column is the stratum ramp, dark to light, of [ART_BIBLE](ART_BIBLE.md) section 2.5. That table wins.
- Each stratum uses the same ledge, cartridge and UI sprites. Each stratum has its own ramp of the 16 colours, one backdrop silhouette and 3 props. Ledges and wall rock get the stratum ramp by ramp swap.

### 5.10 Training lessons

Training uses the Dive screen with coach prompts. Lesson tiers are scripted (not rolled), but every relic tile has the hidden look.

| Lesson | Dives | Quota | Setup |
| :---: | :-: | :-: | :--- |
| 1 Basics | 3 | 8 | Dive 1 belt: Rebreather (1), Salvage (2), Propellers (3). Dive 2 onward: default belt. Trench depth 1-8: sand, sand, 1-dot, sand, 2-dot, sand, 2-dot, 2-dot (designer's call: the old 3-dot at depth 8 is now 2-dot, so lesson 1 has only 1-2 dot relics). |
| 2 Sonar | 3 | 12 | Dive 1 belt: Rebreather, Salvage, Propellers, Sonar in Slot 4. Dive 2 onward: default belt. |
| 3 Fork | 3 | 14 | Default belt. Below the submarine the trench splits: a short safe lane (two Empty Sand) and a longer relic lane (2-, 2-, 3-dot). |
| 4 Hazards | 3 | 10 | Default belt. Brittle Coral at depth 3. An Ocean Current at depth 6 (push 1). |

Lesson 1 prompts (each shows at most once):

| Step | Trigger | Spotlight | Prompt |
| :---: | :--- | :--- | :--- |
| 1 Belt | Dive 1 starts at the submarine | Propellers in Slot 3 (screen dimmed) | "Slot position = Action Power. Tap Propellers (3) to dive 3 tiles down." |
| 2 Slide | After the first card resolves | Pulse the shifted cards (Slots 2-3) | "Used cards reset to Slot 1. Unused cards slide right and grow stronger." |
| 3 Pickup | On the 1-dot tile with Salvage in Slot 3 | Salvage Slot 3 and the O2 gauge (dimmed) | "Tap Salvage to grab the relic. Relics hide their tier until you lift them. Each relic drains 1 extra O2 per turn and slows you down!" (designer's call: rewritten for hidden tiles) |
| 4 Low air | O2 <= 12 while carrying 1 or more relics | Pulse the submarine | "Air is getting low! Head back to the submarine before hitting 0 O2, or you'll drop everything." |
| 5 Collapse | Dive 2 starts | Empty Sand fades, deeper tiles slide up | "Empty tiles vanish between dives, pulling deeper relics closer to the surface." |
| Bench | First Sorting Bench | Archive and Scrap buttons | "ARCHIVE scores a relic toward the quota. SCRAP trades it for a new tool." |

- Steps 1 and 3 lock input to the spotlighted action. For step 1 only the tile three down accepts input. Steps 2, 4 and 5 only teach.
- Steps 2 and 3 can both apply after the first turn. Step 2 shows first. Dismissing it shows step 3.
- Dismissing a prompt lifts its lock. SKIP ends the lesson.
- Dismissing step 5, SKIP or the win button writes the Training flag to the profile and opens the Title. A lost lesson offers RETRY LESSON and does not set the flag.

Lessons 2-4 prompts:

| Lesson | Trigger | Spotlight | Prompt |
| :---: | :--- | :--- | :--- |
| 2 Sonar | Lesson start | Sonar Slot 4 and the nearest hidden tile ahead (dimmed, only Sonar accepts input) | "Sonar reveals the tier and the point value of hidden relics ahead." (designer's call: updated for [0002](DECISIONS/0002-hidden-relics.md)) |
| 3 Fork | At the submarine, dive start | Both lanes pulse (no dim, no lock) | "The trench splits! Choose the safe fast lane or the risky relic lane." |
| any | First tool gained | Tool hand (dimmed) | "Tools are free single-use items. Play one per turn without shifting your belt." |
| 4 Hazards | Propellers selected with coral in reach | Tile outline and a panel under the trench | "Brittle Coral: Costs +1 Movement to smash through, clearing the path permanently." |
| 4 Hazards | A move onto a current is previewed or hovered | Tile outline and a panel | "Ocean Current: Pushes you 1 tile in the arrow's direction at turn end." |

A won lesson offers NEXT LESSON (or back to Title after lesson 4). A lost lesson offers RETRY LESSON. SKIP ends Training.

### 5.11 Start values

| Value | Start | Changed by |
| :--- | :-: | :--- |
| Max O2 | 25 | +3 Max O2 upgrade (repeatable) |
| Backpack Slots | 3 | Lift Bag (this dive only) |
| Power Cell cap | 3 | +1 Power Cell Slot upgrade (repeatable) |
| Power Cells at stratum start | 0 | Slot 5 flush, Sonar II, Sealed Case, Spare Tank, Emergency Overclock |
| Tool hand | 3 slots, empty at run start | Bench tray, Salvage II draw |
| Belt | 5 slots (`BELT_SIZE`) | Balance-milestone decision only |

## 6. Progression

| Scope | What carries | What resets |
| :--- | :--- | :--- |
| Within a dive | O2, backpack, revealed tiles, vent weight, Lift Bag, Ballast Balloon | Belt order, O2 and backpack reset at each dive start |
| Within a stratum (between dives) | Trench (minus Empty Sand), Lost Loot, tool hand, Power Cells, stratum AP | Belt order, O2, backpack |
| Within a run (between strata) | Lasting upgrades: +3 Max O2, +1 Power Cell Slot, Level II cards. Run AP total | Trench, Lost Loot, tool hand, Power Cells, stratum AP |
| Across runs (profile) | Codex entries, unlocked tools, unspent Archive Picks, carry-over relic count, first-clear flags of strata 3 and 5, Training flag, settings | Everything in the run save |

- AP are a score. Nothing spends AP.
- The run's only power growth is the lasting upgrades from 3-5 dot trays.
- Long-term growth is the tool unlock set. It changes what trays can offer.
- Archive Picks: 1 per 2 new relic types found (at most 7 from 15 types), plus 1 for the first clear of stratum 3 and 1 for the first clear of stratum 5. That is 9 picks, one for each locked tool (controller ruling 2026-12-02).

## 7. UI and UX

### 7.1 Layout and references

One 16:9 shell at 1280x720: abyss backdrop, centered play column, side meters, conveyor strip below. The old 270x480 `Main` stage is not used in v2. The Stratum Brief overlay is removed.

| Concept image | Borrow |
| :--- | :--- |
| ![Vertical shaft HUD](Concept/01-vertical-shaft-hud.png) | Narrow play column, side meters, strong contrast, a clear single gauge |
| ![Turn preview grid](Concept/02-turn-preview-grid.jpeg) | Preview highlights on reachable tiles, tooltip with the cost of a move, a turn-order bar |
| ![Codex collection](Concept/03-codex-collection.webp) | Codex grid: silhouettes for unfound, NEW tag, progress percent, detail card |
| ![Environment storytelling](Concept/04-environment-storytelling.jpeg) | Story told in the background props; warm, dense pixel scene |
| ![Dive HUD](Concept/05-dive-hud-o2-depth-weight.jpeg) | Round O2 gauge, depth, carried weight, tool slots bottom right |
| ![Upgrade select](Concept/06-upgrade-select-screen.jpeg) | Upgrade choice: a row of cards, one highlighted, a plain description below |

### 7.2 Dive interaction rules

- **Preview, then commit.** Selecting a card lights the lip of each reachable ledge. Only the ledge lip glows. There is no ghost character. Signals ([ART_BIBLE](ART_BIBLE.md) section 2.3): the lip glows `current` (teal) when 6 or more O2 is left after the move, `amber` for 1-5, and shows diagonal stripes of `amber` on `oxblood` plus an X glyph on the ledge front for a blackout. For Propellers and Tow Cable, the first click (or Enter) on a ledge lip previews it. The ledge lip gets a `gold` outline and a chip strip shows the result, for example `DEPTH 0>3`, `O2 24>23`, `RELIC +1`, `CELL +1`. A second click on the same tile, or CONFIRM, commits. CONFIRM and the X glyph (cancel) sit on the deck over Slots 1-2. They never cover the trench's bottom rows. A click on empty water or another card drops the preview.
- **Rebreather chips.** A Rebreather preview shows `BREATHE +X`, `DRAIN -N` and the O2 before and after (for example `O2 20>23`). After the turn the floating numbers show the breath and the next drain as two numbers. A breath that the drain cancels never reads as nothing.
- **Conveyor.** The belt is a deck conveyor of 5 square cartridges, 80x80 px ([ART_BIBLE](ART_BIBLE.md) section 7). Each cartridge shows its slot plate (the slot number is the strength), its 48 px card art and its Power Cell pips. The name, the effect and the numbers are in the tooltip on hover or select. The selected cartridge lifts. There is no slide preview on the cartridges: the played card always goes to Slot 1. A hatch button on the deck under Slots 3, 4 and 5 flushes that cartridge. The hatch under Slot 5 has a lamp that lights when the flush earns +1 Power Cell. Input is click and keys only. There is no drag and drop. A played cartridge lifts, arcs to the character, bursts bubbles at the helmet and drops on Slot 1. The others slide right on the rollers.
- **HUD.** Each HUD element is an object in the world ([ART_BIBLE](ART_BIBLE.md) section 10). The Brass Ledger Gauge is a brass plaque on the submarine hull at the top, with the stratum name beside it. Depth is painted depth marks on the wall that scroll. The O2 gauge is a vertical brass pipe on the left wall, one step per breath (the previewed drain flashes). The 3-slot backpack is a satchel on the right wall (Lost Loot is one gold pocket with `xN`). The next drain (`-2 O2/TURN`) shows on the pipe. The Power Cells sit in a rack on the hull. The tool hand sits bottom right.
- **Brass Ledger Gauge.** A brass-and-glass tube shows the stratum quota. Solid gold is AP Archived. A hatched ghost is what the backpack can add, only while carried. A carried relic with known points adds them exactly. A relic with unknown points adds its tier's whole range as a lighter hatched stretch that ends in `?`. Figures: `6/27`, `6+21/27`, or `6+5/?/27`. Brass pace ticks cut the quota into one equal slice per dive. Dive bells show the dives (used, current, left). On the last dive, while Archived AP plus the certain part of the ghost cannot fill the tube, its empty stretch pulses `amber` and `oxblood`. The same gauge shows on the Dive HUD (the plaque on the hull), the Sorting Bench, the blackout panel and the Stratum Result.
- **Snap timing.** The ghost stays ghost until a Bench Confirm archives it. On Confirm the gold slams from the old total to the new one (a flash and a light screen shake). Scrapped relics never enter the gold. A Confirm with only Scraps does not slam. If the Confirm crosses the quota, a `gold` `QUOTA MET` stamp lands on the bar.
- **O2 warning.** With a relic in the pack and half the O2 gone, the O2 pipe flashes `amber`, the helmet hisses bubbles faster, the banner says `LOW O2 - HEAD HOME` and the submarine pulses. When the next drain would take the last O2: the O2 pipe flashes `parchment` and `oxblood` and the banner says `BLACKOUT NEXT TURN`.
- **Blackout panel (dives left).** `BLACKOUT!`, the number of relics and points that dropped into Lost Loot, the ledger gauge (gold only), the dive bells and one `CONTINUE >>` button.
- **Feedback.** Floating `O2 -1` and `+1 RELIC` numbers after each turn. The collapse animation opens every dive after the first. A title slam on `SURFACED!` and `BLACKOUT!`. The juice table of [ART_BIBLE](ART_BIBLE.md) section 12 lists the motion, particles and camera shake of each event. M5 builds it. M7 tunes it. Ambient motions: kelp sway, fish, rising bubbles, the rippling surface. Light shafts come in M7.
- **Refusals.** A refused play shows its reason in plain words, for example "Backpack is full".

### 7.3 Screens

| # | Screen | Shows | Actions | Keyboard path | Empty state | Error state |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | Title | Game title, backdrop, menu | New Run (with an optional seed field), Continue, Codex, Training, Settings. Quit on PC only (designer's call). | Up/Down move focus, Enter opens, type digits in the seed field | No run save: Continue is disabled and says "No run saved" | Save cannot be read: one error line, Continue disabled, New Run works |
| 2 | Dive | Trench column, HUD, belt, tool hand, coach prompts in Training | Select card, preview, confirm, cancel, flush, add Power Cell, play tool, pick backpack relic | 1-5, Up/Down, Enter, Esc, F, B, G, Tab (section 7.4) | Empty tool hand shows "No tools". Empty backpack slots show outlines. | A refused play shows its reason. The state does not change. |
| 3 | Sorting Bench | One row per relic: relic sprite (64 px) with its tier shape, name, points, ARCHIVE and SCRAP buttons. Ledger gauge with the Archive ghost. Tray of the selected Scrap. Status line. | Archive, Scrap, pick a tray option, Archive All, Confirm | Up/Down pick a row, Left = Archive, Right = Scrap, Tab moves to the tray, Left/Right pick an option, Enter takes it, A = Archive All, Enter on CONFIRM | A tray with fewer options shows fewer cards. A tray with 0 options disables SCRAP for that row. | CONFIRM stays dim. The status line says what is left, for example "2 relics need a choice". |
| 4 | Stratum Result | Won: `QUOTA MET`, AP against quota, dives used, relics Archived and Scrapped, lasting upgrades, then the next stratum's name, depth, dives and quota. Lost: `BLACKOUT` or `QUOTA FAILED`, dives used, AP Archived, relics Scrapped, points lost. | One button: `NEXT STRATUM >>` (won) or `RUN END >>` (lost or stratum 5 won) | Enter | (none: always has a result) | Save write fails: a warning line. The button still works. |
| 5 | Run End | Run won or lost, last stratum reached, AP total, relics found (new types marked), Codex entries unlocked this run, the seed (as text the player can copy), Archive Picks earned this run (from new relic types and first clears of strata 3 and 5) and unspent picks, with the list of locked tools | Spend a pick on a locked tool, keep picks, Done | Up/Down pick a tool, Enter unlock, Tab to DONE, Enter | No picks: "No Archive Picks this run". All tools unlocked: "Every tool is unlocked. Picks are kept." Picks show their source: "2 new relic types", "First clear: Tunnels" or "First clear: Vault". | Profile write fails: a warning line. Done still works. |
| 6 | Codex | Grid of 15 relic entries and 5 stratum entries. Silhouettes for unfound. NEW tag. Progress percent. Picks earned from relic types (for example "Next Archive Pick: 1 more new relic type"). Detail card with the name, tier, sprite and flavor line or story beat. | Open an entry, Back | Arrow keys move in the grid, Enter opens the detail card, Esc closes it or goes back | Nothing found: all silhouettes, 0%, "Dive to find relics" | Profile cannot be read: "Codex cannot load" and Back |
| 7 | Settings | Master, music and SFX volume. Screen shake on/off. Motion on/off. Key map. Credits. | Change a value, remap a key, reset keys, Back | Up/Down pick a row, Left/Right change a value, Enter starts a remap then the next key press binds, Esc goes back | (none) | A key in use: "Key already used by <action>". The old binding stays. |
| 8 | Pause | Run name, stratum, dive | Resume, Settings, Quit to Title | Up/Down, Enter, Esc resumes | (none) | Quit asks to confirm: "The game saves. This dive restarts from its start." |

### 7.4 Keyboard map

All keys are `InputMap` actions. The player can remap each action in Settings. The action names are a designer's call. [ARCHITECTURE.md](ARCHITECTURE.md) owns the final list.

| Key | Action name | Dive screen effect |
| :--- | :--- | :--- |
| 1-5 | `slot_1` to `slot_5` | Select the card in that slot |
| Up / Down | `preview_up`, `preview_down` | Move the preview along the reachable tiles |
| Enter | `confirm` | Commit the preview |
| Esc | `cancel` | Drop the preview and the selection. With no selection, open Pause (designer's call). |
| F | `flush` | Flush the selected card (Slots 3-5 only) |
| B | `add_power_cell` | Spend 1 Power Cell on the selected card |
| G | `tools` | Move focus to the tool hand. Left/Right pick a tool, Enter plays it, Esc returns (designer's call). |
| Tab | `cycle_backpack` | Cycle the selected backpack relic (for a Salvage drop or Ballast Balloon) |

On all other screens: arrow keys move focus, Enter activates, Esc goes back.

### 7.5 Accessibility

- Text contrast meets WCAG AA (4.5:1). Every text and background pair is listed in one table in code and checked by a test. The existing contrast tests stay gates.
- Tier colours (`current`, `sage`, `amber`, `gold`, `parchment`) read against the numeral ink (`ink`) at 3:1.
- Every tile has a unique ledge silhouette and a 16 px glyph. Signals use a pattern or a glyph too. Colour is never the only cue.
- Settings has a toggle for screen shake and a toggle for motion (the ambient motions and the slam effects).
- All icons and glyphs are drawn art. No emoji and no font star glyphs.

### 7.6 UI requirements

**REQ-UI-001** The game has exactly 8 screens: Title, Dive, Sorting Bench, Stratum Result, Run End, Codex, Settings, Pause. Training uses the Dive screen. There is no Stratum Brief overlay. Done when: an MCP runtime screenshot shows each of the 8 screens open, and the log has no error.

**REQ-UI-002** All screens live in one 16:9 shell with a base size of 1280x720: abyss backdrop, centered play column, side meters, conveyor strip below. Done when: an MCP runtime screenshot at 1280x720 shows the four areas of the shell.

**REQ-UI-003** A card preview uses the same simulation as the real turn. Only the lip of each reachable ledge glows: `current` (6 or more O2 left), `amber` (1-5), or diagonal stripes of `amber` on `oxblood` plus an X glyph on the ledge front (blackout). There is no ghost character. Done when: a test compares the preview result with the executed turn for 50 seeded turns, and an MCP runtime screenshot shows the three signals at O2 6, 3 and 0.

**REQ-UI-004** Propellers and Tow Cable commit in two steps: the first select previews (ring and chip strip), and a second select of the same tile or CONFIRM commits. A click on empty water, another card or Esc drops the preview. Done when: an MCP runtime run previews, cancels, previews again and commits, and the owner sees it in the demo.

**REQ-UI-005** Each belt cartridge shows its slot plate (the strength), its 48 px card art and its Power Cell pips. Its tooltip holds the name, the effect and the numbers. A hatch on the deck under Slots 3, 4 and 5 flushes that cartridge. The Slot 5 hatch has a lamp for +1 Power Cell. Done when: an MCP runtime screenshot shows the default belt with these parts and one open tooltip.

**REQ-UI-006** Each tile type has a unique ledge silhouette and a 16 px glyph. All hidden relics share one ledge sprite. A revealed relic shows its tier shape, numeral and pips (section 5.3). Done when: an MCP runtime screenshot of all tile types shows no two with the same silhouette or glyph.

**REQ-UI-007** The Dive HUD shows the ledger gauge, the stratum name, depth, the O2 gauge, the backpack, the next drain, the Power Cells and the tool hand. Done when: an MCP runtime screenshot of the Dive screen shows each element with the right value.

**REQ-UI-008** The Brass Ledger Gauge shows Archived AP as gold, carried relics as a ghost (exact when points are known, a tier range with `?` when not), pace ticks per dive and dive bells. Done when: MCP runtime screenshots show `6/27`, `6+21/27` and `6+5/?/27` for the three cases.

**REQ-UI-009** On a Bench Confirm that archives AP, the gold slams to the new total. A Confirm that crosses the quota shows the `QUOTA MET` stamp. A Scrap-only Confirm does not slam. Done when: an MCP runtime run shows the slam and the stamp for the three cases, and the owner sees them in the demo.

**REQ-UI-010** With a relic carried and half of Max O2 gone, the HUD shows `LOW O2 - HEAD HOME`. When the next drain would reach 0, it shows `BLACKOUT NEXT TURN`. Done when: MCP runtime screenshots at both thresholds show the banners.

**REQ-UI-011** A blackout with dives left shows the blackout panel with the dropped relics and points, the gold-only gauge, the dive bells and `CONTINUE >>`. Done when: an MCP runtime screenshot after a blackout on dive 1 shows the panel.

**REQ-UI-012** Every key in section 7.4 is an `InputMap` action. The player can remap each action in Settings. The new map is saved in the profile. Done when: an MCP runtime run remaps `flush` to a new key, restarts and the new key flushes. A test of the saved key map is welcome.

**REQ-UI-013** Every in-world name (each tile, card, tool, Power Cell, AP, Lost Loot, Sorting Bench, Archive Pick) has a plain tooltip. Done when: the owner sees a plain tooltip for every name in the glossary list in the demo, and an MCP runtime screenshot shows one.

**REQ-UI-014** Every text and background pair is in one list and meets WCAG AA 4.5:1. Tier colours meet 3:1 against the numeral ink. Done when: the contrast test passes for every pair.

**REQ-UI-015** Settings has a screen-shake toggle and a motion toggle. With motion off, the ambient motions and the slam effects do not play. Done when: an MCP runtime run turns each toggle off and the matching effects do not start.

**REQ-UI-016** A refused play shows its reason as plain text near the belt. Done when: a UI test tries Salvage with a full backpack and the text "Backpack is full" shows.

**REQ-UI-017** Each screen shows the empty and error states of section 7.3. Done when: an MCP runtime screenshot of each listed state shows its text.

## 8. Art and audio

### 8.1 Pixel rules

All art is drawn at native size and shown 1:1. Nothing is scaled. The look is in [ART_BIBLE.md](ART_BIBLE.md). This table is a copy of [ASSETS.md](ASSETS.md) section 1. That table wins.

| Asset | Size (px) | Source |
| :--- | :-: | :--- |
| Glyphs | 16 | Local script |
| Character frame | 32x38 | Super Grotto pack, recoloured |
| Hidden relic in the dive (the orb) | 32 | Super Grotto pack (compose) |
| Card art and tool art (cartridge and chips) | 48 | Sprite Fusion |
| Ledges (tiles) | 64 | Pack pieces (compose) and Sprite Fusion |
| Relics, backpack slots | 64 | Sprite Fusion |
| Cartridge | 80 | Local script |
| Submarine, large props | 128 | Sprite Fusion and pack |
| Backdrop layers | native size of the pack layer, tiled | Pack, ramp swapped |
| Backdrops, room backdrops | 1280x720 | Pack layers composed, and Sprite Fusion |

- **One palette of 16 colours.** The owner chose them. The values, the signals, the text pairs and the stratum ramps are in [ART_BIBLE.md](ART_BIBLE.md) section 2. No red, no bright cyan, no green signals.
- **Palette-lock step.** `scripts/art/palette_lock.py` checks every pixel of every sprite against the 16 colours. One pixel off the palette fails the step. A pixel with partial alpha fails the step. [ASSETS.md](ASSETS.md) section 3 owns the script and its command.
- **Look.** A dark, wet pixel world ([ART_BIBLE.md](ART_BIBLE.md) section 4). The trench is one rock face. Each tile is a ledge that sticks out of it. Pack backdrop layers sit behind it at native size, ramp swapped and tiled. Wall props, fish and bubbles fill the shaft. The character is heavy and every action bursts bubbles. The instruments are weathered brass objects in the world: the O2 pipe, the ledger plaque, the Power Cell rack, the satchel and the deck conveyor (ART_BIBLE section 10). Tooltips are parchment notes with `oxblood` ink. The other 7 screens are rooms of the submarine (ART_BIBLE section 4.5).
- **Type.** Silkscreen (8 px grid, small caps labels), Press Start 2P (titles), Atkinson Hyperlegible Bold with tabular digits for every number that must read fast. All three are SIL Open Font License. Pixel faces draw unsmoothed at exact sizes. The sans face draws greyscale-smoothed at 9-20 px.
- **Story in the background.** Each stratum backdrop holds its silhouette and its 3 props (section 5.9). No text and no dialogue tell the story.

### 8.2 Sources

| Asset group | Source | Notes |
| :--- | :--- | :--- |
| Character, FX, fish | ansimuz Super Grotto Escape pack (character, recoloured) and diving pack (FX, fish) | Public domain, credit welcome. Licence files sit in each pack folder ([ASSETS.md](ASSETS.md) section 4). |
| Ledges | Composed from pack pieces by script, Sprite Fusion for the gaps | Ramp swapped for each stratum |
| Backdrop layers, wall rock | ansimuz pack layers, ramp swapped | Native size, tiled |
| Relics, card art, tool art, silhouettes, story props, submarine | Sprite Fusion (MCP, OAuth) | Log every call with its credits in [SPRITE_FUSION_LEDGER.md](SPRITE_FUSION_LEDGER.md) |
| UI parts, glyphs | Local script (`scripts/art/`) | No credits |
| Fonts | `assets/fonts` | SIL Open Font License |

- The source of each sprite is in [ASSET_REGISTRY.md](ASSET_REGISTRY.md). Sprite Fusion makes only the rows marked `SF`.
- The Sprite Fusion tool list, the credit costs and the credit cap are in [ASSETS.md](ASSETS.md) sections 5.4 and 5.5.

### 8.3 Audio

| Group | Content |
| :--- | :--- |
| SFX bank | Card play, belt slide, flush, Power Cell gain, Power Cell spend, tool play, relic pick-up, tier reveal (Sonar, Ping, Salvage), coral smash, vent hiss, current push, Cable Snag tug, Toxic Pocket hiss, Sealed Case open, low O2 alarm, blackout, surface, Archive stamp, Scrap, Bench Confirm, `QUOTA MET` stamp, UI move, UI confirm, UI back, Codex NEW |
| Ambient loops | One loop per stratum (5 loops). Crossfade on a stratum change (designer's call). |
| Music | Background music from the ansimuz pack. The license requires a credit line. The credit text names the composer as the pack's license file gives it. |
| Voices | None |

- TODO: the music files. They are **not** in the repo. The owner adds them. Until then the game runs with no music and no error.

### 8.4 Art and audio requirements

**REQ-ART-001** Every sprite has the native size from section 8.1 and draws at scale 1: character frame 32x38, ledge 64, cartridge 80, card and tool art 48, relic 64. Done when: the sprite sheet screenshot and an MCP runtime screenshot show each sprite at its native size and scale 1.

**REQ-ART-002** Every pixel of every sprite is one of the 16 palette colours or fully transparent. Done when: the palette-lock step passes on all sprites, and fails on a test sprite with one off-palette pixel and on a pixel with partial alpha.

**REQ-ART-003** Each stratum has its own ramp (section 5.9), one backdrop silhouette and 3 props. Ledges, cartridges and UI parts are shared by all strata. Done when: one MCP runtime screenshot of each of the 5 strata shows its ramp, backdrop, silhouette and 3 props.

**REQ-ART-004** Pack art comes first. Sprite Fusion makes only the gaps that [ASSET_REGISTRY.md](ASSET_REGISTRY.md) marks `SF`. Done when: every sprite in the asset list (ASSET_REGISTRY section 11) names a source, and every Sprite Fusion sprite has a ledger row.

**REQ-ART-005** The hidden relic has one 64 px sprite for all tiers. In the dive a relic is one 32 px orb. Each of the 15 relics has its own 64 px sprite. Done when: the sprite sheet screenshot shows 1 hidden sprite and 15 relic sprites at 64 px, and the 32 px orb.

**REQ-ART-006** Icons are drawn shapes. The UI uses no emoji and no font star glyphs. Done when: a test scans the UI strings and finds no emoji or star code points.

**REQ-ART-007** Each of the 12 tile types has its own 64x64 ledge sprite with a unique silhouette and a 16 px glyph. Ledges are drawn staggered from the run seed (sideways offset -56 to +56 px, row pitch 96 to 128 px). The same seed gives the same layout. The core never sees the layout. Done when: a test checks that the layout is the same for one seed and stays within the ranges, and an MCP runtime screenshot shows all 12 ledges in one dive.

**REQ-ART-008** The character stands on the top face of a ledge, faces the camera, and plays the state map of [ART_BIBLE.md](ART_BIBLE.md) section 5.2 (hop, land, dive, tool, hurt, drown, collect treasure). The move is scripted. There is no physics. Done when: an MCP runtime run shows each state and the owner sees them in the demo.

**REQ-ART-009** The belt is a deck conveyor of 5 square cartridges. A played cartridge arcs to the character, bursts bubbles at the helmet, and drops on Slot 1 while the others slide right. A click on the hatch under Slot 3, 4 or 5 flushes it. Done when: an MCP runtime run plays and flushes each slot and the owner sees it in the demo.

**REQ-ART-010** Each HUD element is an object in the world ([ART_BIBLE.md](ART_BIBLE.md) section 10). Done when: an MCP runtime screenshot of the Dive screen shows the O2 pipe, the ledger plaque, the satchel, the depth marks and the Power Cell rack.

**REQ-ART-011** Each event of the juice table ([ART_BIBLE.md](ART_BIBLE.md) section 12) plays its motion and particles. The motion toggle and the shake toggle turn them off. Done when: an MCP runtime run triggers each event with the toggles on and off, and the owner sees the feel in the demo.

**REQ-ART-012** Each stratum dims with depth in 3 dither steps, and a dither frame grows in from the screen edge as O2 falls ([ART_BIBLE.md](ART_BIBLE.md) section 4.6). Both are PNG overlays with no partial alpha. Done when: an MCP runtime screenshot at 3 depths, and at O2 above half, at half and at 5 or less, shows each step, and the palette lock passes on the overlays.

**REQ-ART-013** A Sonar or Ping scan sweeps a ring from the character. Each orb that the ring reaches flares and shows its tier badge. An orb inside a Silt Cloud flickers and stays hidden. The tooltip of a revealed relic shows its 64 px sprite, name and points ([ART_BIBLE.md](ART_BIBLE.md) section 6.1). Done when: an MCP runtime run shows a scan, a blocked scan and a revealed tooltip, and the owner sees it in the demo.

**REQ-AUDIO-001** Every event in the SFX bank table plays its sound. Done when: the owner hears each event of the SFX bank table in the demo.

**REQ-AUDIO-002** Each stratum plays its own ambient loop. Done when: the owner hears the matching ambient loop in each stratum in the demo.

**REQ-AUDIO-003** The game runs with the music files missing. With the files present, the credit line shows in Settings > Credits. Done when: an MCP runtime run with no music files has no error, and an MCP runtime screenshot of Settings > Credits shows the credit line when the files are present.

**REQ-AUDIO-004** The game has no voice lines. Done when: the asset list has no voice files.

**REQ-AUDIO-005** Settings has master, music and SFX volume. The values are saved in the profile. Done when: a test sets each value, restarts and reads the same values.

## 9. Technical architecture

This is a summary. [ARCHITECTURE.md](ARCHITECTURE.md) is the full design and owns class names, file paths and the refactor backlog.

| Item | Rule |
| :--- | :--- |
| Engine | Godot 4.7.2 only. GDScript. The builder checks the 4.7 docs before it uses an engine API that this repo does not use yet. |
| Tests | GUT 9.7.1 through `scripts/run_tests.sh`. The script also fails on parse errors and ignored test files. |
| Rules core | `src/core` holds all game rules. No script in `src/core` extends `Node` or `Control`. Rules are unit-tested headless. |
| Data | Content tables (section 5) are `Resource` files: cards, tools, relics, tiles, chunks, strata, zone odds. |
| Session | One owner of the run state (an autoload). Screens read it and send it intents. Signals go up, calls go down. |
| Shell | One 16:9 shell. One scene per screen. One `Theme` resource. |
| Input | `InputMap` actions only (section 7.4). No raw key codes in screen code. |
| Randomness | One seeded RNG per run, from the run seed. Each stratum seed comes from the run seed and the stratum number. Every roll (chunks, tiers, identity, points, trays, draws) uses it. |
| Preview | The UI previews a turn with the same simulation that executes it. |
| Save | Run save and profile save in `user://` (browser storage on Web). |
| Names | Code uses the v2 names. The current code still uses old identifiers. Section 12 maps them. The rename is part of the refactor backlog in [ARCHITECTURE.md](ARCHITECTURE.md). |

Useful scripts today: `scripts/run_tests.sh`, `scripts/balance_sweep.gd`, `scripts/check_docs.sh`, `scripts/export_web.sh`. The gate script `scripts/gates.sh` is defined in [GATES.md](GATES.md).

## 10. Quality gates and balance targets

### 10.1 Gates

[GATES.md](GATES.md) defines the gates. [ROADMAP.md](ROADMAP.md) defines the milestones. [DEMO.md](DEMO.md) tells the owner how to run a demo.

Testing policy ([decision 0009](DECISIONS/0009-testing-policy.md)): tests are welcome for core logic (`src/core`, `src/data`, saves). There is no TDD requirement. Existing tests stay green. The proof for scenes, UI, art and audio is an MCP runtime screenshot plus the owner demo. The bot sweeps gate difficulty from M6.

Summary:

| Gate | Checks | Who |
| :--- | :--- | :--- |
| G0 | `scripts/run_tests.sh` passes. `scripts/check_docs.sh` passes. No `extends Node` or `extends Control` in `src/core`. | Script |
| G1 | G0, plus the scope guard when it is present, plus the art checks (palette lock, art audit) from M4. A missing test for core logic gives a warning, not a failure. | Script |
| G2 | G1, plus the evidence files of the milestone, plus the balance sweep inside the bands below (from M6), plus a Web export build (a failure only at M7). | Script |
| G3 | The owner plays the milestone demo and replies `continue`. The builder stops until then. | Owner |

### 10.2 Balance targets

The balance sweep (`scripts/balance_sweep.gd`) plays the careful bot (section 10.3) on 300 seeds per stratum, with the stratum's real depth, dives and quota. The sweep sets each quota so the careful bot hits the target. The targets are measured with a fresh profile: only the 3 starter tools are unlocked. The sweep also reports a fully unlocked profile (all 12 tools) as information only; it is not a gate.

| Stratum | Depth | Dives | Careful-bot win target | Accepted band (designer's call) |
| :--- | :-: | :-: | :-: | :-: |
| 1 Shallows | 10 | 3 | 90% or more | 90-100% |
| 2 Streets | 14 | 3 | about 75% | 70-80% |
| 3 Tunnels | 18 | 3 | about 65% | 60-70% |
| 4 Foundations | 18 | 4 | about 55% | 50-60% |
| 5 Vault | 18 | 4 | about 45% | 40-50% |

- The start quotas 27, 32, 32, 44 and 44 (section 5.9) are starting values only. The balance sweep sets the final quota of each stratum to hit its target band.
- No stratum is won on dive 1. The best first-dive haul of the sweep must be below the smallest quota.
- At the targets, a careful bot wins a full run about 11% of the time (0.90 x 0.75 x 0.65 x 0.55 x 0.45). This is a fact of the targets, not a separate target.
- At the balance milestone the sweep also runs with `BELT_SIZE` equal to 4 (rule BELT-010).

**REQ-RUN-009** For each stratum, the careful-bot win rate (bot rules B1-B14 of section 10.3, fresh profile) over 300 seeds is inside the accepted band of section 10.2. Done when: the sweep report shows each rate inside its band and G2 passes.

**REQ-RUN-010** No stratum is won on dive 1. Done when: a test runs the careful bot and the reckless bot (section 10.3) on 300 seeds per stratum and the best first-dive AP of either bot is below that stratum's quota, and a constants test checks the same bound.

### 10.3 Reference bots

The bots play through the same selection and commit path as a player. The current code is `src/ui/presenters/DemoBot.gd`. The old sweep results are only in git history. Rules B1-B10 port the current policy. Rules B11-B14 are new v2 policy (designer's call).

**Depth cap.**

- B1. Careful bot: the depth cap is 6 on every dive (`depth_cap_base` 6, `depth_cap_step` 0). The bot never moves deeper than depth 6.
- B2. Reckless bot: the depth cap is `5 + 3 x (dive number - 1)`: 5, 8, 11, 14 on dives 1-4. All other rules are the same as the careful bot.

**Each turn, in this order.**

- B3. At Depth 0: move down (rule B7).
- B4. Head home when any of these is true: O2 is at or below `ceil(depth / 2) x next drain + 5` (the turnaround threshold); depth is equal to or deeper than the depth cap; the backpack is full; the dive has lasted 40 turns. Heading home: play the Propellers or Tow Cable move that ends shallowest. If no move exists, use recovery (B8).
- B5. A relic or Lost Loot is on the current tile: play Salvage (with 0 to 3 Power Cells, the fewest that make it legal). Rule B11 limits this on hidden tiles.
- B6. Turn 1 of a dive, nothing selected: play Sonar if it is legal.
- B7. Move down: score every Propellers destination for each Power Cell spend from 0 to 3. Score = depth + 12 x dots of the relic on the tile - 0.5 x Power Cells spent. For a hidden relic, dots is the most likely tier of its zone (B11, designer's call). A destination below the depth cap scores -500. A destination with a red (blackout) preview scores -1000 more. Take the best score. If no move exists, use recovery (B8).
- B8. Recovery: if O2 is 14 or less, play Rebreather. Else flush Slot 5, then 4, then 3 (the first legal). Else play Rebreather or Sonar as a pass. Else the bot is stuck (the dive ends by drain).

**Sorting Bench and offers.**

- B9. Pace target: `ceil(quota x dive number / dives)`. On the last dive the target is the whole quota.
- B10. Tool offers: keep as many offered tools as the hand has room for.

**v2 additions (designer's call).**

- B11. On a hidden relic tile, the bot plays Salvage only when its strength is enough for the most likely tier of that zone (A: 1, B: 3, C: 4, D: 5; a tie takes the higher tier). On a revealed tile it plays Salvage when strength is enough for the shown tier.
- B12. At the Bench, sort relics by points, highest first. Archive relics until stratum AP reach the pace target (B9). Scrap the rest, lowest points first.
- B13. Tray pick for each Scrap: the affinity tool first, then a Level II upgrade, then +3 Max O2, then +1 Power Cell Slot, then any other tool.
- B14. In step 2, when O2 is at or below the turnaround threshold (B4), play Spare Tank, or Thermal Siphon when on or next to a vent. This replaces the old rule "Spare Tank at O2 8 or less".

Note: the controller brief said "never below depth 6 on dive 1". The current code caps the careful bot at depth 6 on every dive. B1 follows the code.

### 10.4 Polish checklist (final milestone)

**REQ-UI-018** A full 5-stratum run completes without errors. Done when: a scripted bot run from Title to Run End over 5 strata logs no error and no warning from game code.

**REQ-UI-019** The text and contrast tests pass. Done when: the WCAG AA pair test and the tier 3:1 test pass in the final G2 run.

**REQ-UI-020** Every screen has a keyboard path. Done when: an MCP runtime run reaches and leaves each of the 8 screens and does each listed action with keys only, and `keyboard-paths.md` lists the result.

**REQ-UI-021** The Web export runs. Done when: `scripts/export_web.sh` builds, and the build opens in a browser, starts a run and saves.

**REQ-UI-022** Evidence screenshots exist. Done when: the final milestone folder has one screenshot per screen at 1280x720 and the demo file links them.

## 11. Open questions and decisions log

### 11.1 Open questions

| # | Question | Owner | Status |
| :-: | :--- | :--- | :--- |
| 1 | Sprite Fusion MCP tool list and credit costs ([ASSETS.md](ASSETS.md) section 5.4). | Builder fills them at the S4-06 pre-flight | Open |
| 2 | Credit cap ([ASSETS.md](ASSETS.md) section 5.5). | Owner, after the 4 anchors of S4-06 are approved | Open |
| 3 | TODO: Music files from the ansimuz pack. They are not in the repo. | Owner adds them | Open |
| 4 | 4-slot belt experiment: keep 5 slots or change to 4? | Owner, at the balance milestone (rule BELT-010) | Open |
| 5 | Archive Picks: 1 pick per 2 new relic types gives at most 7 picks for 9 locked tools. Answer: add 1 pick for the first clear of stratum 3 and 1 for the first clear of stratum 5 (rule CODEX-006). | Controller | Decided (controller ruling 2026-12-02) |
| 6 | How many climate records? Answer: three 5-dot relics exist. The Vault final needs all three (rule CODEX-005). | Controller | Decided (controller ruling 2026-12-02) |
| 7 | Relic tool affinity draft (section 5.4). | Owner edits | Open |
| 8 | Quit during a dive. Answer: autosave at the start of each dive, at the Sorting Bench, at stratum end and on quit. A quit during a dive restores the start of that dive with the same seed (rules SAVE-001, SAVE-002). | Controller | Decided (controller ruling 2026-12-02) |

### 11.2 Designer's calls

Each line fills a gap in the spec. The owner can change any of them.

| # | Call | Where |
| :-: | :--- | :--- |
| 1 | The Sorting Bench tray draws only from unlocked tools. | BENCH-007, 5.8 |
| 2 | A relic's affinity tool is offered only if unlocked. Otherwise a 1-2 dot tray uses a random unlocked Common; a 3-5 dot tray uses a random unlocked Rare, then a Common, then no tool (controller ruling 2026-12-02). | BENCH-004, BENCH-008 |
| 3 | With fewer than 3 options, the tray shows fewer. A tray with 0 options disables Scrap. Tools and boosts can repeat across trays of one bench; only one Level II upgrade cannot go to two relics (controller ruling 2026-12-02). | BENCH-006, BENCH-009 |
| 4 | Starter unlocked tools: Spare Tank, Reverse Gear, Emergency Overclock. | CODEX-008 |
| 5 | Archive Picks are spent at the Run End screen. Unspent picks stay in the profile. | CODEX-007 |
| 6 | The odd count of new relic types carries over to the next run. | CODEX-006 |
| 7 | A relic type is "found" when it first reaches the Sorting Bench. | CODEX-002 |
| 8 | A stratum Codex entry unlocks at the first dive of that stratum. | CODEX-003 |
| 9 | (Replaced by controller ruling 2026-12-02: the Vault final needs all three 5-dot relics.) | CODEX-005 |
| 10 | Power Cells carry between dives and reset to 0 at each stratum start. | BELT-009 |
| 11 | Salvage on a revealed relic that is too heavy, or with a full backpack, is refused. | CARD-005 |
| 12 | A pick-up reveals tier and identity. Exact points show only through Sonar, a face-up Lost Loot or the Bench (controller ruling 2026-12-02 for Ping and Loaded Dice). | RELIC-005, TOOL-012, TOOL-013 |
| 13 | The Vault Zone D hoard is all 5-dot. | RELIC-006 |
| 14 | A Silt Cloud tile counts toward Sonar X but stays hidden. Ping is not blocked. | TILE-009, TOOL-012 |
| 15 | A Cable Snag stops a current push. A Tow Cable pull pays the snag as a pull point with no O2. | TILE-004, TILE-010 |
| 16 | Toxic Pocket triggers on entry, like a vent. | TILE-011 |
| 17 | Signature hazard counts and places per trench. | TILE-018 |
| 18 | Carried Lost Loot gives one Bench row per relic. | BENCH-002 |
| 19 | The Salvage Level II draw is a keep-one offer of 1 random unlocked tool. | TOOL-006 |
| 20 | Loaded Dice re-rolls from the tile's zone odds with the run RNG. | TOOL-013 |
| 21 | Training finds do not unlock Codex entries or count toward picks. | RUN-008 |
| 22 | (Replaced by controller ruling 2026-12-02: a quit during a dive restores the dive-start save.) | SAVE-002 |
| 23 | The run also saves after each Bench Confirm (part of "saves at the Sorting Bench"). | SAVE-001 |
| 24 | Lesson 1 depth 8 relic is 2-dot. Lesson prompts for step 3 and lesson 2 are rewritten for hidden tiles. | 5.10 |
| 25 | Captions of the four new tiles. (The ledge looks now come from [ART_BIBLE.md](ART_BIBLE.md) section 6.) | 5.2 |
| 26 | The zone odds set every relic tier. The tier digit in chunk text is not used. | 5.7 |
| 27 | Start quotas 27, 32, 32, 44, 44 before the sweep. | 5.9 |
| 28 | Action names, Esc with no selection opens Pause, the G focus model and the Bench keys. | 7.3, 7.4 |
| 29 | Title has Quit on PC only. New Run has an optional seed field. | 7.3 |
| 30 | Stratum Result shows the next stratum's depth, dives and quota (the Stratum Brief is removed). A lost stratum goes through Stratum Result to Run End. | 3.1, 7.3 |
| 31 | (Replaced by [ART_BIBLE.md](ART_BIBLE.md): backdrop layers are native size and tiled, and each stratum has a ramp of the 16 colours.) | 8.1 |
| 32 | Ambient loops crossfade on a stratum change. | 8.3 |
| 33 | Accepted bands of plus or minus 5 points around each win target. | 10.2 |
| 34 | Moving 0 tiles with Propellers is legal. | CARD-001 |
| 35 | On a surface, steps 4 and 5 of the turn are skipped. | LOOP-004 |
| 36 | Conveyor Clutch clamps at the last slot. The cards it passes move one slot left. | TOOL-011 |
| 37 | Ballast Balloon lasts for the rest of the dive. | TOOL-014 |
| 38 | Magnetic Grapple ignores the tier. It does not work on Lost Loot or a Sealed Case. | TOOL-015 |
| 39 | The run save is deleted when Run End opens. | SAVE-003 |
| 40 | Each save file has a version number. | SAVE-005 |
| 41 | A Salvage on a hidden relic with a full backpack is refused, costs no turn and reveals nothing. | CARD-005 |
| 42 | Bot policy for v2 (hidden tiles, Bench, tools). | 10.3 |

### 11.3 Decisions log

| ID | Decision | Locked rule amended | GDD rules |
| :--- | :--- | :--- | :--- |
| [0001](DECISIONS/0001-forks.md) | Forks kept in generated trenches | Sections 1 and 3 | TILE-012 to TILE-016 |
| [0002](DECISIONS/0002-hidden-relics.md) | Hidden relic tiles | Sections 2 and 3 | TILE-001, TILE-002, CARD-004, CARD-010, CARD-011, RELIC-005, TOOL-012, TOOL-013 |
| [0003](DECISIONS/0003-remove-modules.md) | Passive Suit Modules removed | Section 4 | CARD-015, BENCH-005 |
| [0004](DECISIONS/0004-run-and-codex.md) | Run of 5 strata, Archive Picks, Codex | Sections 1 and 4 | RUN-001 to RUN-006, CODEX-001 to CODEX-008, SAVE-001, SAVE-002 |
| [0005](DECISIONS/0005-current-pushes-one.md) | Ocean Current always pushes 1 tile | Section 3 | TILE-004, TOOL-017 |
| [0006](DECISIONS/0006-naming.md) | Naming glossary | Sections 1-4 (names only) | Section 12 |
| [0007](DECISIONS/0007-new-tiles.md) | New tiles: Sealed Case and three hazards | Section 3 | TILE-008 to TILE-011, TILE-018 |
| [0008](DECISIONS/0008-belt-size.md) | `BELT_SIZE` constant and the balance experiment | Sections 1 and 2 | BELT-001, BELT-010 |

## 12. Glossary

### 12.1 The 8 renames

| v2 name | Old name | Plain tooltip |
| :--- | :--- | :--- |
| Archive Points (AP) | Research Points (RP) | Points for relics you Archive. They count toward the quota. |
| Stratum | Level | One layer of the drowned city. A run has 5. |
| Archive | Bank | Keep a relic for the Archive. Its points count. |
| Scrap | Melt | Take a relic apart for a tool or an upgrade. It scores nothing. |
| Sorting Bench | Salvage Press | The screen after a safe surface. You Archive or Scrap each relic. |
| Power Cell | Battery Token | Spend one for +1 strength on the card you play. |
| Tool | Gadget Card | A free single-use item. One per turn. It does not move the belt. |
| Lost Loot | Abyssal Ruin Stack | Relics you dropped in a blackout. They wait on the trench floor. |

Old code identifiers that the refactor renames (see [ARCHITECTURE.md](ARCHITECTURE.md)): `research_points` (AP), `LevelConfig` (stratum data), `Workbench` (Sorting Bench), `MeltTray` (Scrap tray), `batteries` (Power Cells), `Gadgets`, `GadgetHand`, `GadgetDeck` (tools and hand), `SpareO2Canister` (Spare Tank), `is_ruin_stack` (Lost Loot), `SuitModules` (deleted).

### 12.2 Terms

| Term | Meaning |
| :--- | :--- |
| Archive (the) | The surface settlement you dive for. It rebuilds knowledge of the Before. |
| Archive Pick | A profile reward: 1 per 2 new relic types found, plus 1 for the first clear of stratum 3 and 1 for the first clear of stratum 5 (9 in all). Spend it at Run End to unlock a tool. |
| Affinity | The tool that a relic's Scrap tray offers as option 1. |
| Backpack Slot | Room for one relic or one Lost Loot. 3 per dive. |
| Anchor | An approved Sprite Fusion sprite that is the style source for later Sprite Fusion work. |
| Belt | The 5-slot row of cards. Slot number is strength. |
| Blackout | O2 reaches 0. The dive ends. Carried relics drop into Lost Loot. |
| Cartridge | How a belt card looks: a square 80x80 sprite on the deck conveyor. Rule text says "card". |
| Chunk | A hand-authored piece of trench, 2-4 tiles tall. The generator stitches chunks. |
| Codex | The lore book. Relic flavor and stratum story beats. It stays across runs. |
| Depth | The tile count from the submarine along the route. Depth 0 is the submarine. |
| Dive | One trip from the submarine into the trench and back (or a blackout). |
| Dots | The tier of a relic, 1 to 5. Hidden until revealed. |
| Drain | O2 lost at turn start: `1 + relics carried`. |
| Flush | Send the card in Slot 3, 4 or 5 to Slot 1 with no effect. Slot 5 gives +1 Power Cell. |
| Fork | Two parallel lanes for a few rows of the trench. |
| Hidden relic | A relic tile with its tier not yet known. All look the same. |
| Lane | One of the two paths in a fork. Locked once you are inside it. |
| Lasting upgrade | +3 Max O2, +1 Power Cell Slot or a Level II card. It stays for the run. |
| Ledge | The sprite of one tile: a 64x64 rock that sticks out of the trench wall. |
| Level II | The one upgrade step of a card. |
| Lost Loot | See 12.1. |
| Power Cell | See 12.1. |
| Quota | The AP a stratum needs. |
| Route | The tiles the diver walks: plain tiles plus the lane in use of each fork. |
| Run | 5 strata in a row. A lost stratum ends it. |
| Seed | The number that fixes every random roll of a run. |
| Stratum | See 12.1. Plural: strata. |
| Strength (X) | Slot number plus Power Cells spent. |
| Surfacing | Reaching Depth 0 from below with O2 above 0. The dive ends safely. |
| Tier | Same as dots. Sets the point range. |
| Training | The 4 lessons. Lesson 1 runs on first launch. |
| Zone | A depth band of the trench (A Shallows, B Mid, C Deep, D Floor). It sets chunk types and tier odds. |
