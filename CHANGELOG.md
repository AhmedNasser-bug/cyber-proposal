# Changelog

All notable changes to **Cyber Proposal** are documented in this file.

## [2.1.0] - 2026-12-14

### Changed — Racing UI Consistency, Painted Cutscenes, Vignette + Bloom & Arcade Combat Polish
- **Unified Racing-Game Telemetry UI (`CyberTheme`)**: Eliminated generic rounded panels across the non-CRT game (`MainMenu`, `PhoneCall`, `CairoStreet3D` prompts/controls, `OutfitHunt`, `FamilyEnding`, `SharedHUD`, `PauseMenu`, `ConfirmDialog`) with sharp `0px` chamfered panels, angled motorsport buttons, cyan/amber left telemetry stripes, and numbered grid actions.
- **Decluttered Main Menu + Championship Emblem**: Mounted custom `assets/art/logo_cyber_proposal.png` inside a dark motorsport sidebar leaving the sunlit Cairo illustration clear, plus streamlined 3 primary actions (`01 // START PROPOSAL RUN`, `02 // COZY ENDLESS ARCADE`, `03 // QUIT TO DESKTOP`).
- **Painted Cutscenes & Rich Cairo Salon Ending**: Replaced flat geometric cutout boxes with animated `2.39:1` letterbox bars and painted anime-gouache bust portraits (`portrait_youssef.png`, `portrait_farah.png`, `portrait_ammo_sayed.png`, `portrait_baba.png`, `portrait_mama.png`) framed atop a full painted Cairo salon backdrop (`salon_backdrop.png`).
- **Atmospheric Screen Vignette & Selective ACES Bloom**: Added `assets/shaders/screen_vignette.gdshader` across scenes and enabled ACES Filmic tonemapping + selective HDR bloom in `CairoStreet3D` so the CRT rig, street lamps, and boutique signs glow cleanly.
- **Café Arcade — Upper-Sky Boss Framing, Tower Shockwave, Adaptive Vitality+Shield & Icon Draft Cards**:
  - Compacted all 5 Math-Art bosses and raised their anchor high into the upper sky (`camera_center + Vector2(0, -78)`), lengthened warning telegraphs (`1.55s`), tuned projectile speed/HP, and added a `30%` max-HP **Resonance Shockwave** to Bosses whenever a Crystal Tower is shattered.
  - Replaced static 5-hit HP with an endless **Vitality (`100`) + Regenerating Shield (`40`)** system featuring `3.2s` recharge delay (`+11/s`), enemy kill siphon (`+3.5 HP / +6 SHD`), tower shatter recovery, and per-wave Max HP/Shield scaling (`+15 HP / +5 SHD`).
  - Redesigned Draft cards with custom vector category badges (`_CardIconBadge`) and top-centered Pager placement so notifications never collide with card choices.
- **Full-Game Playtest Video**: Added `recordings/cyber_proposal_full_playthrough.mp4` (`1280×720 @ 30fps`).

## [2.0.0] - 2026-12-14

### Changed — Major 3D Cairo Overworld & Café Arcade Roguelike Overhaul
- **Dual-Style Creepy Main Menu**: Sunlit hand-painted anime impasto/gouache Cairo alleyway artwork (`assets/art/menu_sunlit_cairo.png`) that flashes for split-second bursts (`0.09–0.19s`) into a quantized Bayer-dithered dark-fantasy CRT frame (`assets/art/menu_crt_horror_flash.png` + `lofi_crt_dither.gdshader`).
- **4 Phone Call Modes**: Added **Cozy** (*"Actually... let's raincheck today."*) alongside **Easy**, **Medium**, and **Hard**, disabling the global clock and family verdict for endless build hoarding & boss hunting.
- **3D Third-Person Cairo Overworld (`CairoStreet3D` + `Player3D`)**: Walkable 3D Cairo dusk street & *Cyber El-Sa3ada* café interior built from downloaded CC0 Kenney 3D `.glb` kits (`city-kit-commercial`, `city-kit-roads`, `retro-urban-kit`, `furniture-kit`, `mini-characters-1`) and CC0 `.ogg` audio packs (`impact-sounds`, `sci-fi-sounds`, `interface-sounds`).
- **Single High-Replayability Café Arcade Roguelike (`CafeArcade`)**: Replaced the 6 legacy SCAMPER minigames with one fast 2D procedural platform-fighter roguelike inside a `480×270` lo-fi Bayer-dithered CRT `SubViewport`:
  - *Super Meat Boy* nimble platforming + *Brawlhalla* directional melee + firearms + Void Bombs + auto-proccing passives.
  - **Streaming Archipelago** procedural floating islands that spawn ahead and crumble behind, keeping a ~20:1 enemy-to-tower ratio and directional edge pings.
  - **Dead Cells Orb Staging & EGP Gambling**: Bank staged orbs by shattering crystal towers or clearing waves; Cash Out safely to your Clothes Wallet, Double Down into the next wave, or burn permanent Clothes Wallet EGP at the **Card Forge** to merge 2 cards into a `CORRUPTED` Tier-II card (`data/arcade_cards.json` + extensible LLM-ready `CardGenerator` seam).
  - **All 5 Real-Time Procedural Background Math-Art Bosses**: *The Golden Bloom* (Spiral + Rose Curve), *The Strange Drift* (Chaotic Attractor + Velocity Color), *The Tessellated Hive* (Hex Grid + Superformula), *The Phase Shifter* (Animated Moiré), and *The Recursive Canopy* (Fractal Trees).
  - **Voluntary Overtime Trap**: Past `00:00`, players can keep playing in crimson `+LATE` Overtime while Farah's frantic SMS notifications flash on the CRT bezel (`FASHIONABLY LATE` -> `BABA IS FUMING` -> `STOOD THEM UP`), directly altering `FamilyEnding` outcomes.

## [1.0.0] - 2026-12-12

- Initial 6-SCAMPER minigame release (`v1.0.0`), superseded by `v2.0.0` overhaul.
