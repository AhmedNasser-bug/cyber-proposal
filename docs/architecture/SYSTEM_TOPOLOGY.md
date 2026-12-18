# System Topology (Graphify Dimension 1)

> Updated by Graphify on 2026-12-18 for the v3.0 Interconnected 3D Cairo Overworld + Gang Beasts Avatars + Café Arcade Incremental/Brawlhalla Overhaul.

## Diagram

```mermaid
graph TD
  subgraph "Autoload Singletons"
    GS["GameState (4 Modes, Clothes EGP, Overtime Rage, Overworld Spawns, Outfit Equity)"]
    SR["SceneRouter (Street <-> Interior 3D Scenes <-> Arcade <-> Boutique)"]
    SM["SettingsManager (Graphics, CRT/Bloom Toggle, Audio, Input Rebinding)"]
    SFX["SfxSynth (CC0 OGG Pool + Procedural Synth Fallback)"]
  end

  subgraph "Shared Visual & UI Layer"
    THM["CyberTheme (UI Palette & Typography)"]
    CRT["LoFiCrtShader (Eye-Safe CRT / Clean Crisp Bypass, Mild Bloom & Scanlines)"]
    HELPER3D["Overworld3DHelper (Building Shells, Glass Storefronts, Material Tinting)"]
    AVATAR3D["GangBeastsAvatar3D (Wobbly Clay Rigs, Blink/Emotes, Live 3D Outfits & Sweets)"]
    BG25["SceneBackdrop25D (Boutique Shop Staging)"]
    RIG["PortraitRig (Character Portraits)"]
    CBOX["CutsceneBox (Dialogue Overlay)"]
    HUD["SharedHUD (Clock/+LATE, Wallet EGP, Farah SMS Alerts)"]
    PAUSE["PauseMenu (Esc Overlay + Live Settings)"]
    CONF["ConfirmDialog (Confirmation Modal)"]
  end

  subgraph "Entry & Interconnected 3D Overworld"
    MENU["MainMenu (Sunlit Impasto <-> Split-Second CRT Flash)"]
    CALL["PhoneCall (Easy / Medium / Hard / Cozy)"]
    STREET["CairoStreet3D (76m Cairo Boulevard, Traffic, Crosswalks, Neighbors, Wayfinder)"]
    NETCAFE["NetCafe3D (Cyber El-Sa3ada Interior, 8 LAN Stations, Ammo Sayed, CRT-04)"]
    BOUTIQUE3D["Boutique3D (El-Anaqa 3D Interior, 3 Style Mannequins, El-Abd Sweets)"]
    SALON3D["FamilySalon3D (Walkable 3D Salon, Live 3/4 Proposal Cutscene & 3x3 Verdict)"]
    P3D["Player3D (CharacterBody3D + SpringArm3D Sphere Probe + GangBeastsAvatar3D)"]
  end

  subgraph "The Café Arcade (2D Platform-Fighter Roguelike)"
    ARCADE["CafeArcade (600x322 Viewport, Stat Upgrade Strip [Z/X/V/B], SectorRadarStrip)"]
    ARENA["ArenaGenerator (Bidirectional Streaming, Crumble Recovery, Calm Palettes)"]
    SECTORS[("data/arena_sectors.json (Modular Template Schema + Runtime Registration)")]
    P2D["ArcadePlayer (Brawlhalla 3-Hit Combo, Wall-Jump/Fast-Fall, T1-T5 Gun, Input Buffer)"]
    ENT2D["ArcadeEntities (6 Non-Weakening Dead Cells Archetypes, Stagger/Wall-Splat/Ring-Out)"]
    BOSS["MathArtBosses (5 Scaling Procedural Background Bosses)"]
    CARDS["CardSystem (35 Cards, Stat Scaling x Card Mult, Gun Tier Overflow, Blood Forge)"]
    DECK[("data/arcade_cards.json")]
  end

  subgraph "Outfit Selection & Gallery"
    SHOP["OutfitHunt (Sherlock Hidden-Object Outfit Picker)"]
    END["FamilyEnding (Shared build_ending_package() + 9 Endings Reference)"]
    GAL["EndingsGallery (3x3 Unlocked Verdicts Album)"]
  end

  MENU --> CALL
  MENU --> STREET
  MENU --> GAL
  MENU --> CRT
  CALL --> CBOX
  CALL --> STREET

  STREET --> P3D
  STREET --> HELPER3D
  STREET --> HUD
  STREET --> NETCAFE
  STREET --> BOUTIQUE3D
  STREET --> SALON3D

  NETCAFE --> P3D
  NETCAFE --> HELPER3D
  NETCAFE --> HUD
  NETCAFE --> ARCADE
  NETCAFE --> STREET

  BOUTIQUE3D --> P3D
  BOUTIQUE3D --> HELPER3D
  BOUTIQUE3D --> HUD
  BOUTIQUE3D --> SHOP
  BOUTIQUE3D --> STREET

  SALON3D --> P3D
  SALON3D --> HELPER3D
  SALON3D --> CBOX
  SALON3D --> END

  P3D --> AVATAR3D
  SALON3D --> AVATAR3D
  BOUTIQUE3D --> AVATAR3D
  NETCAFE --> AVATAR3D

  ARCADE --> CRT
  ARCADE --> ARENA
  ARENA --> SECTORS
  ARCADE --> P2D
  ARCADE --> ENT2D
  ARCADE --> BOSS
  ARCADE --> CARDS
  CARDS --> DECK
  ARCADE --> HUD

  SHOP --> BG25
  SHOP --> RIG
  SHOP --> HUD
  SHOP --> BOUTIQUE3D
  SHOP --> STREET

  PAUSE --> CONF
  PAUSE --> SM
  PAUSE --> SR
  PAUSE --> SFX
  ARCADE --> SM
  STREET --> GS
  NETCAFE --> GS
  BOUTIQUE3D --> GS
  SALON3D --> GS
  CARDS --> GS
  END --> GS
  SHOP --> GS
```

## Analysis Notes

- **Critical paths:** `MainMenu -> PhoneCall -> CairoStreet3D <-> NetCafe3D <-> CafeArcade -> CairoStreet3D <-> Boutique3D <-> OutfitHunt -> CairoStreet3D -> FamilySalon3D`, unified by `GangBeastsAvatar3D` live outfit rendering across every 3D scene and `GameState.overworld_spawn_id`.
- **Map & Incremental Extensibility:** `data/arena_sectors.json` decouples level geometry from `ArenaGenerator` and supports runtime template injection (`register_sector_template` / `reload_sectors_json`); `CardSystem` combines multiplicative `[Z/X/V/B]` stat progression with additive Gun Tiers `T1..T5` and card merges.
- **Safety & Ergonomics:** `SpringArm3D` with `SphereShape3D` (`collision_mask = 1`) prevents indoor camera clipping; eye-safe shader defaults and `crt_enabled` toggle let players switch between CRT dithering and clean crisp pixels at runtime.
