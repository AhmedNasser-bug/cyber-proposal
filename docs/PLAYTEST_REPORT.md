# Cyber Proposal — Multi-Iteration Agent Playtest & Polish Report

**Engine:** Godot `4.7.2-stable` (Forward Plus)  
**Verification Gate:** `30/30` GDScript files compile (`0` broken) · `87/87` project files clean (`0` errors, `0` warnings) · `8/8` headless automated playtest suites passing (`res://tests/playtest_suite.gd`).

---

## Before vs. After Playtester Scorecard

### Minigames & Core HCI Systems

| Experience / Metric | Before (Fun / HCI) | After (Fun / HCI) | Net Gain | Key Upgrade Highlights |
| --- | :---: | :---: | :---: | --- |
| **MG01 · Autopilot Route** (*Substitute · Visibility*) | `4.5 / 5.5` | **`7.5 / 8.5`** | `+3.0 / +3.0` | Collision-aware ghost radar (`predict_route_info` crash `X`, coin rings, exit lock), `[E]` Sonar Ping, `[Shift]` Slow-Mo / `[F]` Turbo, cursor cooldown ring, Close Call hitstop, anti-farm coin persistence |
| **MG02 · Ripple Fire** (*Combine · Feedback*) | `3.0 / 3.5` | **`8.0 / 8.5`** | `+5.0 / +5.0` | 3-segment Firewall stakes, `[RMB]` EMP Flipper + Overload Pads 3×3 Ant Chains, 2-HP armor cracks, Wave 2 `0.5s` delayed ghost-freeze, Wave 3 `[SYNCING...]` blackout |
| **MG03 · Color Code** (*Adapt · Consistency*) | `3.5 / 3.0` | **`7.5 / 8.5`** | `+4.0 / +5.5` | Solid `WALL` chicanes blocking Row-0 skips, omnidirectional Rush diamonds, `MIRROR` hysteresis, uniform Sector 3 shove (zero 60Hz jitter), unspoiled live betrayal |
| **MG04 · Frequency Overload** (*Modify · Hick's Law*) | `3.5 / 3.0` | **`8.0 / 9.0`** | `+4.5 / +6.0` | No digit labels on Wardens; 8 distinct geometric glyphs (`SOLAR` Warm vs `CRYO` Cool), live per-tier `RT 2K/4K/8K/MOD` telemetry, Focus-Lane Pierce, `[SPACE]` live Simplify morph across active Wardens, Frequency Jam |
| **MG05 · Deadman's Lane** (*Eliminate · Error Prevention*) | `3.5 / 4.0` | **`8.0 / 9.0`** | `+4.5 / +5.0` | 3-Act escalation: Act 1 Top-Gate Pod telegraphs + Auto-Shunt + Blast Shutters + Vault-Skip + Muzzle Clamp; Act 2 sticky double-tap friction rails; Act 3 crimson alerts + escort convoys + `-4 EGP` Warden breach |
| **MG06 · Rewind Run** (*Reverse · User Freedom*) | `2.5 / 2.0` | **`7.0 / 7.0`** | `+4.5 / +5.0` | 4 custom Chrono-Heist stages (`∞ -> 3 -> 1 -> 0`), 2.5-tile fog + remembered traps, deterministic `_history` stack, crash lockout, persistent Cyan Switch gate paradox, bank-on-exit |
| **Overall HCI Rubric Grade** | **`C+ (78/100)`** | **`A- (90/100)`** | **`+12 pts`** | Spoilers quarantined strictly to post-gig `CYBER DEV NOTE`, economy rebalanced (`~100` base/gig), difficulty spawn normalization, commit-on-complete anti-exploit |

### Cairo Narrative, Shop & Art Spaces

| Narrative / Art Space | Before | After | Key Upgrade Highlights |
| --- | :---: | :---: | --- |
| **Main Menu** | `6.5 / 10` | **`8.5 / 10`** | Crisp Cairo hook + persistent `Salon Verdicts Unlocked: X / 9` tracker |
| **Phone Call** | `6.0 / 10` | **`8.0 / 10`** | Bright cyan Smartphone Bezel (`● FARAH 00:XX · 4G · 13%`) + natural Egyptian dialogue |
| **Cyber Café Hub** | `5.0 / 10` | **`8.5 / 10`** | Diegetic PC cards for 6 named regulars, ceiling zina + Ethernet cables, live `● FARAH` CairoChat pings |
| **Outfit Hunt (Downtown Shop)** | `3.5 / 10` | **`8.0 / 10`** | Distinct 10 silhouettes + 10 unique Cairo decoys grounded on racks, shelves, Tailor Mannequin & Ammo Adel's glass counter + slot equip/swap toggle |
| **Family Salon Endings** | `5.5 / 10` | **`8.5 / 10`** | Mama's full draped hijab + brooch, 8-point geometric star art + fanous, Farah's **Ahwa El-Arees** reaction across all 9 endings, clock/gig consistency, 9-ending album |
| **Minigame-to-Story Link** | `2.5 / 10` | **`7.5 / 10`** | CRT monitor bezel (`CRT ON | PC 0X · PATRON`), live patron quips during twists, post-gig patron praise/roast + Suit progress bar |

---

## Most Fun & Relatable Updates Summary

1. **Poka-Yoke Shutters (`05_deadmans_lane`)**: Physical emerald Blast Shutters + magnetic auto-shunt prevent friendly fire in Act 1, amplifying the panic of Act 2 double-tap friction and Act 3 raw klaxons.
2. **Visual-Scan Hick's Law (`04_frequency_overload`)**: True color+glyph matching across 8 channels with per-tier RT telemetry and player-triggered `[SPACE]` Solar/Cryo Simplify collapse.
3. **Psychological Feedback Blackout (`02_ripple_fire`)**: Wave 2 `0.5s` delayed ghost-freeze pops and Wave 3 `[SYNCING...]` blackout + `[RMB]` EMP Ant Chains.
4. **Silent Consistency Ambush (`03_color_code`) & *Braid* Chrono-Paradox (`06_rewind_run`)**: Walled courses + unspoiled Sector 3 inversion on first tile touch; Fog-of-War switches that stay unlocked across `[Z]` Rewind.
5. **Cairo Heart Across Every Scene**: Farah's Smartphone Bezel call, live CairoChat alerts during the hustle, Ammo Adel's cluttered Downtown Boutique, and all 9 *ahwa el-arees* family salon verdicts.

---

## v3.0 Upgrade Audit: 8-Playtester Incremental & 3D Overworld Refinement

**Architecture:** Interconnected 4-scene 3D Cairo Overworld (`cairo_street_3d` -> `net_cafe_3d` -> `boutique_3d` -> `family_salon_3d`) · Custom Wobbly `GangBeastsAvatar3D` Rigs · Modular Data-Driven `arena_sectors.json` · Brawlhalla + Dead Cells + Incremental `CafeArcade`

### Playtester Focus Panels (5 Arcade + 3 Overworld Agents)

| Agent | Domain Focus | Key Findings & Applied Upgrades |
| --- | --- | --- |
| **PT1** | *Brawlhalla* Melee & Knockback | Added `sample_action_buffers()` during hitstop so taps are never swallowed, enabled dash-cancel out of late punch frames (`<= 0.04s`), enabled directional `uppercut` in both manual and auto-aim, added `adjacent_tower_ahead` guard against backward auto-aim locks, gated Wall-Splat (`splat_cd` + `dot >= 0.45`), implemented downward `spike` Ground-Bounce, and tightened horizontal Blast Zones (`±48px` off-camera). |
| **PT2** | Incremental Stat & Gun Scaling | Eliminated GDScript typed-dictionary `.set()` trap (`set_stat_upgrades_from_dict`), smoothed stat purchase curve (`base 25/30`), introduced multiplicative `pow(1.18, lvl)` stat × card synergy, built Gun Tiers `1..5` + overflow-to-damage conversion, added Vitality Armor DR + Vitality-to-Power + shield regen speedup, color-coded `[Z/X/V/B]` upgrade strip with `T1->T2!` cues, and added a 40% Cash-Out investment rebate for Pot spent on stats. |
| **PT3** | *Dead Cells* Non-Weakening Waves & Bosses | Fixed pierce self-consumption via monotonic projectile `uid`/`hit_ids`, enabled true projectile island/wall ricochet, delayed Shield Warden turnaround (`0.65s`) + Guard-Break stun (`0.48s`), locked Sniper Drone telegraphs (`0.72s`) and elongated projectile darts, gave Brute Elites telegraphed slam windups, converted Bomber Splits into timed `0.45s` hazard octagons hitting both foes and player, made W3–W5 weights strictly progressive, and removed duplicate EGP scaling + bullet hitstop on bosses. |
| **PT4** | Visual Clarity, Eye Comfort & Shader Accessibility | Reduced shader bloom (`0.12`), dither (`0.045`), and scanlines (`0.05`); added `crt_enabled` clean bypass in `lofi_crt_dither.gdshader`; brightened disabled buttons (`#94a3b8` contrast); separated HP/Shield bars; shifted `BossHudPanel` cleanly below top HUD (`y=74..120`); raised `FAST_DRAFT_DURATION` to `12.0s` (+`2.5s` stat buy grace); switched `floorFull.glb` indoors to tinted matte charcoal/walnut via `Overworld3DHelper.set_subtree_material()`. |
| **PT5** | Expandable `arena_sectors.json` & Spatial Flow | Added strict JSON schema validation + `register_sector_template()` / `reload_sectors_json()`, switched `ArenaGenerator` to bidirectional chunk streaming (fixing void gaps when backtracking) + crumble recovery, built cliff-face Y-band `check_wall_hit()`, upgraded `_SectorRadarStrip` (`ledges`, `jump_pads`, viewport `[ ]` brackets, color-coded tower diamonds + `<`/`>` offscreen chevrons, `vWRAP`), and guarded `bottom_wrap_y >= 356.0`. |
| **PT6** | Cairo Boulevard, Navigation & Camera | Decoupled Arrow keys from movement (Arrows strictly orbit camera), widened street to 76m continuous asphalt with recessed `add_glass_storefront()` doors, lit upper apartment balconies, catenary lantern cables, Wayfinder context prompts, and floating objective marker diamond (`_objective_marker`). |
| **PT7** | Net Café & Boutique Interior Believability | Lowered `floorFull.glb` (`y=-0.10`) so rugs/beacons sit flush (`y=0.035`), added interior `SphereShape3D` `SpringArm3D` (`collision_mask=1`, `set_indoor_camera`), sealed doorway frames with glass lintels, grounded furniture colliders, recessed wall exit signs, seated typing café patrons, and aligned El-Abd sweets (`y=0.72`) flush atop tableCloth. |
| **PT8** | *Gang Beasts* Rigs & Live 3D Family Salon | Fixed brow emote reset bug, added idle eye blinking + blush/mouth + NPC `look_target_world` head-tracking, crafted distinct 3D outfit accessories (`wild_shorts`, `wild_shibshib`, `casual_jeans`, `formal_suit`), hid floating salon `Label3D` clutter during the proposal cutscene, and smoothed `family_salon_3d` 3/4 tween camera above `CutsceneBox`. |

---

## v3.0 Verification Metrics

- **GDScript Compilation Gate (`check_scripts_compile.gd`):** `34/34` scripts checked, `0` broken (`exit 0`).
- **Scene & Project Integrity Linter (`check_godot_project.py`):** `0` errors, `0` warnings across `879` project files (`exit 0`).
- **Automated Playtest Suite (`res://tests/playtest_suite.gd`):** `7/7` suites passed (`PLAYTEST FAILURES: 0`), covering all 4 3D scenes, `GangBeastsAvatar3D` live outfits, indoor `SpringArm3D` clearance, incremental `[Z/X/V/B]` + Gun Tiers `1..5`, Hick's Law card caps & Blood Forge, `arena_sectors.json` schema & bidirectional streaming, monotonic W1–W5 wave scaling, Brawlhalla stagger/pierce `hit_ids`, 5 Math-Art bosses, and Cash-Out 40% stat rebate.
- **Wave Difficulty Progression (Observed Movie Maker Capture Telemetry):** `W1[q=13,hp_x=1.00] -> W2[q=18,hp_x=1.26] -> W3[q=24,hp_x=1.59] -> W4[q=30,hp_x=2.00] -> W5[q=36,hp_x=2.52]`, with `ARENA_TEMPLATES=6`.
- **Movie Maker Verification Capture:** [`cyber_proposal_full_playthrough.mp4`](file:///d:/Work/hci-game/recordings/cyber_proposal_full_playthrough.mp4) (`326 frames @ 30 FPS`, `1280x720`, `4,697,723 bytes`, `CPU avg: 5.43 ms/frame`, `GPU avg: 2.65 ms/frame`), with all 7 extracted frames inspected (`CairoStreet3D`, `NetCafe3D`, `Boutique3D`, `FamilySalon3D`, `CafeArcade` W1/W4/Draft).

---

## v3.1 Audit & Overhaul: Four-Reviewer Panel + *Vampire Survivors* × *Brawlhalla* Fusion

Following the v3.0 baseline, four specialized reviewers (`Clutter & Signal-to-Noise`, `Playability & Controls`, `Learning Curve & Onboarding`, `Addictiveness & Game-Juice`) audited both the codebase and all 7 rendered screenshots under strict clutter-subtraction and spaciousness rules, paired with the *Vampire Survivors* × *Brawlhalla* gameplay overhaul.

### Four-Reviewer Findings & Applied Upgrades

| Reviewer | Domain | Before | Key Zero-Clutter & Game-Feel Upgrades |
| --- | --- | :---: | --- |
| **R09** | Clutter & Signal-to-Noise | `5.5 / 4.5 / 4.0` | Distance-faded 3D world labels (`visibility_range_end = 22.0`); stripped `Zone:`/`Inside:` HUD prefixes; hidden inactive speaker portrait & opaque letterbox in [`cutscene_box.tscn`](file:///d:/Work/hci-game/ui/cutscene_box.tscn); hid mid-air Boutique sign + moved `SMART CASUAL` below elevated marquee (`y=3.55` vs `y=2.42`); removed arcade cabinet text filler & `"SECTOR +N"` stamps; shrank `CRTFrame` margin to `14px`; docked `_SectorRadarStrip` inside bottom bezel (`Wave 3+`); capped/coalesced/de-conflicted popups (`<= 6`, dynamic `get_string_size` width); isolated `DraftOverlay` on `DraftScrim` (`RetroHUD` hidden, `★` badges replacing truncated `"UNCO"`). |
| **R10** | Playability & Controls | `6.0 / 5.5` | Fixed Cairo spawn-inside-doorway traps (`x=±3.2`, `from_street`/`cabinet_return` clears); added `0.35s` scene-entry & `0.30s` draft modal guards; fixed `MOUSE_MODE_CAPTURED` RMB drag + indoor strafe-orbit guard; fixed `take_hit()` dash i-frame return gate; added `_wall_coyote` wall-jumps, strict one-way ledge drop, bomb impact detonation, guarded Boss beams (`0.08s` grace), fixed into-wall Wall-Splat checks (`±48px` offscreen KO clamps), and frozen Boss `0.68s` sweep telegraphs. |
| **R11** | Learning Curve & Onboarding | `5.8` | Added `4.5s` Cairo arrival clock grace; auto-faded `controls_hint` after `3.0s` movement (`controls_hint_learned`); replaced Unicode `↑` glyph with ASCII directional `FWD` wayfinder; added Boutique `"sweets_table"` zone + unowned hint toast; deferred Boss #1 to **Wave 3** so Waves 1–2 establish movement/orb flow; added progressive Draft disclosure (`Wave 1` cards only -> `Wave 2` `[Z/X/V/B]` Pot Stats -> `Wave 3+` Blood Forge) + `HowToPlayMenu` sync. |
| **R12** | Addictiveness & Game-Juice | `4.8` | Integrated *Vampire Survivors* **Smart Auto-Fire** (`auto_aim_enabled and has_auto_aim_target`, `[TAB]` toggle) + ascending `orb_pickup` chime scale + VS Garlic-style radial `aura` knockback + jagged `chain_lightning` bolts + Elite/Tower `trigger_magnet_burst(460px)` + soft swarm separation; paired with *Brawlhalla* grounded melee micro-lunge + **Domino Bowling Knockback** (`"STRIKE!"` chain collisions) + Golden Vault timed tower countdown + `0.85s` wave-clear slow-mo vacuum beat + Boss victory wipeout stats & near-miss outfit summary. |

### v3.1 Final Verification Metrics (Post-Final-Edit)

- **GDScript Compilation (`check_scripts_compile.gd`):** `34/34` scripts checked, `0` broken (`exit 0`).
- **Scene & Project Linter (`check_godot_project.py`):** `0` errors, `0` warnings across `879` project files (`exit 0`).
- **Automated Playtest Suite (`res://tests/playtest_suite.gd`):** `7/7` suites passed (`PLAYTEST FAILURES: 0`), including VS Auto-Fire firing without held input, Brawlhalla Domino Bowling collision damage/stun transfer, dynamic popup/cutscene/HUD/boutique checks, and all 5 Math-Art bosses.
- **Final Movie Maker Walkthrough:** [`cyber_proposal_full_playthrough.mp4`](file:///d:/Work/hci-game/recordings/cyber_proposal_full_playthrough.mp4) (`329 frames @ 30 FPS`, `1280x720`, `10.97s`, `3,547,519 bytes`, `GPU avg: 1.89 ms/frame`), with all 7 extracted keyframe PNGs visually inspected (`CairoStreet3D`, `NetCafe3D`, `Boutique3D`, `FamilySalon3D`, `CafeArcade` W1/W3-Boss/W4-Draft) — confirming zero UI overlaps and zero popup text clipping.

---

## v3.2 Upgrade Icons, Spacious Arena, Continuous Score-Waves & VS Performance Balancing

- **Upgrade-Relative Naming & 37 Bespoke Card Icons ([arcade_cards.json](file:///d:/Work/hci-game/data/arcade_cards.json), [cafe_arcade.gd](file:///d:/Work/hci-game/scenes/arcade/cafe_arcade.gd)):** Renamed all 35 cards, `FUSED A + B` Forge cards, and `[Z] PUNCH DMG` / `[X] GUN TIER` / `[V] SPEED/MAG` / `[B] HP/SHD` Pot Stat buttons directly to match their mechanical effect, paired with custom vector silhouettes inside `52x52` recessed icon badges.
- **Spacious Horizontal & Vertical Arena ([cafe_arcade.tscn](file:///d:/Work/hci-game/scenes/arcade/cafe_arcade.tscn), [arena_sectors.json](file:///d:/Work/hci-game/data/arena_sectors.json), [arena_generator.gd](file:///d:/Work/hci-game/scenes/arcade/arena_generator.gd), [math_art_bosses.gd](file:///d:/Work/hci-game/scenes/arcade/math_art_bosses.gd)):** Expanded visible arcade space to `834x460` (`stretch_shrink = 1`, `Camera2D.zoom = 1.5`), widened sectors from `640px` -> `880px`, spread vertical tiers cleanly (`y=392 / 312 / 232 / 162`), bumped player `JUMP_IMPULSE` (`-405.0`) and jump pads (`-540.0`), and elevated boss crown anchors (`-118px`).
- **Continuous Spawning & Purely Score-Driven Waves ([arcade_entities.gd](file:///d:/Work/hci-game/scenes/arcade/arcade_entities.gd), [cafe_arcade.gd](file:///d:/Work/hci-game/scenes/arcade/cafe_arcade.gd)):** Removed kill-quota stoppage so hordes stream continuously across seamless waves, respawned Crystal Towers `9.0s` after clearing, nudged overlapping foes softly (`push_enemies_away_from`) across drafts, and drove wave milestones strictly via `run_score` on a quadratic *Vampire Survivors* curve (`W1=300`, `W2=800`, `W3=1600`, `W4=2800`, `W5=4500`).
- **Anti-Lag & VS Upgrade Balancing ([card_system.gd](file:///d:/Work/hci-game/scenes/arcade/card_system.gd), [arcade_entities.gd](file:///d:/Work/hci-game/scenes/arcade/arcade_entities.gd), [sfx_synth.gd](file:///d:/Work/hci-game/autoload/sfx_synth.gd)):** Rebalanced card stat increments, `pow(1.12, lvl)` scaling, quadratic stat costs, `0.44s` base / `0.18s` min fire cooldown, `MAX_MULTISHOT=4`, `MAX_ACTIVE_PROJECTILES=32`, `MAX_ORBIT_BLADES=4`, orb value coalescing (`MAX_ORBS=40`), `MAX_PARTICLES=96`, capped `hyper_splash` (`<= 3`), `distance_squared_to()` hot loops, `_camera_rect.grow(96.0)` draw culling, `12 Hz` radar updates, dirty-checked HUD updates, and `40ms` SFX throttling.
- **v3.2 Post-Edit Verification Metrics:** `34/34` GDScripts compiled (`0` broken), `0` errors / `0` warnings across `879` project files, `7/7` automated playtest suites passed (`PLAYTEST FAILURES: 0`), and [`cyber_proposal_full_playthrough.mp4`](file:///d:/Work/hci-game/recordings/cyber_proposal_full_playthrough.mp4) (`329 frames @ 30 FPS`, `1280x720`, `10.97s`, `3,188,368 bytes`, `GPU avg: 8.72 ms/frame`) + all 7 extracted keyframe PNGs inspected cleanly.



---

## v3.3 Progression Rebalance, Unique Wave Identity & Hero Money HUD

- **Balanced Combat & Economy Rework ([card_system.gd](file:///d:/Work/hci-game/scenes/arcade/card_system.gd), [arcade_player.gd](file:///d:/Work/hci-game/scenes/arcade/arcade_player.gd), [arcade_entities.gd](file:///d:/Work/hci-game/scenes/arcade/arcade_entities.gd), [cafe_arcade.gd](file:///d:/Work/hci-game/scenes/arcade/cafe_arcade.gd)):**
  - Replaced exponential `pow(1.12, lvl)` stat growth with linear scaling (`punch +12%/lvl`, `gun +10%/lvl`), capped `rate_overflow_mult <= 1.5x`, trimmed overflow bonus (`0.18` -> `0.10`).
  - Rebalanced auto-fire vs. melee: auto-aim range `490` -> `320`, firearm base damage `22` -> `11`, `tier_dmg_factors` `[1.0, 1.08, 1.16, 1.24, 1.35]`, ranged crits halved (`0.5x` chance, `1.30x` mult), melee base damage `30` -> `32`.
  - Removed free per-wave `+15 HP / +5 SHD` grants, trimmed wave-clear heal (`28%` -> `12%`), and toned down kill/tower siphon (`+0.7 HP / +1.2 SHD` per kill, `+6.0 HP / +8.0 SHD` per tower).
  - Hardened enemy curve: `base_hp = 38.0 * pow(1.38, wave - 1)`, faster Sniper Drone cooldown floor (`1.45s`), steeper score milestones (`W1=340`, `W2=920`, `W3=1860`, `W4=3280`, `W5=5300`).
  - Fixed Multi-KO payout exploit (`_multi_kill_timer` `1.65s` -> `0.85s`, bonuses strictly on exact `#2/+8`, `#3/+16`, `#4/+28`, and every 4th from `x8/+30`).
  - Removed floating `"BANK!"` head text that collided with `"BOMB!"` popups while keeping the pulsing golden capacity ring.
- **Unique Wave Identity, Transition Stinger & Per-Wave Sky ([cafe_arcade.gd](file:///d:/Work/hci-game/scenes/arcade/cafe_arcade.gd), [cafe_arcade.tscn](file:///d:/Work/hci-game/scenes/arcade/cafe_arcade.tscn)):**
  - Added `get_wave_theme()` with unique accent color, title, subtitle, and lerped sky palette per wave (`NIGHT SHIFT`, `SHIELD PATROL`, `BLOOM PROTOCOL`, `BOMBER SURGE`, `STRANGE DRIFT`, `HIVE BREACH`, `MAX OVERDRIVE`).
  - Added top-center `300x48` Wave Crest (`WAVE 01 · NIGHT SHIFT`, score counter, tinted `ProgressBar`) and non-blocking `2.2s` transition stinger banner; shifted `BossHudPanel` (`y=56..100`) and `PagerAlertPanel` (`y=106..150`) to eliminate overlap.
- **Hero Money (`EGP`) Display & Badges ([cafe_arcade.gd](file:///d:/Work/hci-game/scenes/arcade/cafe_arcade.gd), [shared_hud.gd](file:///d:/Work/hci-game/ui/shared_hud.gd), [shared_hud.tscn](file:///d:/Work/hci-game/ui/shared_hud.tscn)):**
  - Built crisp vector `_EgpCoinBadge` icons in both HUDs.
  - Upgraded arcade `TopRightPanel` to a gold-accented Currency Vault (`POT` tag, `22x22` coin, bold `22px` `#fde047` pot counter with `0.25s` white gain flash, emerald `SAFE WALLET` pill, muted silver `PROPOSAL` clock) and added slim HP/SHD bars to `TopLeftPanel`.
  - Wrapped `SharedHUD` wallet in an emerald-gold `WalletPill` with `18x18` coin, `#fde047` `WALLET` tag, and bold `16px` `#4ade80` balance; preserved `zone_label.text == zone_name`.
- **v3.3 Post-Edit Verification Metrics:**
  - **GDScript Compilation (`check_scripts_compile.gd`):** `34/34` scripts checked, `0` broken (`exit 0`).
  - **Scene & Project Linter (`check_godot_project.py`):** `0` errors, `0` warnings across `879` files checked (`exit 0`).
  - **Automated Playtest Suite (`res://tests/playtest_suite.gd`):** `7/7` suites passed (`exit 0`), including updated score/HP assertions, Multi-KO exploit-fix regression test, and `WAVE 01` / `WAVE 03` crest checks.
  - **Movie Maker Walkthrough:** [`cyber_proposal_full_playthrough.mp4`](file:///d:/Work/hci-game/recordings/cyber_proposal_full_playthrough.mp4) (`329 frames @ 30 FPS`, `1280x720`, `10.97s`, `3,094,280 bytes`, `CPU avg: 1.96 ms/frame`, `GPU avg: 2.13 ms/frame`) + all 7 extracted keyframe PNGs inspected via `read_file`.
  - `WAVE_METRICS: W1[score=340,hp_x=1.00] W2[score=920,hp_x=1.38] W3[score=1860,hp_x=1.90] W4[score=3280,hp_x=2.63] W5[score=5300,hp_x=3.63]`.
---

## v4.0.0 — Pure Brawlhalla Combat, Sky Tiers, Ace Attorney Cutscenes, 9 Ending CGs, Bilingual EN/AR, Alley Dealer & Audit Sweep

- **9 Unique Illustrated Ending CGs + Stitch MCP Verdict UI (`assets/art/endings/ending_*.png`):**
  - Generated 9 unique 16:9 hand-painted sunlit impasto & gouache comedy CGs (zero text/watermarks) covering all 3x3 alignment endings (`lawful_good` through `chaotic_evil`), converted to `960x540` PNGs and wired into `FamilySalon3D`, `FamilyEnding`, and `EndingsGallery` thumbnails.
- **Bilingual Arabic (`ar`) + English (`en`) Localization & Fullscreen (`autoload/loc.gd`, `cyber_theme.gd`, `settings_manager.gd`):**
  - Registered `Loc` first autoload with EN/AR toggle buttons in Main Menu, Pause Menu, and Settings Accessibility tab.
  - Attached `Cairo-Bold.ttf` as Arabic glyph fallback on `ChakraPetch-Bold.ttf` and `JetBrainsMono-Medium.ttf`; switched headings directly to `Cairo-Bold.ttf` in Arabic mode.
  - Added global `F11` / `Alt+Enter` borderless fullscreen hotkey and live SFX pulse volume refresh.
- **Ace Attorney Cutscenes & Quirky NPC Voice Blurps (`ui/cutscene_box.gd`, `autoload/sfx_synth.gd`, `core/visuals/portrait_rig.gd`):**
  - Added `_AceAttorneyOverlay` with animated horizontal speed-lines, white flash, box shake, jagged shout bubbles (`OBJECTION!` / `إعتراض!`, `HOLD IT!` / `استنى بس!`, `TAKE THAT!` / `خُد دي!`, `YA SATER!` / `يا ساتر!`), and `"objection_slam"` gavel SFX.
  - Synthesized 7 distinct procedural per-NPC voice blurp profiles (`voice_youssef`, `voice_farah`, `voice_ammo`, `voice_tailor`, `voice_baba`, `voice_mama`, `voice_dealer`) triggered during typewriter reveal + `SHADY_DEALER` portrait rig.
- **3D Overworld Task List & Hidden Back-Alley Dealer (`ui/shared_hud.gd`, `scenes/overworld/cairo_street_3d.gd`):**
  - Added `[T]` toggleable bilingual 3D Task List card below the wayfinder banner (`offset_top = 108.0` to eliminate overlap).
  - Added a purple-lit recessed back-alley nook behind Cyber El-Sa3ada Net Café with the **Back-Alley Plug** offering Suspicious Turkish Espresso (`50 EGP`, `+25%` Brawl power & `+15%` speed), Mystery Alley Dice (`60 EGP`, 50/50 `+140 EGP`), and Counterfeit "Designer" Sticker (`80 EGP`, `+1` Formal aura & secret salon dialogue).
- **Pure Brawlhalla Combat, Temp Weapon Drops, Sky Tiers, Exponential Upgrades & Choreographed Bosses:**
  - Removed permanent auto-fire & infinite player guns; baseline is pure Brawlhalla melee + unarmed `[K]/RMB` Heavy Signature Blow.
  - Added floating **Brawlhalla Weapon-Drop Pods** (`blasters`, `sky_bow`, `rocket_lance`) with limited duration & ammo + `[Q]` weapon throw.
  - Added procedural high-altitude **Sky Archipelago Tiers** (`y=156 / 72 / -18`), `EnemyKind.SKY_ARCHER` bowmen with fan volleys, and **Eastward + Vertical Sky** scaling & reward multipliers.
  - Replaced Pot Stat growth with exponential power (`pow(1.22, lvl)` / `pow(1.20, lvl)` / `pow(1.18, lvl)`) and steep exponential costs (`base * pow(1.85, lvl)` paced at ~5–10% of proposal time).
  - Choreographed non-static movement + Phase 2 (`<50% HP`) across all 5 Math-Art bosses (`GOLDEN_BLOOM` Lissajous, `STRANGE_DRIFT` 4-pocket warps, `TESSELLATED_HIVE` station slides, `PHASE_SHIFTER` sweeping laser bars, `RECURSIVE_CANOPY` out-of-phase sway).
- **Deep Gameplay QA Audit Fixes (P0–P3):**
  - Fixed invisible `EndingsGallery` in `family_salon_3d.tscn`, Reset Album re-unlock bug (`build_ending_package(false)`), trapped invisible mouse cursor on pause during RMB orbit (`NOTIFICATION_PAUSED`), offscreen chunk crumble thrashing (`KEEP_BEHIND_PX = 2800.0`), wave-clear damage invuln, unreachable milestone toasts, scaled Boss/Tower rewards matching popups, melee-only Shield Warden Guard Break, Forge `KEY_1..5` guard, sequential `next_w = current_wave + 1`, removed hardcoded `KEY_C`, `skip_tutorial()` reset, mirrored south-wall exit signs (`rot_y_deg = 180.0`) & Ammo Sayed's west-wall board (`90.0`), street buddy `sender_label` & repeat talks, `context_help_tab = 1`, `ceil()` on `★`/Forge integer stats, Jump Pad `_pad_launch_active`, visor X & blink visibility, and `APP_VERSION = "4.0.0"`.
- **v4.0.0 Post-Edit Verification Metrics:**
  - `check_scripts_compile.gd`: `35/35` scripts checked, `0` broken (`exit 0`).
  - `check_godot_project.py`: `0 errors, 0 warnings in 890 files checked` (`exit 0`).
  - `tests/playtest_suite.gd`: `ALL PLAYTEST CHECKS PASSED (7/7 suites)` (`exit 0`).
  - Movie Maker Walkthrough: [`cyber_proposal_full_playthrough.mp4`](file:///d:/Work/hci-game/recordings/cyber_proposal_full_playthrough.mp4) (`329 frames @ 30 FPS`, `1280x720`, `10.97s`, `3,085,091 bytes`, `GPU avg: 1.77 ms/frame`), all 7 extracted frames + 2 ending CGs visually inspected via `read_file`.
