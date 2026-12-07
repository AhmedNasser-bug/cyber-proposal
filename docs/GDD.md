# Cyber Proposal: SCAMPER Minigames and Alignment — Game Design Document

> **Author:** @Ahmed Eldaly (Dec 7, 2026)  
> **Engine:** Godot `4.7.2-stable` (GDScript 2.0)

---

## 1. Overview

*Cyber Proposal* keeps the core proposal narrative and introduces two structural additions: every gig minigame blends the space shooter with the rule-driven Langton's-ant puzzle, and the ending is determined by a 3×3 alignment grid.

- **Story:** The hero decides to propose today. His girlfriend calls and asks *"When are you getting here?"* — his answer sets the difficulty. He earns money doing paid gigs at an Egyptian cyber café, buys what he can at an outfit shop, and arrives at her family's house.
- **6 SCAMPER Minigames + 1 Shop Lens:** 6 paid gigs map 1-to-1 onto the 6 HCI rubric principles while blending shooter and ant-puzzle mechanics. The 7th SCAMPER lens (*Put to other use*) becomes the **Outfit Hunt** shop, reusing Sherlock-style hidden-object mechanics.
- **3×3 Alignment Endings:** The family reacts to his outfit. Outfit style sets **Lawful / Neutral / Chaotic**, and total Egyptian Pounds earned (% of max at chosen difficulty) set **Good / Neutral / Evil**, selecting 1 of 9 reactions.

> **Puzzle Context Assumption:** "The puzzle game context" refers to the Langton's-ant rule grid (dark/empty cell: turn right; teal/charged cell: turn left; the cell flips) combined with tile zones (`lane`, `rush`, `push`, `mirror`).

---

## 2. Shared Rules & Economy

Every minigame uses the same clock rules, currency, and visual language so the player learns the vocabulary once.

### 2.1 Difficulty & Timer

The arrival time chosen during the opening phone call sets every minigame's countdown and EGP pay multiplier (starting values to tune during playtesting):

| Arrival Time | Mode | Seconds per Minigame | EGP Multiplier |
| --- | --- | --- | --- |
| 9 PM | Relaxed | 90 | ×1.0 |
| 7 PM | Normal | 60 | ×1.5 |
| 5 PM | Rush | 40 | ×2.0 |

### 2.2 Egyptian Pounds (EGP — Score & Currency)

- Each minigame pays **Egyptian Pounds (`EGP`)** directly as bi-metallic 1 EGP coins and gig payouts. The cumulative total earned across all minigames (`total_egp_earned`) is the high score.
- Earned EGP goes straight into the player's spendable wallet (`egp_balance`) for the **Outfit Hunt** shop.
- For alignment, total EGP earned is evaluated as a **percentage of the maximum possible at the selected difficulty**, ensuring Relaxed and Rush players are judged fairly.

### 2.3 Unified Visual Language

Each color and silhouette has one invariant meaning across all minigames:

| Asset | Visual Look | Always Means |
| --- | --- | --- |
| **The Vanguard** | Cobalt-blue starfighter | Player |
| **Void Warden & Drones** | Jagged, crimson eyes | Danger, obstruction, penalty |
| **Egyptian Pounds (`EGP`)** | Bi-metallic gold-and-silver 1 EGP coins | Score and spendable money |
| **Civilian Pods** | Rounded, white | Protect — never shoot |
| **Rule Cells** | Dark cell, teal charged cell | Ant rule: dark turns right, teal turns left, cell flips |
| **Ghost Route** | Dotted cobalt line | Predicted next path |
| **Zone Tiles** | Grey stripes (`lane`), green chevrons (`rush`), purple arrows (`push`), magenta frame (`mirror`) | Movement rules change inside |
| **Arena** | Dark deep-space grid | Play space |

### 2.4 Shared HUD & Controls

- **Shared HUD:** Global clock, Minigame timer, Total EGP earned, Spendable Wallet EGP, Current zone, Pause hint (`Esc`).
- **Pause & Confirmation Dialogs:** `Esc` pauses gameplay (`Resume`, `Restart`, `Main Menu`, `Exit`). Confirmation dialogs guard destructive or irreversible actions (`Restart`, `Exit`, leaving a gig early, and shop checkout).

---

## 3. SCAMPER Map (All 7 Lenses)

| SCAMPER Lens | Scene / Minigame | Shooter + Puzzle Mix | HCI Principle |
| --- | --- | --- | --- |
| **Substitute** | 1. Autopilot Route | Steering replaced by ant rule; place charged cells while ghost route previews flight | Visibility of system status |
| **Combine** | 2. Ripple Fire | Every missed shot flips a cell; Warden drones follow the ant rule so shots alter paths | Feedback |
| **Adapt** | 3. Color Code | Platformer zone tiles adapted into space sectors; final corrupted sector flips color rules | Consistency |
| **Modify** | 4. Frequency Overload | Weapon keys grow from 2 to 8, matched to shield colors, then fold back to 2 smart keys | Simplicity (Hick's law) |
| **Put to other use** | Outfit Hunt (Shop) | Sherlock hidden-object mechanic reused as a clothes shop paid with gig earnings | Recognition over recall |
| **Eliminate** | 5. Deadman's Lane | No fire button: auto-fire paired with safe lane tiles shielding civilian pods | Error prevention |
| **Reverse** | 6. Rewind Run | Ant rule runs backwards to undo moves; limited rewinds per run | User control and freedom |

---

## 4. The 6 Paid-Gig Minigames

Each minigame teaches its HCI principle experientially: **give the player good design first, then take it away**, letting them feel the difference without lecture text.

### 4.1 Autopilot Route (*Substitute — Visibility of system status*)
- **Play:** The Vanguard flies itself on the ant-rule grid. Before launch and during flight on a cooldown, charge cells to steer through Egyptian Pound clusters and around Wardens.
- **Payout (EGP):** Every EGP coin collected on the route + exit gate completion bonus.
- **Escalation:** Ghost route preview shrinks from 20 steps ahead down to 5.
- **HCI Takeaway:** Full state visibility keeps planning calm; hiding future state causes mistakes.

### 4.2 Ripple Fire (*Combine — Feedback*)
- **Play:** Classic space shooter where missed shots flip the grid cell they hit, redirecting ant-rule Warden drones.
- **Payout (EGP):** Drone kills + combo bonus for 3 consecutive hits without a miss.
- **Escalation:** Later waves delay hit flash/audio by `0.5s`, then mute feedback for one wave, before restoring instant feedback on the final wave.
- **HCI Takeaway:** Aim degrades immediately when feedback lags or disappears, then snaps back upon restoration.

### 4.3 Color Code (*Adapt — Consistency*)
- **Play:** Race through sectors built from zone tiles (`lane`, `rush`, `push`, `mirror`), grabbing EGP coins and dodging Wardens.
- **Payout (EGP):** Coins collected + time bonus at exit.
- **Escalation:** The final sector is *corrupted*: green (`rush`) pushes and purple (`push`) accelerates.
- **HCI Takeaway:** Learned mental models fail painfully when visual consistency is violated.

### 4.4 Frequency Overload (*Modify — Simplicity / Hick's law*)
- **Play:** Wardens arrive with color-coded shields; fire the matching weapon frequency key to break them.
- **Payout (EGP):** Reward per shield broken + speed bonus for fast matches.
- **Escalation:** Active frequency keys expand `2 → 4 → 8`, then a final **Simplify** upgrade collapses them back into 2 context-smart keys.
- **HCI Takeaway:** Choice reaction time climbs logarithmically with options and drops immediately when simplified.

### 4.5 Deadman's Lane (*Eliminate — Error prevention*)
- **Play:** No manual fire button. The Vanguard auto-fires down its lane while civilian pods drift among Wardens. Safe `lane` tiles constrain movement for stretches.
- **Payout (EGP):** Wardens destroyed; hitting a civilian pod deducts EGP.
- **Escalation:** Fewer safe lane tiles, denser civilian pods, and one stretch with zero protective lanes.
- **HCI Takeaway:** Structural constraints prevent costly mistakes far better than warnings alone.

### 4.6 Rewind Run (*Reverse — User control and freedom*)
- **Play:** The Vanguard flies by the reversible ant rule through a hazard field; rewind step by step to undo bad paths and re-charge cells.
- **Payout (EGP):** Coins collected + bonus per unused rewind.
- **Escalation:** Available rewinds drop `Unlimited → 3 → 1 → 0`.
- **HCI Takeaway:** Undo encourages bold exploration; removing it causes paralysis.

---

## 5. Outfit Hunt: Sherlock-Style Hidden-Object Shop

- **SCAMPER Lens:** *Put to other use* · **HCI Concept:** *Recognition over recall*
- **Reference:** *Sherlock Holmes and The Hound of The Baskervilles* (Frogwares, 2010)
- **Play:** Inside a cluttered clothes shop, ~9 outfit pieces (3 per style) and an optional box of sweets hide among junk.
- **Item Panel:** Displays each piece's **silhouette** (recognition over recall) and price in **EGP**; unaffordable items are greyed out.
- **Timer & Hints:** The global clock continues ticking; a hint button recharges faster on Relaxed and slower on Rush.
- **Checkout:** Selected pieces preview on the hero, followed by a confirmation dialog.

### Style → Lawful/Chaotic Axis

| Style | Example Pieces | Order Alignment |
| --- | --- | --- |
| **Formal** | Tailored suit, tie, polished shoes | Lawful |
| **Smart casual** | Blazer with jeans, clean sneakers | Neutral |
| **Wild** | Shorts, flip-flops, gaming jersey | Chaotic |

Mixed outfits take the alignment of whichever style holds the majority of equipped pieces *(tie-breaker defaults to Neutral)*.

---

## 6. Endings: 3×3 Family Reaction Grid

- **Order Axis:** Outfit style (`Lawful`, `Neutral`, `Chaotic`)
- **Moral Axis:** Total EGP earned as % of difficulty maximum:
  - `≥ 75%` → **Good**
  - `40% – 74%` → **Neutral**
  - `< 40%` → **Evil** *(story: failed gigs mean keeping patrons' money without delivering)*
- **Optional Box of Sweets:** Adds an extra line of dialogue at the family house.
- **Scope:** Each of the 9 reactions is 1 illustrated screen with 2 lines of dialogue.

---

## 7. Rubric Fit & Scope Guardrails

- **Hub:** Flat top-down room or clickable patron board (no 2.5D isometric).
- **Minigames:** 1 focused arena per minigame (~40–90s run).
- **Shared Kit Reuse:** `AntGrid` is built once and shared across *Autopilot Route*, *Ripple Fire*, *Color Code*, and *Rewind Run*.
- **Mandatory Rubric UI:** Main menu, `Esc` pause (`Resume`, `Restart`, `Main Menu`, `Exit`), confirmation dialogs (`Restart`, `Exit`, `Leave Gig`, `Checkout`), and always-visible HUD status.
