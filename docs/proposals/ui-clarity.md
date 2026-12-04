# Proposal: dive screen clarity (plan only, nothing here is built)

Status: proposal for the owner. Written on branch `m4-art` after the owner's play report of 2026-12-04. The four open decisions of section 5 were answered by the owner on 2026-12-04 and are folded into the mapping below. Nothing here is built.
`docs/ROADMAP.md` is not edited. Each fix below maps to a slice that already exists in ROADMAP M5, M6 or M7; where no slice has the room, the row says so and the owner decides.

## 1. What the audit found

Three things the owner read as bugs were correct rules that the screen did not explain:

| Owner saw | What the rule does | Why the screen failed |
| :--- | :--- | :--- |
| Breathe does not move the bar | Breathe restores X (its slot), then the next turn drains `1 + relics` at once. The tube showed only the net. At slot 1, or at 24/25 (cap), the net is 0. | No gain was shown. Fixed in `S4-fix-breathe` (tube rises, then falls; "O2 +X" and "O2 -drain" notes). |
| Propellers moved 1 under a "2" | Level I Propellers move `max(1, X - carried weight)`. | The card printed X. Fixed in `S4-fix-lesson` (the card prints the real power and a red `-N` weight chip). |
| A used card is back to "1" | A played card goes to slot 1 and the others slide right and grow, so X is the slot, not a fixed number. | Only a small `1>2` chip hints at it. Not fixed: see rows C3 and L1. |

The rest of this file audits every element, then proposes fixes in the project's style: in-dive text minimal, icon first, so tooltips, an on-demand legend and better icons come before permanent labels.

## 2. Element audit

Legend of the columns: **Means** (the rule behind it), **Confusing** (what a first-time player cannot tell), **Fix** (proposal). Slice ids point to ROADMAP; "new" marks a part no slice covers.

### 2.1 Left column

| Element | Means | Confusing | Fix | Slice |
| :--- | :--- | :--- | :--- | :--- |
| O2 tube (`O2Gauge`): bubble icon, 25 cells, figure below | Air left. 0 is a blackout. Preview flashes the cells a card would change. | The tube has no unit and no maximum; the white flash on selection is unexplained; the cap (25) is invisible. | Tooltip "Air: 12 of 25. 0 = blackout." A small tick at the cap. Keep the new rise-then-fall animation and notes. Tooltip also lists the next drain. | S5-04 (tooltip text from `HudModel`), S5-06 (REQ-UI-013) |
| Drain chevrons under the tube | Next turn's drain: `1 + relics carried`. | A chevron count is not a number; nobody learns that each carried relic adds one. | Tooltip "Next turn: -2 air (1 + 1 relic)". Chevrons turn amber while a relic is carried (they already do). | S5-04 |
| Depth track (`DepthTrack`): double chevron, diamond, figure | Depth in tiles from the sub; the diamond is the diver. | The figure has no label; the track length (trench length) is not read; no mark for the fork or the floor. | Tooltip "Depth 3 of 10". Painted marks at the fork rows and the floor (ART_BIBLE depth marks). | S5-04 |
| Gutter text `0/27 AP`, `SHALLOWS - 3`, `DIVES - QUOTA 27`, `D:0` (`DiveScreen` `Left` labels) | Archived points over the quota; stratum; dives and quota; depth. | Debug-looking text that repeats the gauges; "AP" is jargon; "3" and "27" are unlabelled; it competes with the icon-first goal. | Remove the permanent text. Move AP and quota to the quota gauge tooltip, the stratum and dive count to a small plaque ("Dive 1 of 3"), depth to the track tooltip. | S5-04 (HUD as objects; deletes the text) |

### 2.2 Right column

| Element | Means | Confusing | Fix | Slice |
| :--- | :--- | :--- | :--- | :--- |
| Quota gauge (`QuotaGauge`): gem, bar, `0/27` | Archived points toward the stratum quota; the ghost segment is the carried relics' points. | `0/27` has no unit; the ghost of carried points reads as a second bar; no hint that points only count once archived. | Tooltip "Archived 0 of 27 points. Carried relics (+6 to +9) count only if you Archive them at the Bench." Ghost drawn hatched, not solid. | S5-04 (ledger plaque, REQ-UI-008) |
| Pack panel: cylinder icon and 3 slots | Backpack: each carried relic uses slots; stacks count as one. | An empty pack is three dark boxes; a full pack gives no reason why Propellers slow down. | Tooltip per slot (relic tier, points when known, drain +1, weight). Tooltip on the panel: "Each relic: -1 air per turn and slows Propellers." | S5-04, S5-06 |
| Power Cell chips `1 2 3` (bolt icons) | Spend that many Power Cells on the selected card: X rises by that number. | Look like level or slot numbers; disabled state does not say "you have 0 cells"; no mention that the cost is the number. | Tooltip "Spend 2 Power Cells: card power +2". Show the rack as filled/empty bolts so the stock is visible. | S5-04 (Power Cell rack) |
| Tool chips (`GADGET`) | One-use tools in hand, played with a card. | Initials only; empty slots look broken. | Tooltip with the tool name and effect (already `DisplayNames.tool`; add the effect line). Hide the panel until a tool exists (already done). | S5-04, S5-06 |
| Gutter text `24/25 O2 (-1/T)` (`Right` label) | Air, maximum and next drain. | Duplicates the tube; `/T` is cryptic. | Remove (the tube tooltip carries it). | S5-04 |

### 2.3 Trench

| Element | Means | Confusing | Fix | Slice |
| :--- | :--- | :--- | :--- | :--- |
| Lit tiles (cyan border) | Tiles the selected card can reach this turn; white and brighter = the focused one. | Colour alone says "reachable"; the three states (safe, low air, blackout) are not explained; before the fix some lit tiles ignored taps. | Keep one rule: lit = tappable now. Add the lip signals of REQ-UI-003 with the X glyph for a blackout. Legend entry (3.1). | S5-01 |
| Tile art (relic, sand, coral, vent, current, snag...) | Each kind has a rule (GDD). | Gems and sand tiles are not named; hidden relics all look alike by design. | Hover/focus tooltip with the tile name and effect (REQ-UI-013). | S5-01 (TooltipPanel), S5-06 |
| Fork lanes | Two lanes for a few rows; the lane is picked by moving into it and is locked inside. | Drawn since `S4-fix-reach-view` but with no sign that they are alternatives or that the other lane locks. | A bracket or lane marks and a tooltip "Fork: pick a lane. You cannot switch inside." Needs the M5 ledge art. | S5-01 (forks 144 px apart) |
| Diver + halo | The player. | Fine. | none | n/a |
| Submarine at the top | Surface; reaching it extracts. | No cue that moving back to row 0 ends the dive. | Tooltip "Surface: return here to bank your dive." | S5-01 / S5-06 |

### 2.4 Convoy (belt)

| Element | Means | Confusing | Fix | Slice |
| :--- | :--- | :--- | :--- | :--- |
| Card pods: icon, big number, caption | Card and its power X (slot plus Power Cells). Propellers prints the real power after weight. | The number is the slot, so it changes every turn; nothing says "the number is the slot"; the caption is 8 px; icons for Tow and Salvage are close. | Tooltip "Breathe, slot 2: restores 2 air." (name, effect with the number, source of the number). First-run legend line "the number is the slot". Larger icons (M4 card art). | S5-03 (REQ-UI-005 tooltip), S4-08 (card art) |
| Growth chip `1>2` (top left of a pod) | After you play, this card grows from 1 to 2. | Reads like a range or a version; the slide rule is never taught. | DECIDED (owner, 2026-12-04): follow S5-03, no slide preview. The `1>2` chip is dropped in S5-03, not before. The slide is taught by the legend (3.1) and the first-run overlay (3.4). | S5-03 (chip removal) |
| Level II gold badge | The upgraded card. | `II` is unexplained. | Tooltip lists both levels' effects. | S5-03 |
| Flush chips (cycle arrow, bolt `+1`) above slots 3-5 | Flush: discard that card to cycle the belt; slot 5 also earns a Power Cell. | Two arrow icons look identical; "+1" bolt is not tied to "Power Cell"; slot 3 and 4 do not say they give nothing. | Tooltips already exist in `FlushLabels.hint`; surface them on hover and focus. Hatch lamp on slot 5 (S5-03). | S5-03 (hatches) |
| Preview chips line (`[BREATHE +2] [DRAIN -1] [O2 12>13]`) | The turn simulation: effect, drain, air before and after. | Plain brackets in 8 px text; `12>13` looks like a range; shows only while a tile is focused for targeted cards. | A chip scene with icons (REQ-UI-005 "ChipStrip"): air icon, `+2`, drain icon `-1`, result. The tube shows the same drain before the play (3.6). | S5-03 (ChipStrip) |
| Confirm and cancel buttons | Commit or cancel the selected play. | Check and cross are fine; a second tap on the card also commits, which nothing says. | Tooltip "Confirm (Enter / tap the card again)". | S5-03, S7-05 |
| Refusal text | Why a play was denied. | Appears briefly in a corner label. | Keep near the belt (REQ-UI-016); add a shake of the pod. | S5-03 |

### 2.5 Coach and lesson

| Element | Means | Confusing | Fix | Slice |
| :--- | :--- | :--- | :--- | :--- |
| Coach panel (parchment, `STEP 1/6`) | The scripted lesson. | Lesson 1 locks input to one tile and one card; the other lit tiles used to look valid (fixed). The text says "Slot position = Action Power" but the first belt has Breathe in slot 1. | Keep the lock but light only the allowed tile (done). Rewrite the text to teach the slide and the weight. | S6-05 (lessons rewritten, `TutorialCoach.gd`) |
| Skip button | Leaves the lesson. | Fine. | none | n/a |

## 3. Proposed additions

### 3.1 On-demand legend (key) panel

- A button with a key icon (or the `L` key) opens one modal scene listing the icons of the screen with one line each: tube, drain chevrons, depth, quota gem, pack, bolt chips, lit tile, fork, card number, flush arrows, weight chip.
- Icon first: each row is the real icon at 2x and at most 8 words. It is the REQ-UI-013 text, reused, so the strings live in `DisplayNames` once.
- DECIDED (owner, 2026-12-04): the legend goes inside **S5-06** (every in-world name has a plain tooltip; the legend is its on-demand view). No new slice id.

### 3.2 Hover and focus tooltips

- One `TooltipPanel` (S5-01) shared by every HUD element. It opens on hover and on keyboard focus (`S7-05` makes every control focusable) with name, effect, and the number behind it ("slot 2 = restores 2").
- Maps to: **S5-01** (component), **S5-03** (cartridge text), **S5-04** (HUD text), **S5-06** (the rest), **S7-05** (focus path).

### 3.3 Plain labels where an icon stays ambiguous

- Only three need a permanent word, drawn small: the Power Cell chips ("cells"), the flush arrows on slots 3-4 ("cycle") and the surface row ("surface").
- Everything else loses its gutter text (rows 2.1 and 2.2). Maps to **S5-04**.

### 3.4 First-run coach overlay

- On the first dive of a fresh profile (after, or instead of, Training), a 4-step overlay dims the screen and rings one element at a time: the tube ("air runs out"), a card ("the number is the slot; played cards go to slot 1"), a lit tile, the quota gem. Skippable, shown once, stored in `tutorial.cfg`.
- Reuses `CoachOverlay` (S5-07 turns it into a scene) and the `TutorialCoach` prompt data.
- DECIDED (owner, 2026-12-04): the first-run overlay goes into **S6-05** (lessons rewritten), with no new slice id. S5-07 only supplies the scene it reuses.

### 3.5 Slide teaching without a preview

- Because S5-03 has no slide preview (decided), the rule "a played card goes to slot 1 and the others slide right and grow" is taught only by the legend (S5-06) and the first-run overlay (S6-05). The tooltip of each pod still says what the number is ("slot 2: restores 2 air").

### 3.6 Drain shown in the oxygen tube before the play

- DECIDED (owner, 2026-12-04): the tube preview shows the next drain before the card is played. While a card is selected the tube flashes the gain, the drain and the resulting figure as separate ranges (rise by X, fall by the drain), the same two steps the tube plays after the turn (`S4-fix-breathe`). The locked rules are unchanged: the drain still happens at the start of the next turn and the preview already used the real simulation; this only draws it as two parts.
- Maps to **S5-04** (Dive HUD as world objects: the O2 pipe is rebuilt there and its preview is drawn there). The text version, `DRAIN -1` in the chip line, is the `ChipStrip` of **S5-03**.

### 3.7 Turn feedback (already started)

- `S4-fix-breathe` brought back the floating "O2 +X / O2 -drain" notes and the tube animation. The same hook (`SideMeters.show_turn`) is where S5-05 (juice pass) adds relic pickup and Power Cell notes; `TurnFloaters` already has the DIVER anchor for relic notes and nothing draws it yet.

## 4. Suggested order

1. S5-01: `TooltipPanel` and the lip signals (everything else hangs tooltips on it).
2. S5-03: cartridge tooltips, removal of the `1>2` chip, `ChipStrip`.
3. S5-04: HUD objects, removal of the gutter text, tooltips, drain shown in the tube preview.
4. S5-06: legend, in-world names, empty states.
5. S6-05: first-run overlay and lesson text.
6. S7-05: tooltips on focus; S7-04: the motion toggle covers the new tube animation and notes.

## 5. Decisions (owner, 2026-12-04)

All four were answered on 2026-12-04 and are decided.

| # | Question | Decision | Slice |
| :--- | :--- | :--- | :--- |
| 1 | Is the legend a part of S5-06 or its own slice? | Inside S5-06. | S5-06 |
| 2 | Where does the first-run overlay live? | In S6-05, no new slice id. | S6-05 |
| 3 | Keep the `1>2` growth chip? | No. Follow S5-03 (no slide preview); the chip is dropped in S5-03, not now. | S5-03 |
| 4 | Show the drain in the tube preview before the card is played? | Yes. | S5-04 (tube), S5-03 (chip line) |
