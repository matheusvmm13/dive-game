---
cursor:
  subagentId: "bc-dba32523-95ed-503c-bdc1-9c81b1180f38"
---

# TRENCH SHIFT — Game Design Document (GDD)

> **Working Title:** Trench Shift *(Project Codename: No Oxigen Included)*  
> **Genre:** Single-Player Turn-Based Tactical Push-Your-Luck Roguelike  
> **Engine Target:** Godot 4.7.2 (GDScript, 2D Integer-Scaled Pixel Art, GL Compatibility)  
> **Status:** Production-Ready Solo Vertical Slice Specification  
> **Scope:** One player diver, one trench, one 5-slot conveyor. The 4-week solo Godot slice below is the complete game loop.

---

## Document Overview & Front Matter

### Elevator Pitch
**Trench Shift** merges the suffocating push-your-luck descent of *Deep Sea Adventure* with the rhythmic 5-slot action conveyor of *Ark Nova*. Over three shrinking dives from a yellow submarine, you manage a 25-unit oxygen tank and a shifting row of five action cards—deciding when to burn a weak action to advance a stronger one, when to ride a current or winch a heavy haul home, and when to turn back before blacking out in the abyss.

### Design Pillars
1. **Conveyor Tempo Is the Skill Ceiling:** Every card gets stronger as it drifts right from Slot 1 to Slot 5. Playing a card early sacrifices immediate power to accelerate the cards behind it; holding out costs precious oxygen.
2. **Transparent Math, Zero Hidden Gotchas:** Every movement cost, current push, and post-turn oxygen tick is deterministically previewed on the board before you confirm.
3. **Compressing Risk Across 3 Dives:** Emptied tiles collapse between dives, pulling high-tier abyssal relics closer to the surface while turning your own blackout drops into late-dive jackpots.
4. **One-Handed Portrait Tactility:** Built natively for 9:16 thumb play—crisp 16-bit pixel art (*Celeste*, *Downwell*), mechanical tile-clack SFX, hissing oxygen valves, and ambient depth-reactive chiptune.

### Win & Lose Conditions
- **Run Structure:** Exactly **3 Dives** per run.
- **Victory (Quota Met):** Finish Dive 3 with **≥ 45 Banked Points** remaining after submarine upgrades.
  - **Bronze Quota:** `45–64 pts` | **Silver Quota:** `65–84 pts` | **Gold Quota:** `85+ pts`.
- **Defeat:** Finish Dive 3 with **< 45 Banked Points**.
- **Blackout Rule:** Hitting `0 O2` in the trench ends the **current dive only** (not the run). All carried treasures drop into the **Abyssal Ruin Stack** at the bottom of the trench for later dives; previously banked points remain safe.

### Target Session Length & Platform Constraints
- **Target Run Length:** **8–15 minutes** (12–18 turns/dive × 3 dives ≈ 40–50 turns/run; ~12–15 sec/turn including preview and shop).
- **Primary Platform:** Mobile Portrait **9:16** (`270×480` native pixel canvas, 4× integer-scaled to `1080×1920`). Cross-platform desktop/web builds render the same 9:16 vertical viewport centered over deep-sea parallax sidebars.
- **Aesthetic & Audio Direction:** 16-bit pixel sprites with palette shifting by depth—Sunlit Turquoise (`#2DD4BF`/`#0EA5E9`) → Twilight Indigo (`#1E3A8A`) → Midnight Violet (`#1E1B4B`) → Bioluminescent Abyss (`#090D1F` with cyan/amber highlights). Tactile mechanical audio: brass ratchet clacks on conveyor shifts, pressurized valve hiss on O2 ticks, ceramic clinks on treasure pickup, and an ambient chiptune bed that strips percussion and lowers a low-pass cutoff as `O2 ≤ 8`.

---

## 1. Game Loop & State Machine

### Core Variables & Formulas
Every dive starts at **Depth `0` (Yellow Submarine)** with `O2 = 25` (`MaxO2 = 25`) and the conveyor reset to default order:
`[Slot 1: Tow Cable | Slot 2: Rebreather | Slot 3: Salvage | Slot 4: Sonar | Slot 5: Propellers]`.

```text
EffectiveStrength (S) = SlotIndex + BatteriesSpent         # SlotIndex ∈ [1..5], BatteriesSpent ∈ [0..2], S ∈ [1..7]
TotalWeight (W)       = Σ(t.weight for t in Carried) + TempWeight
TurnO2Drain (D)       = 1 + Σ(t.o2_penalty for t in Carried)
MoveSpaces (Prop L1)  = max(0, S - W)
```

> **Note on Weight vs. Treasures Carried:** For Tier 1–2 treasures, `weight = 1` and `o2_penalty = 1`, so `W == TreasuresCarried` and `D == 1 + TreasuresCarried`. Tier 3–4 abyssal relics introduce heavier O2/weight penalties (see Section 3) to heighten late-dive push-your-luck.

### Single-Turn State Machine
A turn is the player's action, then environment, then oxygen, then turn end.

```text
[PHASE 0: TURN_START]
  ├─ Check Turn 1 Submarine Lock: if Depth == 0, player MUST play Propellers (or Gadget + Propellers) to enter Depth ≥ 1.
  └─ Refresh preview cache (movement range, current push, O2 drain).

[PHASE 1: PRE_ACTION (Optional, Free)]
  └─ Player may play up to 1 Gadget Card from hand (max 1 Gadget/turn; 0 conveyor shift).
     • Gadgets with an O2 cost cannot be activated if CurrentO2 ≤ Cost (must remain ≥ 1 O2).

[PHASE 2: CONVEYOR_ACTION (Required)]
  ├─ Option A — Execute Card (Slots 1–5):
  │    1. Spend 0–2 Battery Tokens (S = SlotIndex + BatteriesSpent).
  │    2. Resolve Card Effect at strength S (Move / Grab-Drop / O2 / Sonar / Ascend).
  │    3. Slide played card to Slot 1; shift cards originally in Slots [1 .. SlotIndex-1] right by +1.
  │    4. Immediate Extraction Check: if Player is now at Depth 0 → JUMP TO DIVE_EXTRACT.
  └─ Option B — Recycle Card (Slots 2–5 only; illegal from Depth 0):
       1. Discard effect; slide chosen card to Slot 1; shift cards to its left right by +1.
       2. Gain +1 Battery Token (capped at MaxBatteries = 5).

[PHASE 3: ENVIRONMENT_RESOLUTION (Player Tile)]
  ├─ Thermal Vent (if landed on active Vent): O2 = min(MaxO2, O2 + 2); set NextTurnTempWeight = +1; mark Vent Dormant for this dive.
  ├─ Ocean Current (if ended action on Current and not Current-immune):
  │    • Push player 1–2 tiles in current direction (ignores Weight, stops before TrenchEnd).
  │    • Max 1 current push per turn (no chain-pushes).
  │    • Immediate Extraction Check: if Current pushes Player to Depth 0 → JUMP TO DIVE_EXTRACT.
  └─ Clear previous turn's TempWeight; promote NextTurnTempWeight → TempWeight.

[PHASE 4: OXYGEN_DRAIN]
  ├─ Calculate Drain = max(1, TurnO2Drain - ScrubberReduction)  # ScrubberReduction from Rebreather L2 if played this turn.
  ├─ O2 = O2 - Drain.
  └─ If O2 ≤ 0 → JUMP TO PLAYER_BLACKOUT.

[PHASE 5: TURN_END]
  └─ Increment TurnCounter; return to PHASE 0.
```

### Single Dive & Full 3-Dive Run Loop
1. **Dive Start:** Place the player at Depth `0` (`O2 = 25`). Reset conveyor order, reactivate all Thermal Vents. Battery Tokens (up to 5) and Gadget hand (up to 3) carry over from prior dives.
2. **Dive Loop:** Repeat the state machine until the Player either **Extracts** (reaches Depth `0` from `Depth ≥ 1`) or **Blacks Out** (`O2 ≤ 0`).
3. **Dive Resolution:**
   - **On Extract:** Reveal all carried treasures, add their point values to `BankedPoints`.
   - **On Blackout:** Carried treasures are removed from inventory, flipped **face-up**, and stacked onto the **Abyssal Ruin Stack** at `TrenchEnd`. Player keeps prior `BankedPoints`.
4. **Trench Collapse (After Dive 1 & Dive 2):** Every **Empty Sand** tile vanishes; deeper tiles slide upward (see Section 3 for exact Mini-Fork collapse rules).
5. **Submarine Intermission (After Dive 1 & Dive 2):** Spend `BankedPoints` to flip/upgrade Action Cards to Level II (max `3` upgraded cards per run) or purchase Passive Gear (3 random offers).
6. **Run End (After Dive 3):** Evaluate `BankedPoints` against the `45 / 65 / 85` Quota tiers.

### Critical Edge Cases
These must be unit-tested in Week 1–2:

1. **0 O2 Mid-Action vs. End-of-Turn:**
   - Optional O2-spending effects (e.g., *Emergency Overclock*) are disabled if `O2 ≤ Cost`.
   - If a forced effect ever drops `O2 ≤ 0` mid-action, **Blackout triggers immediately**—remaining movement cancels, conveyor shift completes, loot drops to the Abyssal Ruin Stack.
   - **Exact 0 O2 Save at Submarine:** Reaching Depth `0` during Phase 2 or Phase 3 triggers `DIVE_EXTRACT` **before** Phase 4 O2 Drain. Arriving at the Submarine with `1 O2` (even carrying 5 drain) is a safe extraction.
2. **Movement Clamps:**
   - **TrenchEnd:** Movement stops on the last open tile. You cannot step past the bottom of the trench.
   - **Submarine (`Depth 0`):** Entering Depth `0` during Phase 2 or Phase 3 triggers `DIVE_EXTRACT`. You never move to a negative depth.
   - **Mini-Forks:** Moving from a single-file tile into a Fork Split lets the player choose Lane A or Lane B. Collapse still prunes lanes independently (Section 3).
   - **Ocean Current:** Free push, ignores Weight, max one per turn, stops before `TrenchEnd`. This is the main source of free extra tiles.
3. **Zero-Movement Action Play:** Playing `Propellers` when `MoveSpaces == 0` is legal (shifts card to Slot 1), but Tap-to-Preview displays an amber prompt: `"0 Move — Recycle for +1 ⚡ instead?"` (except at Slot 1 where Recycle is unavailable).

---

## 2. Action Card Balancing & Upgrades

### Conveyor Mechanics & Battery Tokens (`⚡`, Ark Nova X-Token Equivalent)
- **Conveyor Shift Rule:** Playing or Recycling the card in `SlotIndex = k` moves it to `Slot 1` and shifts every card in `Slots [1 .. k-1]` right by `+1`. Cards in `Slots [k+1 .. 5]` do not move.
- **Battery Token Storage:** `MaxBatteriesHeld = 5`. Persists across dives within a run.
- **Earning Battery Tokens:**
  1. **Recycle Action:** Slide any card in **Slots 2–5** to Slot 1 without executing its effect → `+1 ⚡`. (Illegal from Slot 1 or Depth 0.)
  2. **Card Bonuses:** `Salvage` at `S ≥ 5` (`+1 ⚡`), `Sonar` at `S ≥ 5` (`+1 ⚡`), `Tow Cable II` Quick-Hook (`S ≥ 4`, optional `+1 ⚡`), and `Rebreather` Overcharge (`2` excess O2 above `25` → `+1 ⚡`, cap `+1/turn` on L1, `+2/turn` on L2).
  3. **Gadgets & Passive Gear:** E.g., *Emergency Overclock*, *Spare O2 Canister* clutch bonus, *Capacitor Harness*.
- **Spending Battery Tokens:** Before confirming any Action Card play, spend `k ∈ {1, 2}` tokens (`MaxSpendPerTurn = 2`) to raise `EffectiveStrength` to `S = SlotIndex + k` (max `S = 7`).

### Exact Level I & Level II Card Specifications

#### 1. Propellers (Bidirectional Movement)
- **Direction:** Down (deeper) **or** Up (toward Sub); one direction per turn. Move `0` to `MoveSpaces` tiles (may stop on any legal tile in range).
- **Level I:** `MoveSpaces = max(0, S - W)`.
- **Level II (*Twin Turbines*):** `MoveSpaces = max(0, S + 1 - W)`. **Current Cut (`S ≥ 4`):** Ignore Ocean Current push at end of this turn.

| Effective Strength `S` | L1 Move (`W=0 / 1 / 2 / 3`) | L2 Move (`W=0 / 1 / 2 / 3`) | L2 Extra Perk |
| :---: | :---: | :---: | :--- |
| **1** | `1 / 0 / 0 / 0` | `2 / 1 / 0 / 0` | — |
| **2** | `2 / 1 / 0 / 0` | `3 / 2 / 1 / 0` | — |
| **3** | `3 / 2 / 1 / 0` | `4 / 3 / 2 / 1` | — |
| **4** | `4 / 3 / 2 / 1` | `5 / 4 / 3 / 2` | Current Cut |
| **5** | `5 / 4 / 3 / 2` | `6 / 5 / 4 / 3` | Current Cut |
| **6** | `6 / 5 / 4 / 3` | `7 / 6 / 5 / 4` | Current Cut |
| **7** | `7 / 6 / 5 / 4` | `8 / 7 / 6 / 5` | Current Cut |

#### 2. Salvage (Grab / Drop)
- **Drop Rule (L1 & L2):** At any `S ≥ 1`, instead of grabbing, you may **Drop** up to `S` carried treasures onto your current tile (must be Empty Sand or Abyssal Ruin Stack; dropped loot is face-up and immediately reduces `W` and `TurnO2Drain` before Phase 4).
- **Level I:** Grab `1` treasure on your current tile with `DotTier ≤ min(4, S)`.
- **Level II (*Hydraulic Claw*):** `MaxDotTier = min(4, S + 1)`. **Hot-Swap:** May Drop `1` carried treasure and Grab `1` treasure in the same action. **Reach Claw (`S ≥ 3`):** May grab from an adjacent tile (`±1` depth row or the parallel tile of a Mini-Fork) without moving.

| Effective Strength `S` | L1 Max Dot Tier & Bonus | L2 Max Dot Tier & Bonus |
| :---: | :--- | :--- |
| **1** | Grab `●` (Tier 1) | Grab `●●` (Tier 2) + Hot-Swap |
| **2** | Grab `●●` (Tier 2) | Grab `●●●` (Tier 3) + Hot-Swap |
| **3** | Grab `●●●` (Tier 3) | Grab `●●●●` (Tier 4) + Reach Claw (`±1` / cross-fork) |
| **4** | Grab `●●●●` (Tier 4) | Grab `●●●●` + Reach Claw + Hot-Swap |
| **5** | Grab `●●●●` + *(2nd item from Ruin Stack OR `+1 ⚡`)* | Grab up to **2 treasures** (current/adjacent/stack) + `+1 ⚡` |
| **6–7** | Grab `●●●●` + `+1 ⚡` + *ignore newly grabbed item's O2 drain this turn* | Grab up to **2 treasures** + `+1 ⚡` + *ignore their O2 drain this turn* |

#### 3. Rebreather (Oxygen Recovery)
- **Level I:** Restore `O2Gain = S` (capped at `MaxO2 = 25`). Overcharge: every `2` O2 above `25` converts to `+1 ⚡` (max `+1 ⚡`/turn).
- **Level II (*Closed-Circuit Scrubber*):** Restore `O2Gain = S` (capped at `25`) + **Scrubber Efficiency** (reduce THIS turn's `TurnO2Drain` by `floor(S / 2)`, minimum drain `1`) + **Vent Purge** (clears `TempWeight` immediately). Overcharge cap raised to `+2 ⚡`/turn.

| Effective Strength `S` | L1 O2 Gain | L2 O2 Gain | L2 Drain Reduction | Net O2 at `Drain=4` (L1 → L2) |
| :---: | :---: | :---: | :---: | :---: |
| **1** | `+1` | `+1` | `-0` | `-3 → -3` |
| **2** | `+2` | `+2` | `-1` | `-2 → -1` |
| **3** | `+3` | `+3` | `-1` | `-1 → 0` |
| **4** | `+4` | `+4` | `-2` | `0 → +2` |
| **5** | `+5` | `+5` | `-2` | `+1 → +3` |
| **6** | `+6` | `+6` | `-3` | `+2 → +5` |
| **7** | `+7` | `+7` | `-3` | `+3 → +6` |

> **Mathematical Anti-Stall Proof:** Playing `Rebreather` from Slot `S` moves it to Slot 1. Returning it to Slot `S` requires `S - 1` other turns, so one full cycle spans `1 + (S - 1) = S` turns. Even with `0` carried treasures (`Drain = 1/turn`, and L2 minimum drain = `1`), minimum O2 spent per cycle is `S × 1 = S`, while `O2Gain = S`. Thus `NetO2_per_cycle ≤ S - S = 0` for all `S ∈ {1..5}`. Infinite O2 or Overcharge Battery farming is mathematically impossible.

#### 4. Sonar (Intel, Gadgets & Conveyor Manipulation)
- **Scan Rule:** Revealed Mystery Tiles flip face-up permanently (even across dives if left uncollected). Default scan targets the nearest `N` unrevealed tiles below the player; player may tap-select any unrevealed tiles within range.
- **Level I:** Scan `S` tiles within range `Depth + 2×S`. Gadget hand limit = `3` (discard excess).
- **Level II (*Deep-Array Ping*):** Scan `S + 2` tiles anywhere in the trench (unlimited range). **Conveyor Nudge (`S ≥ 3`):** After Sonar shifts to Slot 1, you may swap any **2 adjacent cards** in the conveyor.

| Effective Strength `S` | L1 Effect | L2 Effect |
| :---: | :--- | :--- |
| **1** | Scan `1` tile | Scan `3` tiles + Draw `1` Gadget |
| **2** | Scan `2` tiles | Scan `4` tiles + Draw `1` Gadget |
| **3** | Scan `3` tiles + Draw `1` Gadget | Scan `5` tiles + Draw `2` Keep `1` + **Conveyor Nudge** |
| **4** | Scan `4` tiles + Draw `1` Gadget | Scan `6` tiles + Draw `2` Keep `1` + **Conveyor Nudge** |
| **5** | Scan `5` tiles + Draw `2` Keep `1` + `+1 ⚡` | Scan `7` tiles + Draw `2` Keep `2` + **Conveyor Nudge** + `+1 ⚡` |
| **6–7** | Scan `S` tiles + Draw `2` Keep `2` + `+1 ⚡` | Scan `S+2` tiles + Draw `3` Keep `2` + **Conveyor Nudge** + `+1 ⚡` |

#### 5. Tow Cable (Heavy-Haul Return)
- **Direction:** **Upward ONLY** (strictly toward Submarine / Depth `0`). Ascend `0` to `AscendSpaces` tiles (may stop on any legal tile in range).
- **Level I:** `AscendSpaces = ceil(S / 2)`. **Load-Rated:** Completely ignores `TotalWeight` (carries 4+ weight at full winch speed).
- **Level II (*Power Winch*):** `AscendSpaces = floor(S / 2) + 1`. Ignores `TotalWeight` **and** Downward Ocean Currents (`↓`) at end of turn. **Quick-Hook (`S ≥ 4`):** Before ascending, auto-grab `1` treasure on your current tile (any Dot Tier) **OR** gain `+1 ⚡`.

| Effective Strength `S` | L1 Ascend Spaces | L2 Ascend Spaces | Comparison vs. Propellers L1 at `W=3` |
| :---: | :---: | :---: | :--- |
| **1** | `1` | `1` | Tow L1 (`1`) beats Prop L1 (`0`) |
| **2** | `1` | `2` | Tow L1 (`1`) beats Prop L1 (`0`) |
| **3** | `2` | `2` | Tow L1 (`2`) beats Prop L1 (`0`) |
| **4** | `2` | `3` (+ Quick-Hook) | Tow L1 (`2`) beats Prop L1 (`1`) |
| **5** | `3` | `3` (+ Quick-Hook) | Tow L1 (`3`) beats Prop L1 (`2`) |
| **6** | `3` | `4` (+ Quick-Hook) | Tow L1 (`3`) ties Prop L1 (`3`) |
| **7** | `4` | `4` (+ Quick-Hook) | Tow L1 (`4`) ties Prop L1 (`4`) |

### Submarine Upgrade & Passive Gear Economy
Between dives, players spend `BankedPoints` at the Submarine. **Hard Cap:** At most **3 of 5** Action Cards can be upgraded to Level II per run (forcing build identity, *Ark Nova* style).

- **Action Card Flip Costs:** `1st Upgrade = 8 pts` | `2nd Upgrade = 12 pts` | `3rd Upgrade = 16 pts` (Total for 3 = `36 pts`).
- **Passive Gear Pool** (3 of the 5 below offered randomly per intermission; permanent for remaining dives):

| Passive Gear | Cost | Mechanical Effect | Build Synergy |
| :--- | :---: | :--- | :--- |
| **Titanium Fins** | `8 pts` | Reduce `TotalWeight` by `1` (min `0`) for `Propellers` movement. | Enables deep `Propellers` speed-runs without `Tow Cable II`. |
| **Aux O2 Tank** | `10 pts` | Increase starting & `MaxO2` from `25` to `29`. | Extends Dive 2–3 Abyssal pushes by 1–2 turns. |
| **Capacitor Harness** | `8 pts` | Start each dive with `2 ⚡` (instead of carryover only if `< 2`). | Guarantees immediate `S=6` / `S=7` power turns. |
| **Pressure Exosuit** | `12 pts` | Tier 3 & Tier 4 treasures have `o2_penalty = 1` instead of `2`. | Cuts late-dive O2 bleed nearly in half. |
| **Salvage Magnet** | `14 pts` | First treasure grabbed each dive has `weight = 0` for that dive. | Neutralizes a 4-Dot Abyssal Monolith (`weight = 2 → 0`). |

---

## 3. Trench Generation & Tile Economy

### Trench Layout (Dive 1 Initial State)
A fresh trench spans **24 Depth Rows** (`Depth 1–24`, beneath `Depth 0` Submarine), partitioned into **4 Biome Zones** of 6 rows each. Total base treasures generated per run = **21 Mystery Tiles** (plus 3 Thermal Vent tiles, 7 Ocean Current tiles, and parallel Mini-Fork lanes).

### 4 Treasure Dot Tiers & Economic Ratios

| Dot Tier | Depth Band (Dive 1) | Count / Trench | Point Range (Uniform Int) | Avg Pts | Weight (`W`) | O2 Penalty / Turn | Min Salvage Slot (L1 / L2) | Value per Upgrade Ratio (`Avg / 1st Upg 8pt`) |
| :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **`●` Tier 1 (Coastal)** | `1–6` | `6` | `2 – 5` | `3.5` | `1` | `+1` | `1 / 1` | `0.44×` (~2.3 tiles = 1st upgrade) |
| **`●●` Tier 2 (Twilight)** | `7–12` | `6` | `6 – 10` | `8.0` | `1` | `+1` | `2 / 1` | `1.00×` (1.0 tile = 1st upgrade) |
| **`●●●` Tier 3 (Midnight)** | `13–18` | `5` | `11 – 16` | `13.5` | `1` | `+2` | `3 / 2` | `1.69×` (1.13× 2nd upgrade `12pt`) |
| **`●●●●` Tier 4 (Abyssal)** | `19–24` | `4` | `18 – 26` | `22.0` | `2` | `+2` | `4 / 3` | `2.75×` (1.38× 3rd upgrade `16pt`) |

*Economic Sanity Check (Expected Run Trajectory):*
- **Dive 1:** Bank 2–3 Tier 1–2 treasures (`~14 pts`). Spend `8 pts` on 1st Upgrade (`6 pts` remaining).
- **Dive 2:** Collapse pulls Tier 2–3 up by 6–8 rows. Bank 2–3 Tier 2–3 treasures (`~26 pts` → `32 pts` total). Spend `12 pts` on 2nd Upgrade + `8 pts` Gear (`12 pts` remaining).
- **Dive 3:** Collapse pulls Tier 3–4 + Ruin Stack into Depth `5–14`. Bank 2–3 Tier 3–4 treasures (`~44–56 pts`). **Final Score: `56–68 pts` (Solid Silver)**; conservative un-upgraded play plateaus around `~42–48 pts` (borderline Bronze), proving upgrades yield `+15–22 pts` net ROI.

*Rebalance Note:* Friction in the trench comes from weight, oxygen drain, and Ocean Currents (Down-Currents slow the return; Up-Currents reward route planning). Playtest knob: if runs trend above Silver, add a `↓1` Current to Zone 4's single-file path before touching Dot Tier point ranges.

### Special Tiles & Hazard Generation Rules
Tiles can hold **one terrain feature** overlaid onto a Mystery/Sand slot.

1. **Empty Sand Tile:** Created whenever a Mystery Tile is picked up. Costs `1` Movement Strength during the current dive. Between dives, **vanishes during Trench Collapse**.
2. **Abyssal Ruin Stack:** Spawns at `TrenchEnd` whenever the **player** blacks out. Holds dropped treasures **face-up**, sorted highest-value on top (max `3` treasures per stack tile; overflow creates an adjacent stack at `TrenchEnd + 1`). Never collapses while holding `≥ 1` treasure; converts to Empty Sand once emptied.
3. **Ocean Currents (`↓1`, `↓2`, `↑1`, `↑2`):**
   - **Placement:** 7 per trench (`Zone 1: ↑1`, `Zone 2: ↓1` in Risky Fork + `↑1` in Safe Fork, `Zone 3: ↓2` in Risky Fork + `↓1` on the single-file path, `Zone 4: ↓2` and `↑2` pair).
   - **Rule:** Triggers in Phase 3 if the player ends their action on the tile. Pushes `1` or `2` tiles in arrow direction; ignores Weight, stops before `TrenchEnd`. Never chains into a second Current on the same turn.
4. **Thermal Vents:**
   - **Placement:** `3` per trench (1 each in Zones 2, 3, and 4; never on `Depth 1` or `TrenchEnd`).
   - **Rule:** Triggers in Phase 3 when the player ends their action on an active Vent → `+2 O2` (cap `25`) and `+1 TempWeight` for the entire next turn (affects `Propellers` movement only, NOT `TurnO2Drain`). Becomes **Dormant** for the rest of the dive; reactivates at the start of the next dive. Never collapses between dives.
5. **2-Lane Mini-Forks:**
   - **Placement:** Exactly **2 Mini-Forks** per trench — **Fork 1** in Zone 2 (`Depth 8–10`, 3 rows) and **Fork 2** in Zone 3 (`Depth 14–17`, 4 rows).
   - **Lane Composition:**
     - **Safe Lane (Left):** Standard zone Dot Tier, `1` Up-Current (`↑1`) or Thermal Vent.
     - **Risky Lane (Right):** Upgrades `1–2` treasures by `+1 Dot Tier` (e.g., an early 3-Dot in Zone 2, early 4-Dot in Zone 3) **plus** `1` guaranteed Gadget Cache (`+1` random Gadget on pickup), guarded by `1` Down-Current (`↓1` or `↓2`) that makes the return trip costly.
   - **Mini-Fork Collapse Rule (Exact):** Between dives, Empty Sand collapses **independently within each lane**.
     - If Lane A shrinks to 1 tile while Lane B still has 3 tiles, Lane A becomes a **1-tile shortcut** linking directly to the bottom merge tile (emergent Dive 2–3 routing).
     - When a lane reaches `0` non-empty tiles, that lane is pruned and the Fork unwraps back into a single-file path using the remaining lane.

### Worked Turn Example (Dive 2, Mid-Trench Tension)
- **State:** `Depth 9`, `O2 = 13`, Carrying `1× Tier 2 (W=1, O2=1)` + `1× Tier 3 (W=1, O2=2)` → `W = 2`, `TurnO2Drain = 1 + 3 = 4/turn`. `Batteries = 1 ⚡`. Conveyor: `[1: Salvage, 2: Rebreather, 3: Sonar, 4: Propellers L1, 5: Tow Cable L1]`. An `↑1` Current sits at `Depth 6`.
- **Play:** Player selects `Tow Cable L1` (`Slot 5`, `0 ⚡` spent) → `AscendSpaces = ceil(5 / 2) = 3` (ignores `W = 2`).
- **Resolution:**
  - Step 1: `Depth 9 → 8` (1 strength).
  - Step 2: `Depth 8 → 7` (1 strength).
  - Step 3: `Depth 7 → 6` (1 strength; lands on `↑1` Up-Current).
  - Conveyor shifts: `[1: Tow Cable, 2: Salvage, 3: Rebreather, 4: Sonar, 5: Propellers]`.
  - Phase 3 (Current): `↑1` pushes Player `Depth 6 → 5` (free!).
  - Phase 4 (O2 Drain): `O2 = 13 - 4 = 9`.
- **Result:** Player cleared **4 depth rows** (3 winch + 1 free current) while hauling heavy loot, setting up `Propellers` at Slot 5 (`5 - 2 = 3` tiles, or `4` tiles with `1 ⚡`).

---

## 4. Gadget Cards (8 One-Time Tactical Tools)

**Acquisition & Rules:** Drawn via `Sonar`, found in Risky Fork Gadget Caches, or occasionally bundled in events. Hand limit = **`3` Gadgets** (persists between dives). Play **max `1` Gadget per turn** during Phase 1 as a **free action** (costs `0` conveyor shifts); burned on use.

| # | Gadget Name | Exact One-Time Effect | Primary Conveyor / Hazard Synergy |
| :-: | :--- | :--- | :--- |
| **1** | **Conveyor Clutch** | Slide any `1` Action Card **2 slots to the right** (clamped at Slot 5; displaced cards shift left by 1). | Rockets a Slot 3 `Tow Cable` or `Salvage` straight to Slot 5 for an emergency extraction or 4-Dot grab. |
| **2** | **Reverse Gear** | **Swap** the Action Cards currently in **Slot 1** and **Slot 5**. | Immediately replays the exact card you used last turn (e.g., back-to-back `S=5 Propellers` or double `Tow Cable`). |
| **3** | **Ballast Balloon** | Attach to `1` carried treasure: its `weight` and `o2_penalty` become **`0`** for the rest of this dive (still scores full points; still drops on blackout). | Completely neutralizes a 4-Dot Abyssal Monolith (`-2 W, -2 O2/turn`). |
| **4** | **Hydro-Anchor** | **Flip** the direction of `1` Ocean Current tile within `4` depth rows for the rest of the dive (`↓2` becomes `↑2`). | Converts a punishing Risky Lane Down-Current into a weight-ignoring upward elevator. |
| **5** | **Thermal Siphon** | Usable on or adjacent (`±1`) to any Thermal Vent (even **Dormant**): gain **`+4 O2`** (cap `25`) and suffer `0` TempWeight. | Re-taps a spent Vent on the return climb when `Rebreather` is stranded at Slot 1–2. |
| **6** | **Spare O2 Canister** | Immediately restore **`+5 O2`** (cap `25`). **Clutch Bonus:** If `O2 ≤ 6` before use, also gain **`+1 ⚡`**. | Classic push-your-luck safety valve that rewards cutting dives dangerously close. |
| **7** | **Magnetic Grapple** | Pull `1` uncarried treasure from any tile within `2` depth rows (including across a Mini-Fork lane) into inventory, ignoring Salvage Dot Tier limits. | Snipes a Risky Lane 4-Dot relic from the Safe Lane without entering a `↓2` Current. |
| **8** | **Emergency Overclock** | Pay **`2 O2`** (requires `O2 ≥ 3`) to immediately gain **`+2 ⚡`**. | Converts spare surface/mid-trench oxygen into an instant `S=7` power turn (`Salvage`, `Propellers`, or `Tow Cable`). |

---

## 5. Mobile Portrait UI/UX & Game Feel

### 9:16 Portrait Screen Layout (`270×480` Logical / `1080×1920` Scaled)

```text
┌──────────────────────────────┐
│ TOP HUD (10% — 48px logical) │  D:14 | DIVE 2/3 | ★ 24/45 | [████████░░ 18 O2 (-3/t)]
├──────────────────────────────┤
│                              │
│  TRENCH VIEWPORT             │  Vertical scrolling 16-bit trench
│  (54% — 260px logical)       │  • Submarine docked at Depth 0
│                              │  • Single-file & 2-lane Mini-Forks
│                              │  • Player sprite + tethered loot bubbles
│                              │  • Predictive tile overlays (range, current)
├──────────────────────────────┤
│ GADGET & BATTERY TRAY (11%)  │  [G1] [G2] [G3]  |  ⚡⚡⚡○○  [+1⚡] [+2⚡]
├──────────────────────────────┤
│ 5-SLOT ACTION CONVEYOR (25%) │  ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐
│ (Primary One-Hand Thumb Zone)│  │ 1 │ │ 2 │ │ 3 │ │ 4 │ │ 5 │
│                              │  │TOW│ │O2 │ │SLV│ │SNR│ │PRP│
│                              │  └───┘ └───┘ └───┘ └───┘ └───┘
└──────────────────────────────┘
```

### One-Handed Tap-to-Preview / Tap-to-Confirm Flow
Designed so the player never loses a run to a misclick and never needs two hands:
1. **Tap 1 (Enter Preview):** Tap any Action Card in Slots 1–5.
   - Card elevates `+12px` (48px scaled) with a bright `S = N` badge.
   - **Predictive Tile Highlighting:**
     - **Cyan Fill:** Safe destination (`post-turn O2 ≥ 6`).
     - **Amber Fill:** Danger zone (`1 ≤ post-turn O2 ≤ 5`).
     - **Pulsing Red Fill + Skull Icon:** Fatal destination (`post-turn O2 ≤ 0` → Blackout).
     - **Curved Ghost Arrow:** Post-action Ocean Current push landing tile.
   - **Predictive Oxygen Bar:** Top O2 gauge splits into solid remaining O2 + a flashing segment showing exact drain (`18 → 15 O2`), turning red if fatal.
   - **Conveyor Ghost Arrows:** Small brass chevrons animate below Slots `1 .. k-1` showing the post-play shift.
   - **Inline Modifiers:** While previewing, tapping `[+1⚡]` / `[+2⚡]` live-updates all reachable tiles and O2 math; tapping the small `[Recycle +1⚡]` tab above a Slot 2–5 card switches preview to Recycle mode.
2. **Tap 2 (Confirm):**
   - **Targeted Cards (`Propellers`, `Sonar` manual select):** Tap any highlighted destination tile to execute immediately.
   - **Non-Targeted Cards (`Rebreather`, `Salvage` single-option, `Tow Cable`):** Tap the elevated card a second time (or tap the glowing `CONFIRM` tile banner) to execute.
   - **Cancel:** Tap empty ocean water or another card to switch/cancel with zero latency.

### Pixel Art Juice, Animations & Haptics
- **Conveyor Shift:** `180ms` ease-out cubic slide with `2px` overshoot + mechanical brass click SFX + `UIImpactFeedbackGenerator (Light)` haptic. Level II cards feature gold/teal borders with a diagonal pixel sheen every 4 seconds.
- **Movement:** `110ms/tile` thruster puff trail (pixel bubbles trailing opposite direction).
- **Treasure Grab:** `40ms` hitstop freeze-frame + 8-particle sparkle burst + ceramic clink SFX + `Medium` haptic.
- **Oxygen & Blackout:** Rebreather triggers a pressurized valve hiss + teal bubble ring. At `O2 ≤ 5`, screen edges pulse a subtle crimson vignette, chiptune drops into a muffled low-pass filter, and each turn start fires a soft double-thump heartbeat haptic. Blackout dims the helmet cone over `350ms` as carried loot detaches and sinks into the Abyssal Ruin Stack.

---

## 6. MVP Scope & 4-Week Prototyping Roadmap (Solo Godot 4.x)

### Strict MVP Boundary
- **In-MVP (Vertical Slice):** Full 3-dive run loop, 24-row trench generator with 2 Mini-Forks and Trench Collapse, all 5 Action Cards (Level I & II), Battery Tokens + Recycle, all 4 Treasure Dot Tiers, Ocean Currents, Thermal Vents, Abyssal Ruin Stack, **8 Gadget Cards**, **5 Passive Gear items**, Tap-to-Preview/Confirm portrait UI, player pixel sprite + SFX.
- **Explicitly Cut from MVP / Post-Slice:** Ascension/Depth Ranks, meta-progression unlocks, daily seeded leaderboards, dynamic multi-stem soundtrack (use 1 looping ambient chiptune + low-pass bus effect in MVP), tutorial pop-up script (use concise 1-line card tooltips instead), cloud saves.
- **Pacing & Edge Cases:** Ocean Currents, Tow Cable (weight ignored), and trench collapse carry the free-displacement and jackpot beats. Weeks 1–2 must test: current push stopping at `TrenchEnd`, trench-end clamp, Depth 0 extract-before-drain, mini-fork lane choice, and the zero-move Propellers recycle prompt.

### Recommended Godot 4.x Architecture
- `res://src/core/` (pure GDScript, zero Node dependencies for fast unit testing):
  - `TrenchGraph.gd` — Ordered list of `SingleRow` and `ForkBlock { left: Array[TileData], right: Array[TileData] }`, plus deterministic collapse and player pathfinding (current stop, trench-end, fork choice).
  - `ConveyorState.gd` — 5-slot array, shift/swap/clutch/reverse operations, Battery Token accounting.
  - `TurnResolver.gd` — Strict state machine (Phases 0–5, ending in `TURN_END`) + stateless `simulate_action()` function powering **both** execution and Tap-to-Preview (guarantees preview never desyncs from actual resolution!).
- `res://src/ui/` — `TrenchViewport.gd` (`Node2D` pixel board + Tween animations), `ConveyorBar.gd`, `OxygenGauge.gd`, `SubmarineShop.gd`.

### 4-Week Solo Prototyping Schedule

| Week | Focus & Deliverable | Concrete Godot Implementation Tasks | Exit Criteria (Playtest Gate) |
| :---: | :--- | :--- | :--- |
| **Week 1** | **Greybox Core Engine & Math** | Build `TrenchGraph.gd`, `ConveyorState.gd`, `TurnResolver.gd` for the Phase 0–5 machine. All 5 Level I cards, Battery Recycle, and unit tests for current stop-at-trench-end, trench-end clamp, 0 O2 edge cases, mini-fork lane choice, and Rebreather anti-stall. Render with colored `ColorRect` placeholder tiles. | Playable 1-dive greybox in a 9:16 window; edge-case unit tests pass (`GUT` or headless GDScript test runner). |
| **Week 2** | **Full 3-Dive Loop & Hazards** | Implement Mini-Fork generation + independent lane collapse, Ocean Currents, Thermal Vents, Abyssal Ruin Stack from player blackout, Submarine Intermission shop (Level II card flips + 5 Passive Gear), and `simulate_action()` predictive preview (range, current ghost, O2 split). | Complete 3-dive run playable start-to-finish with Quota win/lose screen; 10 internal playtests confirm 8–15 min run time and 45/65/85 score spread. Pacing check: currents, Tow Cable, and collapse carry free-displacement and jackpot beats. |
| **Week 3** | **8 Gadgets & Portrait UX Polish** | Implement all 8 Gadgets as data-driven `Resource`s. Full Tap-to-Preview / Tap-to-Confirm (cyan/amber/red tile fills, O2 drain split bar, conveyor shift arrows, Recycle warning) and touch/mouse parity. | Zero misclick fatalities across 10 one-handed phone playtests (Android/iOS export or touch emulation); every Gadget triggers cleanly with preview support. |
| **Week 4** | **16-Bit Art Pass, Audio & Balance Freeze** | Paint/integrate `16×16` pixel tileset, diver sprite, submarine, 4 biome depth palettes, particle bursts (bubbles, treasure sparkle), mechanical SFX + low-pass O2 filter, haptics, and a numerical balance pass on Tier point ranges, current strengths, and vent placement. | Ship-ready solo vertical slice exported for Web/Android/Desktop; external playtesters complete a full run without external explanation. |
