# System Topology (Graphify Dimension 1)

> Updated by Graphify on 2026-12-14 for the 3D Cairo Overworld + Single Café Arcade Roguelike architecture.

## Diagram

```mermaid
graph TD
  subgraph "Autoload Singletons"
    GS["GameState (4 Modes, Clothes EGP, Overtime Rage, Alignment)"]
    SR["SceneRouter (Scene Transitions)"]
    SFX["SfxSynth (CC0 OGG Pool + Procedural Synth Fallback)"]
  end

  subgraph "Shared Visual & UI Layer"
    THM["CyberTheme (UI Palette & Typography)"]
    CRT["LoFiCrtShader (Bayer Dither, 2-4 Color Quantization, Bloom, Aberration)"]
    BG25["SceneBackdrop25D (Shop / Salon Backdrops)"]
    RIG["PortraitRig (Character Portraits)"]
    CBOX["CutsceneBox (Dialogue Overlay)"]
    HUD["SharedHUD (Clock/+LATE, Wallet EGP, Farah SMS Alerts)"]
    PAUSE["PauseMenu (Esc Overlay)"]
    CONF["ConfirmDialog (Confirmation Modal)"]
  end

  subgraph "Entry & 3D Overworld"
    MENU["MainMenu (Sunlit Impasto <-> Split-Second CRT Flash)"]
    CALL["PhoneCall (Easy / Medium / Hard / Cozy)"]
    STREET["CairoStreet3D (3D Street & Cyber El-Sa3ada Interior)"]
    P3D["Player3D (Nimble CharacterBody3D + Dash + CC0 GLB)"]
  end

  subgraph "The Café Arcade (2D Lo-Fi Roguelike)"
    ARCADE["CafeArcade (SubViewport 480x270 + CRT Bezel + Draft/Forge UI)"]
    ARENA["ArenaGenerator (Streaming Brawlhalla Archipelago Chunks)"]
    P2D["ArcadePlayer (Super Meat Boy Physics + 4-Class Arsenal + Orb Slots)"]
    ENT2D["ArcadeEntities (20:1 Enemies, Crystal Towers, Magnetic Orbs, Edge Pings)"]
    BOSS["MathArtBosses (5 Real-Time Procedural Background Bosses)"]
    CARDS["CardSystem (JSON Deck + CardGenerator LLM Seam + Forge Merge)"]
    DECK[("data/arcade_cards.json")]
  end

  subgraph "Story Resolution"
    SHOP["OutfitHunt (Sherlock Hidden-Object Boutique)"]
    END["FamilyEnding (3x3 Alignment + Overtime Rage + Merge Callouts)"]
  end

  MENU --> CALL
  MENU --> STREET
  MENU --> CRT
  CALL --> CBOX
  CALL --> STREET
  STREET --> P3D
  STREET --> HUD
  STREET --> ARCADE
  STREET --> SHOP

  ARCADE --> CRT
  ARCADE --> ARENA
  ARCADE --> P2D
  ARCADE --> ENT2D
  ARCADE --> BOSS
  ARCADE --> CARDS
  CARDS --> DECK
  ARCADE --> HUD

  SHOP --> BG25
  SHOP --> RIG
  SHOP --> HUD
  SHOP --> END
  END --> BG25
  END --> CBOX
  END --> RIG

  PAUSE --> CONF
  PAUSE --> SR
  PAUSE --> SFX
  ARCADE --> GS
  STREET --> GS
  CARDS --> GS
  END --> GS
  SHOP --> GS
```

## Analysis Notes

- **Critical paths:** `MainMenu -> PhoneCall -> CairoStreet3D -> CafeArcade -> OutfitHunt -> FamilyEnding`, with `GameState`, `SceneRouter`, and `SfxSynth` serving as global singletons.
- **Risk areas:** `SubViewport` coordinate mapping for mouse aiming in `CafeArcade`; keeping `CardGenerator` deterministic offline with an extensible seam for future tiny-LLM card synthesis; preventing bullet-hell cap breaches in `ArcadePlayer`/`ArcadeEntities`.
- **Removed dead code:** Legacy 6 SCAMPER minigames (`01_autopilot_route`..`06_rewind_run`), `AntGrid`, `MinigameBase`, legacy 2D hub, and legacy 2D ship entities.
