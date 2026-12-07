# Team Split & Semester Execution Plan (6–7 People)

This plan keeps merge conflicts low and aligns every teammate's deliverable directly with the HCI course rubric.

---

## Phase 1 — Week 1: Shared Kit (Everyone)

Before splitting into individual minigames, the team aligns in Figma and lands the shared core:

1. **Menus & Dialogs:** `MainMenu`, `PhoneCall` (difficulty selection), `PauseMenu` (`Esc`), and `ConfirmDialog`.
2. **HUD & State:** `SharedHUD`, `GameState` autoload (clock, Shards, EGP, difficulty multipliers), and `SceneRouter`.
3. **Unified Visual Kit:** `Palette` constants plus base placeholder/art scenes for `Vanguard`, `WardenDrone`, `AetherShard`, and `CivilianPod`.
4. **Shared Puzzle Grid:** `AntGrid` (`core/ant_grid/`) supporting rule cells (`dark`/`teal`), step forward/reverse, and zone tiles (`lane`, `rush`, `push`, `mirror`).

---

## Phase 2 — Module Ownership Split

Each minigame lives in its own isolated folder under `scenes/minigames/` and inherits from `MinigameBase`.

| Module / Track | Folder | SCAMPER Lens | HCI Rubric Principle | Assigned Owner |
| --- | --- | --- | --- | --- |
| **Hub, Shop & Endings** | `scenes/hub/`, `scenes/shop/`, `scenes/endings/` | Put to other use | Recognition over recall | *TBD (Hub Owner)* |
| **1. Autopilot Route** | `scenes/minigames/01_autopilot_route/` | Substitute | Visibility of system status | *TBD (Dev 1)* |
| **2. Ripple Fire** | `scenes/minigames/02_ripple_fire/` | Combine | Feedback | *TBD (Dev 2)* |
| **3. Color Code** | `scenes/minigames/03_color_code/` | Adapt | Consistency | *TBD (Dev 3)* |
| **4. Frequency Overload** | `scenes/minigames/04_frequency_overload/` | Modify | Simplicity (Hick's law) | *TBD (Dev 4)* |
| **5. Deadman's Lane** | `scenes/minigames/05_deadmans_lane/` | Eliminate | Error prevention | *TBD (Dev 5)* |
| **6. Rewind Run** | `scenes/minigames/06_rewind_run/` | Reverse | User control and freedom | *TBD (Dev 6)* |

*(If the team has 6 people instead of 7, the Hub Owner pairs with one lightweight system or UI polish task after Week 1.)*

---

## Phase 3 — Playtesting & Tuning (Final Weeks)

- Playtest the full loop with **5 external testers**.
- Log per-minigame metrics:
  - Shards earned (mean / max / min per difficulty)
  - Deaths / civilian pod hits / rewinds used
  - Completion rate within `90s` / `60s` / `40s`
- Tune `MAX_POSSIBLE_SHARDS` per difficulty, EGP shop prices, and hint cooldowns so **Good (≥75%)**, **Neutral (40–74%)**, and **Evil (<40%)** thresholds feel fair.
- Record the final presentation demo video highlighting each minigame's 1-to-1 HCI principle.
