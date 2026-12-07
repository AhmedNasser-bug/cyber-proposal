# System Topology (Graphify Dimension 1)

This diagram maps the top-level modules and dependency boundaries of **Cyber Proposal** in Godot 4.7.2.

```mermaid
graph TD
  subgraph "Autoload Singletons"
    GS["GameState (Run State, EGP Earned, Wallet, Alignment, Catalog)"]
    SR["SceneRouter (Scene Transitions)"]
    SFX["SfxSynth (Procedural WAV Audio Pool & Delay)"]
  end

  subgraph "Visual & Narrative Atmosphere"
    THM["CyberTheme (Obsidian / Amber / Cobalt UI)"]
    BG25["SceneBackdrop25D (2.5D Cairo, Cafe, Shop, Salon, Space)"]
    RIG["PortraitRig (6 Expressive Animated Characters)"]
    CBOX["CutsceneBox (Two-Portrait Typewriter Dialogue)"]
  end

  subgraph "Entry & Hub"
    MENU["MainMenu"]
    CALL["PhoneCall (Difficulty Select + Intro Cutscene)"]
    HUB["CyberCafeHub (6 PC Stations + Ammo Sayed)"]
  end

  subgraph "Shared Core & UI"
    HUD["SharedHUD (Deadline, Timer, Earned EGP, Wallet, Zone)"]
    PAUSE["PauseMenu (Esc Overlay)"]
    CONFIRM["ConfirmDialog"]
    MG_BASE["MinigameBase (Timer, Shake, Vignette, Results)"]
    GRID["AntGrid (2.5D Langton Rule + Zone Tiles + Ghost Route)"]
    PAL["Palette (Unified Visual Colors)"]
    ENT["Shared Entities (Vanguard, WardenDrone, EgyptianPound, CivilianPod)"]
    SIL["SilhouetteIcon (Shop Vector Silhouettes)"]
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
    END["FamilyEnding (3x3 Alignment Cutscenes)"]
  end

  MENU --> BG25
  MENU --> CALL
  CALL --> CBOX
  CALL --> HUB
  HUB --> BG25
  HUB --> CBOX
  HUB --> MG1
  HUB --> MG2
  HUB --> MG3
  HUB --> MG4
  HUB --> MG5
  HUB --> MG6
  HUB --> SHOP
  SHOP --> SIL
  SHOP --> CBOX
  SHOP --> END
  END --> BG25
  END --> CBOX

  CBOX --> RIG
  CBOX --> SFX
  CBOX --> THM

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
  MG_BASE --> SFX
  MG_BASE --> HUD
  MG_BASE --> BG25
  MG_BASE --> ENT
  ENT --> PAL
  GRID --> PAL

  PAUSE --> CONFIRM
  PAUSE --> SR
  PAUSE --> SFX
  SHOP --> CONFIRM
  SHOP --> GS
  END --> GS
  CALL --> GS
  HUB --> SR
```
