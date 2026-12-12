# Cyber Proposal: SCAMPER Minigames and Alignment

**Cyber Proposal** is a Godot 4.7.2 game combining a narrative cyber-café hustle with 6 SCAMPER-driven shooter + Langton's-ant puzzle minigames, a Sherlock-style hidden-object outfit shop (*Put to other use*), and a 3×3 alignment ending system. Each minigame intentionally demonstrates one core HCI principle from the course rubric by giving the player good design first and then taking it away.

---

## Prerequisites

- **Godot Engine:** `4.7.2-stable` (Forward Plus / GDScript 2.0)
- **Git:** `2.x+`
- **Node.js:** `18+` (only required if using the optional `@coding-solo/godot-mcp` server)

---

## Quick Start

1. Clone the repository and open **Godot 4.7.2**.
2. Click **Import** and select `project.godot` in the repository root.
3. Press **F5** (or run `res://scenes/menus/main_menu.tscn`) to launch the full playable flow (`Main Menu → Phone Call → Cyber Café Hub → Minigames / Outfit Hunt → Family Ending`).

### Headless CLI Validation

```powershell
# Import resources and rebuild .godot/ class_name cache
Godot_v4.7.2-stable_win64_console.exe --headless --path . --import

# Boot the main scene headlessly and quit after a few frames
Godot_v4.7.2-stable_win64_console.exe --headless --path . --quit-after 3

# Run the 8-suite automated headless playtest suite
Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/playtest_suite.gd
```

---

## Optional: Godot MCP Setup (`Coding-Solo/godot-mcp`)

Teammates using MCP-enabled coding assistants can configure [`Coding-Solo/godot-mcp`](https://github.com/Coding-Solo/godot-mcp):

1. Copy `.mcp.json.example` to `.mcp.json` (git-ignored) or add the `"godot"` entry to your global MCP config.
2. Replace `GODOT_PATH` with the full path to your local `Godot_v4.7.2-stable_win64.exe` binary.
3. Restart/reload your IDE or MCP client so it connects to the server.

---

## Directory Layout & Module Ownership

| Path | Purpose | Primary Owner |
| --- | --- | --- |
| `autoload/` | Global state (`GameState`) & scene routing (`SceneRouter`) | Shared Kit Team |
| `core/constants/` | Unified visual palette (`Palette`) | Shared Kit Team |
| `core/ant_grid/` | Shared Langton's-ant + zone tile grid (`AntGrid`) | Shared Kit Team |
| `core/entities/` | Shared entities (`Vanguard`, `WardenDrone`, `EgyptianPound`, `CivilianPod`) | Shared Kit Team |
| `core/minigame_base.gd` | Base `MinigameBase` lifecycle & timer/EGP interface | Shared Kit Team |
| `ui/` | `SharedHUD`, `PauseMenu` (Esc), and `ConfirmDialog` | Shared Kit Team |
| `scenes/menus/` | `MainMenu` & `PhoneCall` (difficulty selection) | Hub Owner |
| `scenes/hub/` | `CyberCafeHub` (2.5D Egyptian cyber café hub with 6 named regulars & Ammo Sayed) | Hub Owner |
| `scenes/minigames/01_autopilot_route/` | Minigame 1 — Substitute (*Visibility of system status*) | Minigame 1 Owner |
| `scenes/minigames/02_ripple_fire/` | Minigame 2 — Combine (*Feedback*) | Minigame 2 Owner |
| `scenes/minigames/03_color_code/` | Minigame 3 — Adapt (*Consistency*) | Minigame 3 Owner |
| `scenes/minigames/04_frequency_overload/` | Minigame 4 — Modify (*Simplicity / Hick's law*) | Minigame 4 Owner |
| `scenes/minigames/05_deadmans_lane/` | Minigame 5 — Eliminate (*Error prevention*) | Minigame 5 Owner |
| `scenes/minigames/06_rewind_run/` | Minigame 6 — Reverse (*User control and freedom*) | Minigame 6 Owner |
| `scenes/shop/` | `OutfitHunt` — Put to other use (*Recognition over recall*) | Hub / Shop Owner |
| `scenes/endings/` | `FamilyEnding` — 3×3 alignment reaction screen | Hub / Shop Owner |
| `docs/` | GDD (`GDD.md`), `TEAM_SPLIT.md`, and `architecture/` Mermaid specs | Everyone |
| `assets/` | Sprites, SFX, music, fonts, shaders, themes | Art / Audio / Team |
| `tests/` | Headless GDScript & integration tests | Everyone |

---

## Team Git Workflow (6–7 People)

- **Main branch (`main`)** stays bootable at all times (`--headless --import` + `--quit-after 3` pass with zero errors).
- Work on short-lived feature branches named by module:
  - `feat/shared-kit`, `feat/shared-hud`, `feat/ant-grid`
  - `feat/mg-01-autopilot`, `feat/mg-02-ripple-fire`, `feat/mg-03-color-code`
  - `feat/mg-04-frequency`, `feat/mg-05-deadmans-lane`, `feat/mg-06-rewind-run`
  - `feat/hub-cafe`, `feat/shop-outfit-hunt`, `feat/ending-reactions`
- **Avoid merge conflicts:**
  - Keep minigame edits isolated inside `scenes/minigames/<your_minigame>/`.
  - Treat `autoload/`, `core/`, and `ui/` as shared contracts — coordinate changes in PRs rather than editing them silently inside minigame branches.
  - Never commit `.godot/`, `.mcp.json`, or `builds/`.

---

## Documentation

- [Changelog](CHANGELOG.md)
- [Playtest & Iteration Report](docs/PLAYTEST_REPORT.md)
- [Game Design Document](docs/GDD.md)
- [Creative Direction](docs/CREATIVE_DIRECTION.md)
- [Asset References & Inventory](docs/ASSET_REFERENCES.md)
- [Team Split & Milestones](docs/TEAM_SPLIT.md)
- [System Topology](docs/architecture/SYSTEM_TOPOLOGY.md)
- [Data & Alignment Flow](docs/architecture/DATA_FLOW.md)
- [Scene State Machine](docs/architecture/SCENE_STATE_MACHINE.md)
