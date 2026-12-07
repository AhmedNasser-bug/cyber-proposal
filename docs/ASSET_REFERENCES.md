# Asset References & Inventory — Cyber Proposal

> **How to use this catalog:** Every asset needed across *Cyber Proposal: SCAMPER Minigames and Alignment* is mapped below to its target `assets/` folder, scene consumers, and verified reference packs.  
> In keeping with [CREATIVE_DIRECTION.md](CREATIVE_DIRECTION.md), these packs are **verified starting points and mood/reference kits** — artists and minigame owners are free to draw original sprites, customize shaders, or mix packs as long as the 8 semantic visual anchors stay unmistakable.

---

## 1. Master Asset Inventory by Subsystem

### A. Shared Space & Ant-Grid Assets (`assets/sprites/`)

Used across all 6 paid-gig minigames (`01_autopilot_route` through `06_rewind_run`) and shared entities (`core/entities/`, `core/ant_grid/`).

| Asset Item | Semantic Anchor / Requirement | Consumers |
| --- | --- | --- |
| **The Vanguard** | Cobalt-blue starfighter (+ thruster / tilt frames) | `Vanguard`, all 6 minigames |
| **Void Warden & Drones** | Jagged silhouettes with crimson eyes | `WardenDrone`, all 6 minigames |
| **Colored Shield Overlays** | 2 → 4 → 8 distinct shield rings/auras | `04_frequency_overload` |
| **Egyptian Pounds (EGP)** | Bi-metallic gold-and-silver 1 EGP coin sprites + pickup burst | `EgyptianPound`, minigames `01`, `03`, `06` |
| **Civilian Pods** | Rounded white rescue/avoidance pods | `CivilianPod`, `05_deadmans_lane` |
| **Rule Cells** | Dark uncharged cell vs. teal charged cell states | `AntGrid` (`01`, `02`, `03`, `06`) |
| **Ghost Route Indicator** | Dotted cobalt line / waypoint chevrons | `01_autopilot_route` |
| **Zone Tiles** | Grey stripes (`lane`), green chevrons (`rush`), purple arrows (`push`), magenta frame (`mirror`), plus corrupted variants | `AntGrid`, `03_color_code`, `05_deadmans_lane` |
| **Deep-Space Arena & VFX** | Dark grid backdrop, parallax stars, laser bolts, hit flash, explosions, cell-flip ripple | All 6 minigames |

**Verified Space, Tile & Particle Reference Packs:**
- **Kenney — Space Shooter Redux** (`CC0`): Ships, enemy fighters, lasers, meteors, UI & space backgrounds — https://kenney.nl/assets/space-shooter-redux
- **Kenney — Space Shooter Extension** (`CC0`): Additional hull shapes, turrets, projectiles, and cosmic props — https://kenney.nl/assets/space-shooter-extension
- **Kenney — Simple Space** (`CC0`): Minimalist vector-style space ships and geometric silhouettes (great for crisp high-contrast readability) — https://kenney.nl/assets/simple-space
- **Kenney — Particle Pack** (`CC0`): Glow flares, smoke puffs, sparks, and ring bursts for EGP coin pickups, shield shatters, and cell-flip ripples — https://kenney.nl/assets/particle-pack
- **Kenney — Abstract Platformer** (`CC0`): Clean geometric tiles and chevrons easily adaptable for `lane` / `rush` / `push` / `mirror` zone tiles — https://kenney.nl/assets/abstract-platformer
- **Kenney — Pixel Line Platformer** (`CC0`): Minimalist line-art tile option if the team prefers crisp linework on dark grids — https://kenney.nl/assets/pixel-line-platformer

---

### B. Analog World: Phone Call, Cyber Café Hub, Outfit Shop & Family Ending (`assets/sprites/`)

Used outside the monitor (`scenes/menus/phone_call.tscn`, `scenes/hub/cyber_cafe_hub.tscn`, `scenes/shop/outfit_hunt.tscn`, `scenes/endings/family_ending.tscn`).

#### 1. Phone Call & Egyptian Cyber Café Hub
- **Needed Assets:** Phone call screen frame / girlfriend portrait icon; flat top-down café room floor, PC desks, CRT monitors, plastic chairs, patron NPCs, tea glasses / snack props.
- **Verified References:**
  - **LimeZu — Modern Interiors** (`Free: Non-Commercial` / `Paid: Commercial` — check included `LICENSE.txt`): Modern top-down rooms, desks, chairs, electronics, living room & shop furniture — https://limezu.itch.io/moderninteriors
  - **Kenney — Roguelike Indoors** (`CC0`): Top-down room tiles, tables, shelves, and interior clutter — https://kenney.nl/assets/roguelike-indoors
  - **Kenney — Top-Down Shooter** (`CC0`): Top-down character bases and interior props — https://kenney.nl/assets/top-down-shooter
  - **Kenney — Toon Characters 1** (`CC0`): Expressive modular character bases useful for portraits or stylized patrons — https://kenney.nl/assets/toon-characters-1
  - **Kenney — Scribble Dungeons** (`CC0`): Hand-drawn/sketchy top-down aesthetic reference — https://kenney.nl/assets/scribble-dungeons

#### 2. Outfit Hunt (Sherlock-Style Hidden-Object Shop)
- **Needed Assets:**
  - 1 cluttered clothes-shop background (racks, shelves, mannequins, playful Cairo shop junk/red herrings).
  - **~9 Outfit Pieces** (3 per style) + matching **panel silhouettes** (*Recognition over recall*):
    - *Formal (Lawful):* Tailored suit, tie, polished shoes.
    - *Smart Casual (Neutral):* Blazer, jeans, clean sneakers.
    - *Wild (Chaotic):* Shorts, flip-flops, gaming jersey.
  - **1 Optional Box of Sweets** (e.g., ribboned basbousa/kahk gift box).
  - Hero dress-up preview paper-doll / mannequin layers for checkout confirmation.
- **Verified References:**
  - **Sherlock Holmes and The Hound of The Baskervilles** *(UX/Gameplay Reference)*: Frogwares (2010) hidden-object clutter pacing, silhouette list panel, and recharging hint loop — https://store.steampowered.com/app/209230
  - **Game-Icons.net** (`CC BY 3.0` — credit icon authors): 4,000+ monochrome SVG/PNG icons ideal for hidden-object panel silhouettes, clothing shapes, and status icons — https://game-icons.net/
  - **OpenGameArt.org** (`CC0` / `CC BY` — check per upload): Community clothing sprites, shop props, and character bases — https://opengameart.org/

#### 3. Family Ending (3×3 Alignment Grid)
- **Needed Assets:** 9 illustrated reaction screens (3 Order × 3 Moral cells: *Lawful/Neutral/Chaotic* × *Good/Neutral/Evil*) with 2 lines of dialogue each, plus an optional sweets-box callback prop/expression.
- **Recommendation:** Best produced as custom team illustrations (Figma / Krita / Procreate) or layered portrait composites using **Kenney Toon Characters 1** (`CC0`), **LimeZu Modern Interiors** salon backdrop props, or original sketches so the Egyptian family salon humor shines.

---

### C. Shared UI, HUD, Input Prompts & Typography (`assets/themes/`, `assets/fonts/`)

Used across `ui/shared_hud.tscn`, `ui/pause_menu.tscn`, `ui/confirm_dialog.tscn`, menus, hub, and shop.

| Asset Item | Purpose | Consumers |
| --- | --- | --- |
| **Godot `Theme` Pack** | Sci-fi panel frames, buttons, hover/focus states, progress bars | `SharedHUD`, `PauseMenu`, `ConfirmDialog`, Menus |
| **HUD & Mechanic Icons** | Clock, gold/silver EGP coins, wallet icon, zone badge, hint magnifying glass, rewind arrow | `SharedHUD`, `OutfitHunt`, `06_rewind_run` |
| **Keyboard / Input Glyphs** | `Esc`, `W/A/S/D`, Arrows, `Space`, `E`, `Z`, `1`–`8`, mouse click | `SharedHUD`, `04_frequency_overload`, `06_rewind_run` |
| **Fonts** | Multilingual Arabic/Latin UI font, sci-fi display font, monospace tabular numerals | All UI labels & counters |

**Verified UI & Font References:**
- **Kenney — UI Pack: Sci-Fi** (`CC0`): Clean futuristic panels, buttons, bars, and corner frames — https://kenney.nl/assets/ui-pack-sci-fi
- **Kenney — UI Pack** (`CC0`): Versatile buttons, sliders, and modal dialog boxes — https://kenney.nl/assets/ui-pack
- **Kenney — Input Prompts** (`CC0`): 1,500+ keyboard, mouse, and controller glyphs (`Esc`, `WASD`, `Space`, `1`–`8`, `Z`) — https://kenney.nl/assets/input-prompts
- **Kenney — Game Icons** (`CC0`): Clean HUD icons (pause, rewind, timer, hint/search, coins/gems) — https://kenney.nl/assets/game-icons
- **Google Fonts — Cairo** (`SIL OFL`): Contemporary Arabic + Latin typeface great for Cairo cyber-café menus, phone call, and dialogue — https://fonts.google.com/specimen/Cairo
- **Google Fonts — Chakra Petch** (`SIL OFL`): Sharp geometric sci-fi display font for inside-the-monitor HUD headers — https://fonts.google.com/specimen/Chakra+Petch
- **Google Fonts — JetBrains Mono** (`SIL OFL`): Crisp monospace numerals (`Deadline`, `Gig Timer`, `Earned EGP`, `Wallet EGP`) so timers never jitter — https://fonts.google.com/specimen/JetBrains+Mono

---

### D. Audio: SFX & Music (`assets/audio/sfx/`, `assets/audio/music/`)

#### Sound Effects Checklist (`assets/audio/sfx/`)
- **Shooter & Puzzle:** Laser fire, crisp hit punch + delayed/muted states (`02_ripple_fire`), shield shatter (`04_frequency_overload`), cell flip click (`AntGrid`), EGP coin chime, civilian pod alarm & penalty thud (`05_deadmans_lane`), tape rewind zip (`06_rewind_run`), corrupted zone glitch buzz (`03_color_code`).
- **UI & Analog World:** Button hover/click, confirm/cancel, pause open/close, phone ring & hang-up, cyber café ambient hum / keyboard clatter, Outfit Hunt hint chime & checkout register ding, 9 ending reaction stingers.

**Verified Audio References:**
- **Kenney — Sci-Fi Sounds** (`CC0`): Lasers, thrusters, forcefields, alarms, futuristic UI — https://kenney.nl/assets/sci-fi-sounds
- **Kenney — Interface Sounds** (`CC0`): Menu clicks, confirm chimes, error buzzers, popups — https://kenney.nl/assets/interface-sounds
- **Kenney — Digital Audio** (`CC0`): Synth blips, pickups, retro power-ups, countdown ticks — https://kenney.nl/assets/digital-audio
- **Kenney — Impact Sounds** (`CC0`): Shield breaks, hits, collisions — https://kenney.nl/assets/impact-sounds
- **jsfxr** (`Public Domain` output): Instant browser sound-effect generator for custom EGP coin chimes, cell flips, and rewind zips — https://sfxr.me/
- **Freesound.org** *(filter search by `Creative Commons 0`)*: Real-world phone ring, café background murmur, teacup clinks, and street ambience — https://freesound.org/
- **FreePD** (`CC0 / Public Domain`): Royalty-free background music loops (lo-fi café chill, upbeat synthwave minigames, sneaky Sherlock shop loop) — https://freepd.com/
- **Incompetech Royalty-Free Music** (`CC BY 4.0` — credit Kevin MacLeod): Quirky mystery/shop tracks, comedy stingers, and upbeat arcade loops — https://incompetech.com/music/royalty-free/music.html
- **OpenGameArt.org Music** *(check per-track license)*: Chiptune, synth, and casual hub tracks — https://opengameart.org/

---

### E. Godot 4 Shaders (`assets/shaders/`)

Optional post-processing and clarity shaders tailored for Godot `4.x` (`CanvasItem` shaders):

| Shader Use Case | Where Used |
| --- | --- |
| **CRT / Scanline / VHS Monitor Framing** | Inside-the-monitor minigame atmosphere, `03_color_code` corrupted sector glitch, `06_rewind_run` tape-rewind zip |
| **2D Outline / Inline Highlight** | Making `Vanguard`, `WardenDrone`, `CivilianPod`, and hoverable `OutfitHunt` items pop clearly; solid silhouette masking |

**Verified Shader References:**
- **GodotShaders.com** *(MIT / CC0 — check license badge per shader)*: Community shader directory for Godot 4 — https://godotshaders.com/
- **VHS and CRT Monitor Effect**: Full-screen `CanvasItem` scanline, vignette, chroma shift, and VHS glitch shader — https://godotshaders.com/shader/vhs-and-crt-monitor-effect/
- **2D Outline / Inline Shader**: Crisp 2D sprite outline/inline shader adaptable for hover highlights and silhouettes — https://godotshaders.com/shader/2d-outline-inline/

---

## 2. Quick License & Attribution Cheat Sheet

| License | Commercial / Rubric Safe? | Attribution Required? | Applies To |
| --- | --- | --- | --- |
| **CC0 (Public Domain)** | Yes | No (credits still nice) | All Kenney packs, `jsfxr`, `FreePD`, filtered `Freesound` CC0 clips |
| **SIL Open Font License (OFL)** | Yes | No (keep font license file if redistributing) | Google Fonts (`Cairo`, `Chakra Petch`, `JetBrains Mono`) |
| **CC BY 3.0 / CC BY 4.0** | Yes | **Yes** (include author credit in Credits screen / `CREDITS.md`) | `Game-Icons.net` (per-icon author), `Incompetech` (Kevin MacLeod), select `OpenGameArt` assets |
| **Non-Commercial Free Tier** | Class / non-commercial only | Yes (credit LimeZu; check `LICENSE.txt`) | `LimeZu Modern Interiors` free pack (or purchase complete pack for commercial rights) |
| **Reference Only** | Do **not** rip game files | — | *Sherlock Holmes and The Hound of The Baskervilles* (Steam reference for mechanics & UX only) |
