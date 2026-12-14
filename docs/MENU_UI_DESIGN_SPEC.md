# Cyber Proposal — Menu & UI Figma Design Specification (v2.1.0+)

> **Purpose:** Complete Figma-ready design token, component, artboard (`1280×720`), and navigation flow specification matching the implemented Godot `4.7.2` menu usability overhaul.

---

## 1. Design System & Tokens

Cyber Proposal intentionally contrasts **two cohesive visual systems** across its menus:

### 1.1 World A — Motorsport Telemetry (`CyberTheme`)
Used on `MainMenu`, `PhoneCall`, `SharedHUD`, `CairoStreet3D` overlays, `OutfitHunt`, `FamilyEnding`, `PauseMenu`, `SettingsMenu`, `HowToPlayMenu`, `EndingsGallery`, `ConfirmDialog`, and `CutsceneBox`.

| Token | Hex | RGBA / Usage |
| --- | --- | --- |
| `surface/panel-bg` | `#0E121D` | `rgba(14, 18, 29, 0.94)` primary card background |
| `surface/backdrop-dim` | `#04060E` | `rgba(4, 6, 14, 0.80)` full-screen modal scrim |
| `surface/control-bg` | `#131A2B` | Button resting fill (`normal`) |
| `surface/control-hover` | `#1C334D` | Button hover / focus fill |
| `accent/cyan` | `#22D3EE` | Primary telemetry stripe, focus border, interactive indicators |
| `accent/amber` | `#F59E0B` | Primary CTA stripe (`START PROPOSAL RUN`, `CHECKOUT`), EGP pot |
| `accent/gold-soft` | `#FDE68A` | Headers, timers, unlocked titles |
| `accent/emerald` | `#34D399` | Wallet balance, Cozy endless indicator, Farah SMS pill, Answer Call |
| `accent/violet` | `#A78BFA` | Settings / Verdict Album secondary actions |
| `accent/rose` | `#FB7185` | Quit, Reset, Refund, Overtime danger |
| `text/primary` | `#F8FAFC` | Primary labels and body copy |
| `text/muted` | `#94A3B8` | Hints, secondary subtitles, locked cards |
| `border/subtle` | `#334155` | Divider & inactive card borders |

### 1.2 World B — Retro Lo-Fi CRT (`RetroHUD` / `CafeArcade`)
Used inside `CafeArcade` cabinet bezel, `DraftOverlay`, `ForgePickerPanel`, `WipeSummaryLayer`, and `PauseMenu` when opened from Arcade.

| Token | Hex | Usage |
| --- | --- | --- |
| `crt/void` | `#050507` | Pure obsidian tube background |
| `crt/panel-bg` | `#060608` | `rgba(5, 5, 8, 0.94)` crisp 0px pixel frame |
| `crt/ember` | `#FF551A` | CRT border, boss bars, active press fill |
| `crt/crimson` | `#FF2E63` | Blood Forge, Wipeout header, Pager alert, Overtime |
| `crt/gold` | `#FDE047` | Carried Orbs, Run Pot EGP, Draft titles |
| `crt/cyan` | `#22D3EE` | Player Vitality/Shield, Auto-Aim status, Tower Resonance |
| `crt/mint` | `#34D399` | Cozy endless indicator, Sector Mutator cards |

### 1.3 Typography Scale & Families
| Role | Font Asset | Sizes | Tracking / Case |
| --- | --- | --- | --- |
| **Display / Headings / Buttons** | `ChakraPetch-Bold.ttf` | `34px` Title · `24px` Modal H1 · `14–17px` Skew Buttons | Uppercase numbered prefixes (`01 // ...`) |
| **Body / Dialogue** | `Cairo-Bold.ttf` | `18px` Cutscene Dialogue (scales `1.0x / 1.15x / 1.30x`) · `13–15px` Body | Sentence case |
| **Telemetry / Keycaps / Clocks** | `JetBrainsMono-Medium.ttf` | `14px` Clocks/EGP · `12px` Keycap Badges · `11px` Micro-tags | Tabular alignment |

### 1.4 Shape, Elevation & Z-Layer Stack
- **Corner Radius:** `0px` everywhere (`CRTFrame` bezel exception: `18px` curved tube outer frame).
- **Motorsport Button Geometry:** Left border stripe `5px` (`8px` primary CTA, `11px` hover/focus, `12px` pressed); Top `1px`; Right/Bottom `2px`; `skewX = -0.07` (`-4°` shear).
- **CanvasLayer Z-Stack:**
  - `Layer 0`: World / 3D / Boutique `ShopUI` (`Node2D` / base `Control`)
  - `Layer 2–6`: Atmospheric `ScreenVignetteLayer`, `SharedHUD` (`5`), `OverlayUI` (`6`)
  - `Layer 8`: `CutsceneLayer` (`CutsceneBox`, letterbox `2.39:1`)
  - `Layer 9`: `WipeSummaryLayer` (Café Arcade Game-Over)
  - `Layer 10`: `PauseMenu`
  - `Layer 12`: `SettingsMenu`, `HowToPlayMenu`, `EndingsGallery`
  - `Layer 14`: `ModalLayer` (`ConfirmDialog` — top-most blocking modal)

---

## 2. Figma Component Library Spec

| Component Name | Variants / States | Anatomy & Auto-Layout |
| --- | --- | --- |
| `Panel / RacingCard` | `Cyan`, `Amber`, `Crimson`, `Slate` | Fill `surface/panel-bg`; Left stroke `5px`, T/R/B `1/1/2px`; Padding `24×18`; Drop shadow `0,4,10 rgba(0,0,0,0.45)` |
| `Button / MotorsportSkew` | `Primary`, `Secondary`, `Destructive` × `Normal`, `Hover/Focus`, `Pressed`, `Disabled` | Skew `-4°`; `40–52px` H; Left bar widens `5px→11px` on hover/focus; `ChakraPetch-Bold 14–17px` |
| `Button / Pill` | `Cyan`, `Amber`, `Rose` × `Normal`, `Hover` | `0px` radius, no skew, `26–32px` H, `JetBrainsMono 11–12px` (`[?] HELP`, `[Esc] PAUSE`, `[↩]`) |
| `Control / SettingRow` | `OptionDropdown`, `Slider`, `ToggleSwitch`, `KeybindCapture` | Horizontal Auto-Layout; Left VBox (`14px` label + `11px` subcopy); Right fixed widget (`130–260px`) |
| `Badge / Keycap` | `Default`, `Capturing` | `#0F172A` fill, `1px` Cyan/Amber border, `JetBrainsMono 12px` uppercase (`SPACE`, `SHIFT`, `PRESS KEY...`) |
| `Modal / ConfirmDialog` | `Destructive`, `Checkout`, `ForgeBurn` | Full-screen `#04060EC7` scrim; Centered `420px` card; `Cancel` (focus default) + `Confirm` (`Esc` dismisses) |
| `HUD / SharedTopBar` | `Timed`, `Overtime`, `Cozy` | Anchored Top `14px` inset; Clock · Total/Pot · Wallet · Zone (`fill`) · `[?] HELP` · `[Esc] PAUSE` |
| `HUD / CutsceneBox` | `PortraitsOn`, `PortraitsOff` | Top/Bottom letterbox (`62px` / `34px`); Optional dual portraits; Dialogue box (`Space/Enter/Click` advance, `Tab` skip) |

---

## 3. Artboard Specifications (`1280 × 720` Frames)

### Artboard 01: `Main Menu` (`scenes/menus/main_menu.tscn`)
- **Background:** Full-bleed sunlit Cairo morning illustration (`menu_sunlit_cairo.png`) with subtle floating golden flecks (and optional `HorrorFlashLayer` CRT burst overlay when `reduce_flashes == false`).
- **Left Sidebar (`SunlitCard`, `x: 44..524`, vertically anchored `y: 34..-34`):**
  - Brand Header: `LogoEmblem` (`92×92`) + `CAIRO STREET // EL-SA3ADA` + `CYBER PROPOSAL` (`34px`).
  - Telemetry Strip: `STREET RUN · CAFÉ ROGUELIKE · FAMILY VERDICT` + `SALON VERDICTS // X OF 9 UNLOCKED`.
  - Primary Action Stack:
    1. `01 // START PROPOSAL RUN` (Amber Primary, `50px`)
    2. `02 // COZY ENDLESS ARCADE · NO CLOCK` (Cyan, `44px`)
    3. `03 // HOW TO PLAY` (Sky, `40px`)
    4. `04 // SETTINGS` (Violet, `40px`)
    5. `05 // SALON VERDICTS (X / 9)` (Gold, `40px`)
    6. `06 // QUIT TO DESKTOP` (Rose, `38px`)
  - Bottom Utility Bar: `[AUDIO: ON/MUTED]` pill · `[FLASHES: ON/OFF]` pill · `v2.1.0` right-aligned.

### Artboard 02: `Phone Call` (`scenes/menus/phone_call.tscn`)
- **Stage 1 (`RingCard`, centered `460px`):** Farah portrait (`88×88`), `● INCOMING CALL // CAIRO MOBILE`, `FARAH`, `01 // ANSWER CALL` (Emerald Primary), `<< BACK TO MENU`.
- **Stage 2 (`CutsceneLayer` + Smartphone Pill):** Top-right anchored `● FARAH  MM:SS   4G  13%` widget (`offset_left: -268, offset_top: 74`); `CutsceneBox` with `Skip [Tab] >>` and `SPACE / ENTER / CLICK // ADVANCE`.
- **Stage 3 (`ChoiceCard`, centered `720px`):** 4 Pace cards (`Easy 07:00 x1.0`, `Medium 04:30 x1.5`, `Hard 02:45 x2.2`, `Cozy No Clock`) + `<< BACK TO MENU`.
- **Pause Coverage:** `PauseMenu` mounted (`Esc`).

### Artboard 03: `Settings Menu` (`ui/settings_menu.tscn` — `Layer 12`)
- **Centered Panel (`820 × 560`):** Header `SYSTEM SETTINGS` + `AUTOSAVED // USER PROFILE`.
- **4 Tabs (`TabContainer`):**
  - **GRAPHICS:** Display Mode (`Windowed / Borderless / Exclusive Fullscreen`), Window Resolution (`1280×720` / `1600×900` / `1920×1080` / `960×540`), VSync, 3D Directional Shadows, ACES Glow & Bloom, Arcade CRT Curvature & Scanlines, Atmospheric Screen Vignette.
  - **AUDIO:** Master Volume (`0–100%`), Gameplay & Combat SFX (`0–100%`), UI/Phone/Pager Alerts (`0–100%`), Mute All Audio toggle, `PLAY TEST CHIME`.
  - **CONTROLS:** Smart Auto-Aim Default toggle, 3D Camera Sensitivity (`0.25x–2.50x`), Invert 3D Camera Y-Axis toggle, `RESET CONTROLS`, and 2-column Keybind Remapping grid (`Move Up/Down/Left/Right`, `Jump`, `Dash`, `Interact`, `Melee`, `Firearm`, `Void Bomb`, `Cash Out`, `Pause`).
  - **ACCESSIBILITY:** Reduce Flashes & Horror Strobes toggle, Screen Shake Intensity (`0–100%`), Relaxed Wave Draft Timer toggle, Instant Cutscene Text toggle, HUD & Cutscene Text Scale (`100% / 115% / 130%`).
- **Footer:** `RESET ALL DEFAULTS` (with `ConfirmDialog`) · `CLOSE [Esc]`.

### Artboard 04: `How to Play / Field Manual` (`ui/how_to_play_menu.tscn` — `Layer 12`)
- **Centered Panel (`840 × 560`):** Header `HOW TO PLAY // FIELD MANUAL` + `CYBER PROPOSAL v2.1.0`.
- **4 Context-Linked Tabs (auto-selects current scene tab when opened from HUD/Pause):**
  - **GAME LOOP:** 3-Stage flow, 4 Difficulty modes, Voluntary Overtime warning tiers, Credits & CC0 Asset attributions.
  - **3D OVERWORLD:** Live keycap grid + Cairo Street / Cyber Café / Boutique landmarks.
  - **CAFE ARCADE:** Live keycap grid + Orb Staging, Crystal Tower 30% Boss Shockwave, 45% Wipe Salvage vs Cash Out, Blood Forge rules.
  - **SHOP & ENDINGS:** Silhouette matching, Equip/Swap & `[↩]` Refund rules, El-Abd Sweets Box, 3×3 Alignment matrix key.

### Artboard 05: `Salon Verdicts Gallery` (`ui/endings_gallery.tscn` — `Layer 12`)
- **Centered Panel (`920 × 580`):** Header `SALON VERDICTS // X OF 9 UNLOCKED` + `3x3 ORDER x MORAL MATRIX`.
- **3×3 `GridContainer`:** 9 verdict cards (`LG, LN, LE, NG, NN, NE, CG, CN, CE`), each showing Axis tag, `UNLOCKED ✓` / `LOCKED` badge, Verdict Title (or `??? // UNDISCOVERED`), and unlock criteria hint.
- **Footer:** `RESET VERDICT ALBUM` (with `ConfirmDialog`) · `CLOSE [Esc]`.

### Artboard 06: `Pause Menu & Shared HUD` (`ui/pause_menu.tscn` + `ui/shared_hud.tscn`)
- **SharedHUD (`Layer 5`):** Top bar (`14px` side margin) with Proposal Clock (or `COZY · ENDLESS` / `+MM:SS LATE`), Total/Pot EGP, Clothes Wallet EGP, Zone name, clickable `[?] HELP`, and clickable `[Esc] PAUSE`.
- **PauseMenu (`Layer 10`, `390px` card):**
  - `PAUSED` header + live `MODE: <DIFF> · WALLET: <X> EGP · CLOCK <MM:SS>` telemetry strip.
  - Stack: `01 // RESUME` · `02 // HOW TO PLAY` · `03 // SETTINGS` · `04 // RESTART ARCADE` (or `RESTART FULL RUN`) · `04B // RESTART FULL RUN` (in Arcade) · `05 // MAIN MENU` · `06 // QUIT TO DESKTOP` · `AUDIO: ON/MUTED`.
  - Bottom Controls Hint dynamically synced to current scene & active keybindings.

### Artboard 07: `Café Arcade Cabinet, Draft, Forge & Wipeout` (`scenes/arcade/cafe_arcade.tscn`)
- **Cabinet Bezel:** Top marquee `EL-SA3ADA ARCADE // CABINET CRT-04`, bottom LED + credit plate, curved CRT SubViewport (`600×322` scaled crisp 2x).
- **RetroHUD (`Layer 0` overlay inside frame):** Top-Left (`HP/SHD/Wave/Mult` + `ORBS`), Top-Center (`Boss HP`), Top-Right (`POT/WALLET` + `PROPOSAL CLOCK`), Bottom Strip (`[AUTO-AIM: ON]` + live control strip + `[?]` + `[Esc] PAUSE` + `[C] CASH OUT`).
- **Wave Draft (`DraftOverlay`):** Auto-focused `2..5` category icon cards (`[1..5]`), `RELAXED · PICK ANYTIME` in Cozy/Relaxed mode or paused while Forge is open, `[C] CASH OUT` (confirmed via `ConfirmDialog` without losing staged orbs on Cancel), `[F] FORGE MERGE` with `CLOSE FORGE` button and `BLOOD FORGE: BURN X EGP?` confirmation.
- **Wipeout Summary (`WipeSummaryLayer`, `Layer 9`):** Displays Wave, Bosses, 45% Salvaged EGP, Lost Pot/Orbs, Wallet Balance, `[R] RETRY ARCADE`, and `[E] RETURN TO CAFÉ`.

### Artboard 08: `Outfit Hunt Boutique` (`scenes/shop/outfit_hunt.tscn`)
- **Left Scene Canvas (`860 × 636`):** Cluttered boutique props + 10 clickable silhouettes (`9` garments + El-Abd Sweets Box) + Sherlock Hint ring.
- **Right Panel (`380 × 638`):** Live `HeroPreview` bust + `Look` badge + checklist rows (`Silhouette` + `Name/Style` Equip button + `Price/Status` + `[↩]` Refund button when owned) + `Sherlock Hint` + `<- Street` + `Checkout & Propose!`.
- **Modals:** `CutsceneLayer` (`Layer 8`), `PauseMenu` (`Layer 10`, tab 3), `ModalLayer` (`Layer 14`).

### Artboard 09: `Family Salon Ending` (`scenes/endings/family_ending.tscn`)
- **Stage (`SalonStage`):** Full painted salon backdrop + top-centered responsive `HBoxContainer` of 4 portrait cards (`Youssef`, `Baba`, `Mama`, `Farah`) that highlight/scale per speaker.
- **Verdict Card (`SummaryCard`, `880px`):** Verdict Title, Run Alignment/Stats breakdown, `Salon Verdict Album (X / 9)` stamp row, and 4 actions: `01 // NEW PROPOSAL RUN`, `02 // MAIN MENU`, `03 // VERDICT ALBUM` (opens `EndingsGallery`), `04 // QUIT` (confirmed).
- **Overlays:** `CutsceneLayer` (`8`), `PauseMenu` (`10`), `EndingsGallery` (`12`), `ModalLayer` (`14`).

---

## 4. Navigation & `Esc` Dismissal Hierarchy

```mermaid
flowchart TD
    MM["Main Menu"] -->|01 Start| PC["Phone Call"]
    MM -->|02 Cozy| OS["Cairo Street 3D"]
    MM -->|03 How to Play| HTP["HowToPlayMenu (L12)"]
    MM -->|04 Settings| SET["SettingsMenu (L12)"]
    MM -->|05 Verdicts| GAL["EndingsGallery (L12)"]
    MM -->|06 Quit / Esc| CD["ConfirmDialog (L14)"]

    PC -->|Pace Selected| OS
    PC -->|Back| MM
    OS -->|CRT Rig E| ARC["Cafe Arcade"]
    OS -->|Boutique E| SHOP["Outfit Hunt"]
    ARC -->|Cash Out Confirmed / Wipe Exit| OS
    SHOP -->|<- Street| OS
    SHOP -->|Checkout Confirmed| END["Family Ending"]
    END -->|01 New Run| PC
    END -->|02 Main Menu| MM
    END -->|03 Verdict Album| GAL
    END -->|04 Quit| CD

    PC -.->|Esc| PM["PauseMenu (L10)"]
    OS -.->|Esc or HUD Pause| PM
    ARC -.->|Esc or Bezel Pause| PM
    SHOP -.->|Esc or HUD Pause| PM
    END -.->|Esc| PM

    PM -->|02 How To Play| HTP
    PM -->|03 Settings| SET
    PM -->|04/05/06 Confirm| CD
```

**Input Priority Guarantee:**
1. `ModalLayer/ConfirmDialog` (`_input`) intercepts `Esc` / `ui_cancel` first to dismiss only the modal.
2. `SettingsMenu` (`_input`) cancels active keybind capture on `Esc`, or closes Settings.
3. `HowToPlayMenu` / `EndingsGallery` (`_input`) close on `Esc`.
4. `PauseMenu` (`_unhandled_input`) only toggles pause when no child overlay or active `ConfirmDialog` is visible.
