# System Topology (Graphify Dimension 1)

This diagram maps the top-level modules and dependency boundaries of **Cyber Proposal** in Godot 4.7.2.

```mermaid
graph TD
  subgraph "Autoload Singletons"
    GS["GameState (Run State, Shards, EGP, Alignment)"]
    SR["SceneRouter (Scene Transitions)"]
  end

  subgraph "Entry & Hub"
    MENU["MainMenu"]
    CALL["PhoneCall (Difficulty Select)"]
    HUB["CyberCafeHub"]
  end

  subgraph "Shared Core & UI"
    HUD["SharedHUD (Clock, Timer, Shards, Zone)"]
    PAUSE["PauseMenu (Esc Overlay)"]
    CONFIRM["ConfirmDialog"]
    MG_BASE["MinigameBase"]
    GRID["AntGrid (Langton Rule + Zone Tiles)"]
    PAL["Palette (Unified Visual Colors)"]
    ENT["Shared Entities (Vanguard, WardenDrone, AetherShard, CivilianPod)"]
  end

  subgraph "SCAMPER Paid Gigs"
    MG1["01 Autopilot Route"]
    MG2["02 Ripple Fire"]
    MG3["03 Color Code"]
    MG4["04 Frequency Overload"]
    MG5["05 Deadmans Lane"]
    MG6["06 Rewind Run"]
  end

  subgraph "Shop & Resolution"
    SHOP["OutfitHunt (Sherlock Shop)"]
    END["FamilyEnding (3x3 Alignment Matrix)"]
  end

  MENU --> CALL
  CALL --> HUB
  HUB --> MG1
  HUB --> MG2
  HUB --> MG3
  HUB --> MG4
  HUB --> MG5
  HUB --> MG6
  HUB --> SHOP
  SHOP --> END

  MG1 --> MG_BASE
  MG2 --> MG_BASE
  MG3 --> MG_BASE
  MG4 --> MG_BASE
  MG5 --> MG_BASE
  MG6 --> MG_BASE

  MG1 --> GRID
  MG2 --> GRID
  MG3 --> GRID
  MG6 --> GRID

  MG_BASE --> GS
  MG_BASE --> SR
  MG_BASE --> HUD
  MG_BASE --> ENT
  ENT --> PAL
  GRID --> PAL

  PAUSE --> CONFIRM
  PAUSE --> SR
  SHOP --> CONFIRM
  SHOP --> GS
  END --> GS
  CALL --> GS
  HUB --> SR
```
