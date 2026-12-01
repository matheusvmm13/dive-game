# Trench Shift (codename: No Oxigen Included) - GDD snapshot

> **Sole source of truth: [`core-rules-mvp-constraints.md`](core-rules-mvp-constraints.md)** (locked 2026-11-30). This file restates those rules for the build and lists, in one place, every call the rules left open. If the two ever disagree, the locked rules win and this file is wrong.

Single-player, turn-based tactical roguelite for mobile portrait (9:16, 270x480 integer-scaled), 16-bit pixel art. **No AI opponents. No shop currency.** Research Points are the only progression metric.

## 1. Structure

- A **level** gives the player **X dives (2-4)** to bank a **Target Research Point Quota**.
- Each dive: **25 Max Oxygen**, **3 Backpack Slots**, a 5-slot Action Conveyor, a trench of face-down tiles.
- Surface with Oxygen > 0: the carried relics go to the **Salvage Press** (Bank for Research Points, or Melt for a new tool). Nothing banks automatically.
- Blackout (0 Oxygen): the dive ends at once, carried treasure drops into **one Abyssal Ruin Stack on the very bottom tile**, and there is no Salvage Press. A blackout with dives left continues to the next dive; a blackout on the last dive ends the run.

### Turn sequence

1. **Oxygen drain** at the start of the turn: `1 + treasures carried`. 0 Oxygen is an immediate blackout.
2. **Boost / gadgets (optional):** spend Battery Tokens (+1 Strength each) and/or play a Gadget Card (one-time use, does not shift the conveyor).
3. **Action or Flush:** play one conveyor card at Strength `X = slot + batteries spent`, **or** flush the card in **Slot 3, 4 or 5** to Slot 1 unused (soft cycle). Only the Slot 5 flush gains +1 Battery; Slots 3 and 4 only cycle the belt, Slots 1 and 2 cannot flush. Flush never spends batteries.
4. **Belt shift:** the used or flushed card slides to Slot 1; the cards to its left move one slot right.
5. **Tile triggers:** end-of-turn terrain (Ocean Current push). Then the next turn begins at step 1.

Batteries: **max 3 held** (a Battery Slot boost raises it). Earned by flushing Slot 5 (not 3 or 4), special treasure, Gadget Cards, and Level II Sonar. The conveyor starts each dive as Tow Cable, Rebreather, Salvage, Sonar, Propellers (slots 1-5).

## 2. The five cards

| Card | Level I | Level II |
| :--- | :--- | :--- |
| Propellers | Move up to `X - treasures carried` tiles up or down (min 1 if X > 0) | Ignore weight; move up to X tiles |
| Salvage | Pick up the treasure (or Ruin Stack) on this tile if its dots <= X; **or** drop 1 carried treasure on empty sand for +X Oxygen | Dots <= X+2 (draw 1 Gadget if dots >= 4); **or** drop 1 for +X+2 Oxygen |
| Rebreather | +X Oxygen (to Max) | +X Oxygen and ignore treasure drain next turn |
| Sonar | Reveal exact points of the X nearest face-down mystery tiles ahead | X+2 tiles; +1 Battery if a 4- or 5-dot tile was revealed |
| Tow Cable | Pull X tiles up (ignores weight), 1 Oxygen per tile | X+2 tiles up, 1 Oxygen per 2 tiles |

## 3. Tiles

| Tile | Rule |
| :--- | :--- |
| Mystery Treasure (1-5 dots) | Face-down, dots visible. Salvage Strength >= dots to pick up. Becomes Empty Sand when collected |
| Empty Sand | Costs 1 movement. Vanishes between dives; deeper tiles slide up |
| Ocean Current | Ending a turn here pushes the diver 1 tile in the arrow direction |
| Brittle Coral | Blocks movement until 1 extra movement smashes it; it becomes Empty Sand permanently |
| Thermal Vent | Crossing or stopping restores +2 Oxygen, with +1 Weight Penalty next turn |
| Abyssal Ruin Stack | All blackout drops on one bottom tile. Takes 1 Backpack Slot; pick-up needs Salvage Strength >= its highest dot; pays all combined points if surfaced |

## 4. Treasure and economy

- Points by tier: 1-dot 2-3, 2-dot 4-6, 3-dot 7-10, 4-dot 12-15, 5-dot 18-24.
- Every carried treasure costs -1 movement and -1 Oxygen per turn.
- **Salvage Press** (replaces the Reward Draft; amended 2026-11-30). After a safe surface the backpack's relics go on the workbench. Each relic is **Banked** (its points count toward the level quota) or **Melted**:
  - Melt a 1-2 dot relic: pick 1 of **3 Common Gadgets**.
  - Melt a 3-5 dot relic: pick 1 of **3 better options**: Rare Gadgets, +3 Max O2, +1 Battery Slot, a Level II flip of a card still at I, or a Passive Suit Module. At least one of the three is a lasting option when any is left; options already owned or already picked for another relic on the same bench are not offered.
  - Confirm is allowed once every relic is assigned (and every melt has a pick). Only banked relics add Research Points; a melted relic scores nothing.
  - An empty backpack skips the press. A blackout never opens it.

## 5. Presentation

Portrait 9:16 at 270x480, scaled with nearest pixels (whole-number scale when it wastes little). One loop, readable at a glance: **pick a slot, preview, confirm, the belt slides, oxygen drains, you move or smash, loot, surface or black out, the trench collapses; after a safe return, the Salvage Press.**

- **Preview, then commit.** Selecting a card highlights the reachable tiles from the same `TurnMachine.simulate()` the real turn uses (cyan: 6+ O2 left, amber: 1-5, red: blackout). For Propellers and Tow Cable, the first tap on a tile **previews** it (ringed, with a chip strip such as `DEPTH 0>3`, `O2 24>23`, `RELIC +1`, `BATTERY +1`); a second tap on the same tile, or **CONFIRM**, commits. **CONFIRM** and the red **X** (cancel) sit on the conveyor rail over Slots 1-2, in the thumb zone, so they never cover the trench's bottom rows. Tapping empty water or another card also drops a preview.
- **Conveyor.** Each card shows its name, a drawn icon and its power (its slot) as the big number. The selected card lifts, and the cards that will slide right show the strength they grow into (`3>4`). Tabs hang over Slots 3-5: `CYCLE` on 3 and 4 and `+1 BAT` on 5 (the only flush that earns a battery). Used cards slide to Slot 1 with an eased animation; a card that unlocks clicks in from the right.
- **Tiles name themselves, twice over.** Every tile has a badge well on its left holding a silhouette that is distinct in shape and in colour (so colour is never the only cue): **sand** a tan dune, **Brittle Coral** pink branches, **Ocean Current** blue chevrons pointing the way it pushes (a second chevron and a deeper blue for the teaching level's strong current), **Thermal Vent** an orange cone with a rising puff, **Ruin Stack** a gold chest. **Mystery relics** take a shape and colour per Dot Level, with a Roman numeral cartouche and one pip per dot: I mint circle, II yellow diamond, III orange triangle, IV magenta square, V red star. The numeral and pips are the same face-up or face-down; Sonar only changes the caption (`HIDDEN RELIC` becomes `RELIC 8 PTS`). Captions stay (`CORAL +1 MOVE`, `VENT +2 O2`, `CURRENT`, `RUIN STACK x3 37 PTS`), and fork lanes use the short form. The mapping is the scene-free `TileBadges` presenter; `BadgePainter` only draws what it returns.
- **HUD.** The first row is the **Brass Ledger Gauge** (below) with the depth in caps and sans beside it; then the oxygen gauge as one cell per breath in a brass-framed glass (the previewed drain flashes); then the 3-slot backpack (a Ruin Stack is one gold slot with `xN`), the next turn's drain (`-2 O2/TURN`) and the battery tokens.
- **Brass Ledger Gauge (the quota, made physical).** A brass-and-glass tube replaces the old `N/27 RP` text, and the same painter draws it on the dive HUD, the Salvage Press, the blackout continue screen and the result screen. **Solid gold** is what is banked. The **hatched ghost** is what the backpack could add, and only while it is carried (on the Press, the Banks chosen so far). A carried relic whose points are known (Sonar showed them, or it came out of a face-up Ruin Stack) adds them exactly; a relic whose points are not known adds its tier's whole point range as a lighter hatched stretch ending in a `?`. The figures sit in the glass in tabular sans: `6/27`, `6+21/27`, or `6+5/?/27` when some carried relics are unknown (the exact part, then `?`). Brass **pace ticks** cut the quota into one equal slice per dive (27 over 3 dives: 9 and 18). **Dive bells** beside the tube show the dives (used and tarnished, current and ringed, remaining). On the last dive, while banked plus the certain ghost cannot fill the tube, its empty stretch pulses amber to red.
- **Snap timing A.** The ghost stays ghost until the Salvage Press Confirm banks it: on Confirm the gold slams from the old total to the new one (a flash and a light screen shake, visible on the next dive or the result). Melted haul never enters the gold, and a melt-only Confirm does not slam. If that Confirm crosses the quota, a green **QUOTA MET** stamp lands on the bar (visual only; there is no audio in the MVP).
- **Level brief.** Before dive one of a free level or lesson an order slip shows only DEPTH, DIVES and QUOTA as large stamps. It leaves after about a second or on a tap anywhere, sliding up toward the gauge. Demos and screenshot tours skip it.
- **Salvage Press screen.** One parchment row per relic: its tier badge (shape, colour, Roman numeral), its points and **BANK** / **MELT** brass buttons (green when chosen). The ledger gauge up top shows gold plus the current Banks as a ghost, with a line saying how far from (or that you reach) the quota. Melting a relic opens its three-option tray under the rows (a gold "better tray" title for 3-5 dots); tap an option to assign it, tap a melted relic's row to look at its tray again. CONFIRM stays dim until every relic is assigned and a status line says what is left. The first lesson shows one prompt: BANK scores a relic toward the quota, MELT trades it for a new tool.
- **Blackout screens.** A blackout with dives left shows `BLACKOUT!`, how many relics and points dropped in the Ruin Stack, the ledger gauge (gold only), the dive bells and one **CONTINUE >>** button. A blackout on the last dive, or a quota missed after a safe surface, is an end-of-run screen: `BLACKOUT` or `QUOTA FAILED`, a short haul summary (dives used, points banked, relics melted, points lost) and **RETRY LEVEL** (same seed and depth) above **NEW LEVEL >>**. A lost lesson keeps its single `RETRY LESSON >>`; a win shows `QUOTA MET` with one button.
- **O2 warning.** With a relic in the pack and half the oxygen gone the gauge frame pulses amber, the banner says `LOW O2 - HEAD HOME` and the submarine pulses (the same half-way mark the tutorial teaches). When the next drain would take every last breath: red `BLACKOUT NEXT TURN`.
- **Feedback.** Floating `O2 -1` / `+1 RELIC` numbers after each turn (a Rebreather turn floats the breath and the next turn's drain as two numbers, `O2 +1` then `O2 -1`, and its preview chips read `BREATHE +1`, `DRAIN -1`, `O2 10>10`, so a breath the drain cancels, such as Slot 1 in the first lesson, never reads as doing nothing; the rules are unchanged), the collapse animation opening every dive after the first, a title slam on `SURFACED!` / `BLACKOUT!`, cards rising into the Reward Draft one by one. Ambient motion stays sparse: light shafts and kelp sway, pixel dust, the rippling surface.
- **Stage shell (viewport).** `StageShell` is the entry scene: a deep-sea frame (`#060b14`) around one centred 9:16 playfield that hosts the existing 270x480 game in a `SubViewport`. `StageLayout` (pure maths) fits the playfield to the window, never exceeding it. A phone window is filled edge to edge with no sidebars and no scrollbars. When the leftover width is at least two panels (160 px each, 300 px at most) a desktop window also shows **companion panels**: left, the Quota & Dive Ledger (the same Brass Ledger numbers as the HUD, dive bells, the level brief as three stamps, and the relics in the pack with exact points or a range); right, the Action & tile legend (slot power, flush tabs, every terrain kind with its sprite) and the shortcuts `1`-`5` (pick a belt slot) and `Space` / `Enter` (confirm), which route through the same tap router. Panels are read-only mirrors that only use spare width; every critical readout stays inside the portrait canvas on every platform.
- **Pack art.** `PackArt` loads the public-domain Ansimuz *Underwater Diving* pack and the painters prefer it, falling back to `PixelAtlas` for anything missing: the diver is the pack's swim strip (the fast strip while the dive tween carries it between rows, the hurt strip after a refused move or a blackout), three ambient fish drift through the background water (scenery only; the pack's mines are not used because no mine exists in the rules), the cave midground, a faint crystal backdrop, seaweed, coral and bush props along the edges, ruined pillars in the deep, and mossy tileset rock tinted into relic, coral, vent and ruin plates. Pack bubbles trail the diver on moves and grabs, and a small blast marks a blackout. Presentation only; nothing reads from it back into the rules. Below the twilight band the Super Grotto Escape caverns (purple crystal wall, rock arms, broken temple skyline) fade in over the green caves, a carved-temple tile grains the Ruin Stack plate, and the Underwater Fantasy seabed rests on the trench floor; a grab pops the pack's pick sparkle and a blackout its big blast. The submarine, relics, hazard badges and all chrome (rack, HUD, companions) stay procedural brass and pixel art: none of the packs has UI chrome.
- **Pixel sprites.** `PixelAtlas` builds the art in code: a yellow submarine, a brass-helmet diver with a two-frame kick, relic tiers I-V as a clay pot, rune gem, rune tablet, chest and star idol, brittle coral, ocean-current chevrons, a thermal vent, an abyssal ruin stack and a sand dune. Every sprite has a one-pixel `#0d1117` outline and only solid or clear pixels; trench tile plates carry the same crisp outline. `TileBadges` still decides which badge a tile gets; `BadgePainter` only picks the sprite.
- **Belt rack and low-air edge.** The conveyor runs in a brass-and-wood rack: a timber lintel, one timber bay per slot between brass posts, and a brass kick plate; the slide animations are unchanged. While oxygen is 6 or less a soft red pulse hugs the playfield edges, stronger as air falls, alongside (never replacing) the vignette at 5 or less and the banners.
- **Look.** Atmospheric water: a depth gradient from cerulean (`#1ca3ec`) through `#0a2e46` to `#040b14`, a soft light pool round the diver, light shafts that fade with depth, parallax rock and kelp down both edges, sparse pixel dust and a few rising pixel bubbles. The instruments are **weathered brass and parchment**: the HUD, gadget tray and conveyor are dark brass plates with a bright rim and rivets, gauges and slots are brass-rimmed glass wells, the five action cards and the tutorial and hazard panels are aged parchment with ink text, and buttons are brass (green when active). Type is **Silkscreen** (8 px grid, small caps labels), **Press Start 2P** (titles) and, for every figure that has to be read quickly (depth, dive, RP, O2, card power, battery spend, preview chips), **Atkinson Hyperlegible Bold** with tabular digits so a counting gauge does not jitter. All are SIL Open Font License. The pixel faces are drawn unsmoothed at exact pixel sizes; the sans face is greyscale-smoothed at 9-20 px. Every text and background pair the UI draws is listed in `UiKit.TEXT_PAIRS` and held to WCAG AA (4.5:1) by test, and the tier colours read against the numeral ink at 3:1. All icons are drawn shapes (no emoji or star glyphs), so the Web export is safe. Oxygen is "O2" everywhere in the UI.
- **Copy follows the locked rules.** Level II cards are named `Tow Cable II` etc. with the locked effect text (`Pull X+2 tiles up, 1 O2 per 2 tiles`); the old flavor names that implied removed mechanics are gone. The Sonar lesson no longer claims gadgets.

## 5b. First-level tutorial

The first launch plays a scripted level (`TutorialLevel`, 3 dives, quota 8). Nothing in it is a new mechanic: the trench is only sand and mystery tiles, every number is inside the locked ranges, and the coach only explains rules already in this document.

- **Starting belt:** dive 1 starts with **three cards**: Rebreather (Slot 1), Salvage (Slot 2), Propellers (Slot 3, Strength 3). With no Slot 5 there is no battery flush; Slot 3 (Propellers) can still cycle once unlocked. This is data (`RunState.starting_belt`); the run loop clears it when dive 1 ends, so **dive 2 onward uses the normal five-card belt** (Tow Cable, Rebreather, Salvage, Sonar, Propellers). Normal levels never set it.
- **Trench:** depth 1-8 is sand, sand, **1-dot**, sand, 2-dot, sand, 2-dot, 3-dot. Propellers from Slot 3 land exactly on the 1-dot tile, Propellers slide to Slot 1 and Salvage lands in Slot 3.

| Step | Trigger | Spotlight | Prompt |
| :---: | :--- | :--- | :--- |
| 1 Belt | Dive 1 starts at the submarine | Propellers in Slot 3 (screen dimmed) | "Slot position = Action Power. Tap Propellers (3) to dive 3 tiles down." |
| 2 Slide | After the first card resolves | Pulse the shifted cards (Slots 2-3) | "Used cards reset to Slot 1. Unused cards slide right and grow stronger." |
| 3 Pickup | Standing on a 1-dot mystery with Salvage in Slot 3 (oxygen shows 23/25) | Salvage Slot 3 and the oxygen gauge (dimmed) | "Tap Salvage to grab the relic. Warning: Each relic drains -1 Extra Oxygen per turn and slows movement!" |
| 4 Low air | Oxygen <= 12 while carrying >= 1 relic | Pulse the submarine | "Air is getting low! Head back to the submarine before hitting 0 O2, or you'll drop everything." |
| 5 Collapse | Dive 2 starts after a surface or a blackout | Empty sand fades, deeper tiles slide up | "Empty tiles vanish between dives, pulling deeper relics closer to the surface." |

Steps 1 and 3 wait for the spotlighted action (only that card, and for step 1 only the tile three down, accept taps). Steps 2, 4 and 5 only teach. Steps 2 and 3 can both apply right after the first turn; step 2 shows first and tapping it reveals step 3. Each prompt shows at most once. Tapping a prompt dismisses it (and lifts any lock); **SKIP** ends the tutorial. Finishing (step 5 dismissed, result screen) or skipping writes a "completed" flag to `user://tutorial.cfg`; later launches go straight to a normal level.

## 5c. Teaching campaign (lessons 2-4)

After lesson 1 (section 5b) the first launch continues through three more scripted levels, in order. Winning a lesson saves it; losing offers **RETRY LESSON**; the result button says **NEXT LESSON** until the last lesson is won, then **NEW LEVEL** starts normal play. **SKIP** ends the whole tutorial. Each prompt below appears at most once for the whole campaign.

| Lesson | Setup | Trigger | Spotlight | Prompt |
| :---: | :--- | :--- | :--- | :--- |
| 2 Sonar | Four-card belt: Rebreather, Salvage, Propellers, **Sonar in Slot 4** (it clicks onto the belt). Dive 2 onward: full five-card belt | Level start | Sonar Slot 4 and the nearest 2-dot tile ahead (screen dimmed; only Sonar accepts taps) | "Sonar reveals the exact point values of hidden relics ahead." |
| 3 Fork | Full belt. Right below the submarine the trench splits: a short **safe fast lane** (two Empty Sand) and a longer **risky relic lane** (2-, 2-, 3-dot relics) | Standing on the tile right before the split (the submarine, at dive start) | Both lanes pulse (no dimming, no lock) | "The trench splits! Choose the safe fast lane or the risky relic lane." |
| any | - | The first gadget gained (a melt pick or a Salvage draw) | Gadget tray (dimmed) | "Gadgets are free single-use tools. Play them anytime without shifting your belt." |
| 4 Hazards | Full belt; Brittle Coral at depth 3, a **strength-2** Ocean Current at depth 6 | Tooltips, no prompts | Tile outline plus a panel under the trench | Coral: "Brittle Coral: Costs +1 Movement to smash through, clearing the path permanently." (Propellers selected with coral in reach). Current: "Ocean Current: Pushes you 1-2 tiles in the arrow's direction at turn end." (a move onto a current is previewed or hovered) |

### Mini-forks (teaching extension)

The locked rules have no forks; the user asked for them back for teaching. They live in `TrenchGraph` and only the scripted lessons place them (free levels used to never place them; since the chunk generator, every generated trench has exactly one fork in the mid-trench, see section 6b).

- A fork is two parallel lanes for a few rows. The diver walks one **route**: plain tiles plus the lane in use. Depth counts along the route.
- Pick a lane by moving into it from the tile before the fork or earlier; **locked once inside**. The planner offers both lanes as separate destinations and the turn carries the lane choice, so a refused turn changes nothing.
- Lanes can be different lengths (the safe lane is shorter, so the route past the fork is shorter). The rest of the trench is **drawn below the longer lane**; a tile's display row can differ from its depth.
- Between dives each lane's Empty Sand vanishes on its own. A fork whose lane is left empty **unwraps** into the other lane's tiles (both empty: it disappears).
- Sonar and walking see the route only; a Ruin Stack goes below a fork that ends the trench.

### Ocean Current strength

Locked rules: a current pushes 1 tile. The tooltip teaches "1-2", so currents now have a strength (1 by default) and push that many tiles, one at a time, stopping before coral or the trench end, never chaining, entering vents as they pass. **Generated trenches and normal play stay at strength 1**; only lesson 4 places a strength-2 current. Flipping a current (Hydro-Anchor) keeps its strength.

## 6. Assumptions and intentional gaps

The locked rules are silent on these. They are implemented as stated here and are the first things to confirm or change.

| Area | Call made |
| :--- | :--- |
| Level numbers | Set by the balance pass (section 6c) and the depth ramp (6d): quota `12 x dives - 4` (20 / 32 / 44) except 27 on the ten-tile level, dive count by level index in the cycle 3, 4, 2, trench depth 10 / 14 / 18. No longer placeholders, but still tunable constants in `LevelConfig` |
| Early win | Reaching the quota ends the level as soon as the Salvage Press is confirmed, even with dives left. Running out of dives below quota loses |
| Special treasures | "Battery from special treasures" is named in the rules but no such treasure exists yet; batteries come from flushing, gadgets and Level II Sonar |
| Tutorial belt and level | The 3-card first belt, the 8-tile trench, quota 8 and 3 dives are tutorial-only placeholders; the five prompts are quoted from the tutorial brief |
| Sonar prompt wording | Fixed in the polish pass: the lesson-2 prompt now says what the locked rules give (`Sonar reveals the exact point values of hidden relics ahead.`) instead of claiming gadget draws. Hazard tooltip "1-2 tiles" stays: lesson 4 is the only place a strength-2 current exists |
| Turbo Fin | Not added. The first-gadget lesson fires for whichever gadget is gained first (a Common one from a melt, in practice) |
| Fork scope | Forks exist in the core and UI but only the scripted lessons use them; generated trenches are unchanged |
| Current strength | Strength 2 exists only in lesson 4; normal play pushes 1 as locked |
| Lesson numbers | Lessons 2-4: 3 dives each, quotas 12 / 14 / 10, trenches as above; scripted placeholders, not part of the balance pass |
| Tutorial gating | Steps 1 and 3 lock input to the spotlighted action (not in the brief); tapping a prompt or SKIP releases it |
| Multi-level campaign | Not built. A finished level offers a new level on the next seed |
| Melt tray pool | Three distinct options. The better tray (3-5 dots) is the same for 3, 4 and 5 dots; the rules give no further split. A maxed build still gets O2 and Battery boosts and Rare Gadgets |
| Press choices | Banking and melting are changeable until CONFIRM. The same flip or module cannot be picked for two relics. A tray is made once per relic, so toggling Bank and Melt does not reroll it |
| Ledger ghost | The ghost uses a relic's exact points only when they are known to the player (`Treasure.known`); otherwise it is the tier's range from the locked point table. The last-dive warning uses the certain part (banked plus the lowest the unknown relics can be) |
| Level brief timing | About 1 second, or tap anywhere; a lesson gets it too. The rules give no duration |
| Bank All | A convenience button that banks every relic with no choice yet; it also covers rows beyond the 14 the screen fits |
| Press and the bot | The demo bot banks the biggest relics until its Research Points are on pace for the dive (all of the quota on the last) and melts the surplus |
| Gadget catalogue | The eight earlier gadgets are kept (Conveyor Clutch, Reverse Gear, Ballast Balloon, Hydro-Anchor, Thermal Siphon, Spare O2 Canister, Magnetic Grapple, Emergency Overclock). Common: Spare O2 Canister, Reverse Gear, Emergency Overclock, Thermal Siphon. Rare: the other four |
| Gadget limits | Hand of 3 and at most 1 gadget per turn are kept from the earlier design (not in the locked rules). A melt pick or Salvage draw is a "keep 1" offer, so a full hand can swap |
| Passive Suit Modules | Placeholders: Titanium Fins (-1 Propellers weight), Capacitor Harness (start dives with 2 Batteries), Salvage Magnet (first pickup each dive is weightless) |
| "Ahead" for Sonar | Deeper than the diver |
| Tow Cable cost | Charged per tile actually moved (a coral smash costs a pull point but no Oxygen); Level II rounds up. A pull may never take the last Oxygen |
| Coral cost | Each smash costs 1 movement point from the card in play (Propellers, Tow Cable, Current pushes are blocked by coral instead) |
| Vent timing | Triggers when the diver enters the tile (moving through counts); standing still does not re-trigger. Vents never go dormant |
| Ruin Stack | Counts every treasure inside for drain and weight, but one Backpack Slot. Dropping a stacked treasure drops only that one. A hazard on the bottom tile is kept and the stack sits one tile below it |
| Flush | Soft cycle on Slots 3-5 (amended rule): Slot 5 earns +1 Battery, 3 and 4 do not. Spends no batteries, works at Depth 0, still shifts the belt when the battery is wasted at the 3-battery cap. A shorter tutorial belt flushes only the slots it has |
| Submarine lock | The old "must dive first" rule is removed; any legal play works at Depth 0 |
| Generator | Seeded four-zone chunk stitch (section 6b) with an early depth ramp (6d): 10 / 14 / 18 tiles, twelve chunks, no mutators. Equal fork lanes so depth = row on a fresh trench |
| Trench per dive | Persistent between dives (sand vanishes, everything else stays); a new level gets a new trench |

## 6b. Seeded chunk generation (free levels)

Free levels stitch hand-authored 3-4 tile chunks, Spelunky / Downwell style. **Early levels are shallower** (the depth ramp, section 6d): the full A-D stitch below is the 18-tile trench of the third free level onward. A level seed fixes the chunk picks and every loot roll, so the same seed always builds the same trench; the same trench is used for every dive of the level (Empty Sand collapses between dives as before). Tutorial lessons stay scripted. **Trench mutators (High Tide, Crystal Clear, Dense Pressure, Coral Bloom) are out of the MVP.**

| Zone | Depths | Picks |
| :--- | :--- | :--- |
| A Shallows | 1-4 | 1 entry chunk: 1-2 dot loot, no hazards |
| B Mid-Trench | 5-10 | 1 fork chunk and 1 obstacle chunk (coral or a current, plus 2-3 dots), in random order |
| C Deep | 11-16 | 2 different high-risk chunks: a vent and 3-4 dot loot each |
| D Abyss Floor | 17-18 | 1 jackpot chunk: a 4-5 dot hoard with an up-current right above it |

- Chunk text: a row list of tile symbols (`.` sand, `1`-`5` mystery, `c` coral, `v` vent, `<` `>` current of strength 1); a fork part is a pair of equal lanes, so a chunk is as tall on either route and the zones always add up (4 + 6 + 6 + 2).
- Pipeline: seeded RNG; pick A to D (no chunk twice, so none sits next to itself); stitch into `TrenchGraph` (fork parts use the existing fork API); then roll each mystery's points inside its tier, so Sonar stays worth casting.
- Pool (12): `A_ENTRY_01` Sandy Steps, `A_ENTRY_02` Kelp Drift, `B_FORK_01` The Greedy Fork, `B_FORK_02` Coral Split, `B_OBS_01` Coral Gate, `B_OBS_02` Rip Current, `C_RISK_01` Vent Stack, `C_RISK_02` Boiler Shelf, `C_LITE_01` Warm Ledge and `C_LITE_02` Cinder Step (four tall, the one deep chunk of the 14-tile level), `D_JACKPOT_01` Guarded Hoard, `D_JACKPOT_02` Undertow Cache. The pool target is 12-15.
- Code: `ChunkTemplate` (data and parsing), `ChunkLibrary` (the pool), `ChunkAssembler` (seed to graph); `TrenchGenerator.generate(seed)` is the thin facade the session calls.

## 6c. Dive count and quota (balance pass)

| Free level | Dives | Quota (`12 x dives - 4`) |
| :---: | :---: | :---: |
| 1st (and after every restart) | 3 | 32 |
| 2nd | 4 | 44 |
| 3rd | 2 | 20 |
| then | repeats 3, 4, 2 | 32, 44, 20 |

- **Dive count follows the level index, not the seed**: `GameSession.level_index` is 0 on a new session or `restart(seed)`, and `new_run()` adds one (lessons are not free levels; the first free level after them is index 0). The seed only picks the trench, so a seed is reproducible whatever level it is played at. The cycle opens with the friendly three-dive level.
- **Quota** is about 80% of what a careful player banks in that many dives, and each extra dive adds 12. At 10-11 RP of quota per dive and 12-13 RP per later dive, a careful player is slightly ahead of quota after dive 2. The best first dive the chunk-pool model finds is 16 RP, below the smallest quota, so **no level is won on dive 1** (a test guards this with the bot and with the constants).
- **How it was set.** A model of the chunk pool (optimistic: tier means, perfect routing, no Salvage-strength gating) put the cumulative haul at a median of 25 / 39 / 54 RP for 2 / 3 / 4 dives. `scripts/balance_sweep.gd` then had the demo bot play 400 seeds on four-dive levels (the quota is irrelevant to the bot; the haul after k dives answers a k-dive level):

| Bot | Dive 1 | Cumulative median (p10-p90), 2 / 3 / 4 dives | Win rate at 20 / 32 / 44 |
| :--- | :--- | :--- | :--- |
| Careful (default: never below depth 6) | 5-11 RP (median 8, max 12) | 20 (15-27) / 34 (18-43) / 52 (18-62) | 55% / 67% / 61% |
| Reckless novice (cap 5 + 3 per dive) | 0-9 RP (median 7) | 14 (0-27) / 22 (0-36) / 29 (6-53) | 30% / 24% / 22% |
| Model expert (optimistic bound) | 9-14 RP (max 16) | 25 / 39 / 54 | at least 90% (each quota sits at or below the modeled p10: 22 / 34 / 46) |

  The sweep agrees with the proposal, so the formula was not changed: a level is hard for a novice, a coin flip to comfortable for a careful player, and near-certain only for the optimistic bound, with similar difficulty at every dive count. The 4-dive win rate is held down by the bot, which blacks out on its fourth dive about 38% of the time.
- Not touched: the ten chunks, push-1 currents, locked rules. Tunable constants: `LevelConfig.QUOTA_PER_DIVE`, `QUOTA_OFFSET`, `DIVE_CYCLE`.

## 6d. Early depth ramp (free levels)

| Free level (`level_index`) | Trench | Dives | Quota | Stitch |
| :---: | :---: | :---: | :---: | :--- |
| 0 | **10** tiles | 3 | **27** | Zone A + Zone B (the fork and obstacle chunks). No vents, no 4-5 dot hoard |
| 1 | **14** tiles | 4 | 44 | A + B + one trimmed deep chunk (four tall: a vent and 3-4 dot loot). No abyss floor |
| 2 | **18** tiles | 2 | 20 | Full A-B-C-D |
| 3, 4, ... | **18** tiles | 3, 4, 2, ... | 32, 44, 20, ... | Full A-B-C-D (the dive cycle repeats, the depth does not) |

- Depth follows the same `level_index` as the dive count (`LevelConfig.for_level`, `GameSession.start_free_level`). The seed only picks contents inside the chosen length. **Tutorials and lessons never use the ramp**: they keep their scripted short puzzles and quotas (12 / 14 / 10).
- Every seed draws the same seven chunk picks (A, B, B, C, C, D, trimmed C) and rolls the loot top-down, so a deeper level only *continues* the shallower one of the same seed: the first 10 tiles are identical at 10, 14 and 18. Nothing is padded with empty sand; the totals are exact because the trimmed deep chunk is authored four tall (4 + 6 + 4 = 14). Depths off the ramp snap down to the nearest step.
- **Quota check (the sweep forced one change).** The 12 x dives - 4 formula stands, but the ten-tile level holds less loot than 32: total relic value (both lanes, every tile) is mean 37 RP, least 27, so 32 was unwinnable on about 5% of seeds and needed 86% of all loot on average. Quotas are therefore capped at 75% of the mean loot of their depth (`DEPTH_QUOTA_CAP`: 27 / 44 / 74), which only bites at depth 10 (27 = the structural floor, so every seed is winnable). Depth 14 holds a mean of 59 (least 48) and depth 18 a mean of 99 (least 82), so their quotas are untouched.
- **Sweep** (`scripts/balance_sweep.gd --level=N`, 300 seeds, the level's real depth, dives and quota):

| Level | Careful bot wins | Reckless bot wins | Careful haul (p10 / p50 / p90) | Best first dive |
| :--- | :---: | :---: | :--- | :---: |
| 0: 10 tiles, 3 dives, 27 | 100% | 75% | 31 / 36 / 40 | 12 |
| 1: 14 tiles, 4 dives, 44 | 66% | 43% | 32 / 48 / 60 | 12 |
| 2: 18 tiles, 2 dives, 20 | 52% | 28% | 15 / 20 / 27 | 12 |
| 3: 18 tiles, 3 dives, 32 | 68% | 23% | 24 / 34 / 44 | 12 |

  The opener is deliberately gentle, the second level is the first real test, and no level is won on dive 1 (best first dive 12 against a smallest quota of 20). The haul bands of the full-depth levels did not shift.

## 7. Removed from the earlier build

Forks and lanes, the Gadget Cache, the Shop and its gold, passive gear prices, quota tiers (Bronze/Silver/Gold), Quick Hook, Reach Claw and other Salvage extras, the Submarine Lock, the Power Winch cap on batteries per turn (spend is limited only by the 3 held), tier-based weight and oxygen penalties (every treasure is -1 / -1), and dormant vents.
