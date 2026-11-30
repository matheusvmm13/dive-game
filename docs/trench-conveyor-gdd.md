# Trench Shift (codename: No Oxigen Included) - GDD snapshot

> **Sole source of truth: [`core-rules-mvp-constraints.md`](core-rules-mvp-constraints.md)** (locked 2026-11-30). This file restates those rules for the build and lists, in one place, every call the rules left open. If the two ever disagree, the locked rules win and this file is wrong.

Single-player, turn-based tactical roguelite for mobile portrait (9:16, 270x480 integer-scaled), 16-bit pixel art. **No AI opponents. No shop currency.** Research Points are the only progression metric.

## 1. Structure

- A **level** gives the player **X dives (2-4)** to bank a **Target Research Point Quota**.
- Each dive: **25 Max Oxygen**, **3 Backpack Slots**, a 5-slot Action Conveyor, a trench of face-down tiles.
- Surface with Oxygen > 0: carried treasure banks as Research Points, then the **Reward Draft**.
- Blackout (0 Oxygen): the dive ends at once, carried treasure drops into **one Abyssal Ruin Stack on the very bottom tile**, and there is no Reward Draft.

### Turn sequence

1. **Oxygen drain** at the start of the turn: `1 + treasures carried`. 0 Oxygen is an immediate blackout.
2. **Boost / gadgets (optional):** spend Battery Tokens (+1 Strength each) and/or play a Gadget Card (one-time use, does not shift the conveyor).
3. **Action or Flush:** play one conveyor card at Strength `X = slot + batteries spent`, **or** flush the Slot 5 card to Slot 1 unused for +1 Battery.
4. **Belt shift:** the used or flushed card slides to Slot 1; the cards to its left move one slot right.
5. **Tile triggers:** end-of-turn terrain (Ocean Current push). Then the next turn begins at step 1.

Batteries: **max 3 held** (a Battery Slot boost raises it). Earned by flushing Slot 5, special treasure, Gadget Cards, and Level II Sonar. The conveyor starts each dive as Tow Cable, Rebreather, Salvage, Sonar, Propellers (slots 1-5).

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
- **Reward Draft** (one of three cards), by Research Points banked on that dive:
  - 1-7: Common Gadget Card.
  - 8-15: Rare Gadget Card **or** Suit Stat Boost (+3 Max O2 / +1 Battery Slot).
  - 16+: permanent Action Card upgrade (I to II) **or** Passive Suit Module.

## 5. Presentation (unchanged by the realignment)

Portrait 9:16 at 270x480. Tap-to-Preview / Tap-to-Confirm: selecting a card highlights reachable tiles from the same `TurnMachine.simulate()` the real turn uses (cyan 6+ Oxygen left, amber 1-5, red blackout). The conveyor sits in the bottom thumb zone with a **FLUSH** tab on Slot 5. Depth palette shifts from turquoise to abyss. Placeholder drawn pixel art and synthesized SFX; haptic hooks on every cue. UI text is ASCII-only (the Web export ships no system fonts).

## 6. Assumptions and intentional gaps

The locked rules are silent on these. They are implemented as stated here and are the first things to confirm or change.

| Area | Call made |
| :--- | :--- |
| Level numbers | Dive count per level is `2 + seed mod 3`; quota is `6 + 8 x dives` (22 / 30 / 38). Placeholders |
| Early win | Reaching the quota ends the level immediately after that dive's Reward Draft, even with dives left. Running out of dives below quota loses |
| Special treasures | "Battery from special treasures" is named in the rules but no such treasure exists yet; batteries come from flushing, gadgets and Level II Sonar |
| Multi-level campaign | Not built. A finished level offers a new level on the next seed |
| Reward Draft at 0 points | Treated as the lowest band (Common Gadget) |
| Reward Draft pool | Cards in an offer are distinct. 16+ never offers an upgrade or module already owned; a maxed build falls back to Rare Gadgets |
| Gadget catalogue | The eight earlier gadgets are kept (Conveyor Clutch, Reverse Gear, Ballast Balloon, Hydro-Anchor, Thermal Siphon, Spare O2 Canister, Magnetic Grapple, Emergency Overclock). Common: Spare O2 Canister, Reverse Gear, Emergency Overclock, Thermal Siphon. Rare: the other four |
| Gadget limits | Hand of 3 and at most 1 gadget per turn are kept from the earlier design (not in the locked rules). A gadget reward or Salvage draw is a "keep 1" offer, so a full hand can swap |
| Passive Suit Modules | Placeholders: Titanium Fins (-1 Propellers weight), Capacitor Harness (start dives with 2 Batteries), Salvage Magnet (first pickup each dive is weightless) |
| "Ahead" for Sonar | Deeper than the diver |
| Tow Cable cost | Charged per tile actually moved (a coral smash costs a pull point but no Oxygen); Level II rounds up. A pull may never take the last Oxygen |
| Coral cost | Each smash costs 1 movement point from the card in play (Propellers, Tow Cable, Current pushes are blocked by coral instead) |
| Vent timing | Triggers when the diver enters the tile (moving through counts); standing still does not re-trigger. Vents never go dormant |
| Ruin Stack | Counts every treasure inside for drain and weight, but one Backpack Slot. Dropping a stacked treasure drops only that one. A hazard on the bottom tile is kept and the stack sits one tile below it |
| Flush | Spends no batteries, works at Depth 0, and still shifts the belt at the 3-battery cap |
| Submarine lock | The old "must dive first" rule is removed; any legal play works at Depth 0 |
| Generator | 14-tile trench: 7 mysteries (richer with depth, bottom tile 4-5 dots), 1 down and 1 up current, 1 vent, 2 coral, rest sand; the first tile is always safe |
| Trench per dive | Persistent between dives (sand vanishes, everything else stays); a new level gets a new trench |

## 7. Removed from the earlier build

Forks and lanes, the Gadget Cache, the Shop and its gold, passive gear prices, quota tiers (Bronze/Silver/Gold), Quick Hook, Reach Claw and other Salvage extras, the Submarine Lock, the Power Winch cap on batteries per turn (spend is limited only by the 3 held), tier-based weight and oxygen penalties (every treasure is -1 / -1), and dormant vents.
