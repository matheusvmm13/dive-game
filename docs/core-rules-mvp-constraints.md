# Core Game Rules & MVP Constraints

Locked 2026-11-30. Sole foundation for design, balancing, UI, and code. Do not add AI opponents, separate shop currencies, or unrequested mechanics.

## 1. Game Structure & Turn Flow

- **Genre & View:** Single-player, turn-based tactical roguelite; PC 16:9 HD (base 1280×720); 16-bit Celeste-inspired pixel art. No AI opponents in the MVP.
- **Level Structure:** Each level gives the player X Dives (e.g. 2–4) to reach a Target Research Point Quota.
- **Starting Stats:** 25 Max Oxygen per dive; 3 Backpack Slots max.
- **Turn Sequence:**
  1. **Oxygen Drain:** Lose `1 + [Number of Treasures Carried]` Oxygen at the start of the turn. Hitting 0 triggers an immediate blackout.
  2. **Boost / Gadgets (Optional):** Spend Battery Tokens (+1 Strength each) or play Gadget Cards (one-time-use; do not shift the conveyor).
  3. **Action OR Flush:** Play 1 card from the 5-Slot Action Conveyor at Strength X (X = current slot 1–5), OR flush a card from **Slot 3, 4 or 5** to Slot 1 without using its effect (soft cycle). Only the **Slot 5** flush gains +1 Battery Token; flushing Slot 3 or 4 just cycles the belt. Slots 1–2 cannot flush. Flush never spends Battery. *(Amended 2026-11-30: was Slot 5 only.)*
  4. **Belt Shift:** Used/flushed card slides to Slot 1; cards to its left shift one space right.
  5. **Tile Trigger:** Resolve end-of-turn tile effects (Ocean Current, Thermal Vent, etc.).
- **Surfacing vs. Blackout:**
  - **Safe Return:** Reach the submarine with Oxygen > 0 → the **Salvage Press** (amended 2026-11-30): each carried relic is Banked (its points count toward the quota) or Melted into a new tool; confirm once every relic is assigned.
  - **Blackout (0 Oxygen):** Dive ends immediately. Carried treasures drop into a single Abyssal Ruin Stack on the very bottom trench tile for the next dive (no Salvage Press). A blackout with dives left continues; a blackout on the last dive ends the run (END RUN screen with RETRY LEVEL / NEW LEVEL).

## 2. The 5 Action Cards (Level I / Level II at Strength X)

1. **Propellers**
   - Lvl I: Move up to `X - [Treasures Carried]` tiles down or up (min 1 if X > 0).
   - Lvl II: Ignore treasure weight; move up to X tiles freely.
2. **Salvage**
   - Lvl I: Pick up treasure on current tile with Dot Level ≤ X; OR drop 1 carried treasure onto an empty tile for +X Oxygen.
   - Lvl II: Pick up with Dot Level ≤ X+2 (draw 1 Gadget if Dot Level ≥ 4); OR drop 1 for +X+2 Oxygen.
3. **Rebreather**
   - Lvl I: Restore +X Oxygen (up to Max O2).
   - Lvl II: Restore +X Oxygen AND ignore treasure oxygen drain on the next turn.
4. **Sonar**
   - Lvl I: Reveal exact point values of X mystery tiles ahead.
   - Lvl II: Reveal X+2 mystery tiles ahead; +1 Battery Token if a 4-Dot or 5-Dot tile is revealed.
5. **Tow Cable**
   - Lvl I: Pull X tiles upward (ignores weight; costs 1 Oxygen per tile pulled).
   - Lvl II: Pull X+2 tiles upward (ignores weight; costs 1 Oxygen per 2 tiles pulled).

**Battery Tokens:** Max 3 held. Earned by flushing the Slot 5 card to Slot 1 (the Slot 3–4 flushes earn none), from special treasures, or via Gadget Cards.

## 3. Trench Tiles & Terrain

- **Mystery Treasure Tile (1–5 Dots):** Face-down; shows tier dots only. Salvage Strength ≥ Dot Level to pick up. Becomes Empty Sand once collected.
- **Empty Sand Tile:** Costs 1 movement to cross this dive. Between dives, Empty Sand vanishes and deeper tiles slide upward.
- **Ocean Current:** Ending a turn here pushes the diver 1 tile in the arrow direction.
- **Brittle Coral:** Blocks movement until 1 extra Movement is spent to smash it → Empty Sand permanently.
- **Thermal Vent:** Crossing or stopping restores +2 Oxygen, but +1 Weight Penalty next turn.
- **Abyssal Ruin Stack:** All blackout drops on one bottom tile. Takes 1 Backpack Slot to pick up (Salvage Strength ≥ highest dot inside); awards all combined points if surfaced.

## 4. Treasure Values & Economy

- **No shop currency.** Research Points are the sole progression metric.
- **Treasure Tiers:** 1-Dot 2–3 pts; 2-Dot 4–6; 3-Dot 7–10; 4-Dot 12–15; 5-Dot 18–24. Every carried treasure: −1 Move and −1 O2/turn.
- **Salvage Press (replaces the Between-Dive Reward Draft; amended 2026-11-30):** After a safe surface every backpack relic is Banked or Melted. **Bank:** its points count toward the level quota (Research Points). **Melt:** it scores nothing and becomes one pick from a tray of 3: 1–2 dot relic → 3 Common Gadget Cards; 3–5 dot relic → 3 better options (Rare Gadget Cards, +3 Max O2, +1 Battery Slot, a Permanent Action Card Upgrade I → II, or a Passive Suit Module). Confirm when every relic is assigned; reaching the quota after confirm ends the level, running out of dives below it loses. Blackout never opens the Salvage Press.
