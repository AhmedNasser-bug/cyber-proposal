# Changelog

All notable changes to **Cyber Proposal: SCAMPER Minigames and Alignment** are documented in this file.

## [1.0.0] - 2026-12-12

### Added
- Full 2.5D playable Godot `4.7.2` release spanning Cairo Dusk Main Menu, Smartphone-framed opening Phone Call difficulty selection (`9 PM Relaxed`, `7 PM Normal`, `5 PM Rush`), *Cyber El-Sa3ada* Café Hub with Ammo Sayed and 6 named regulars, procedural `SfxSynth` audio, and expressive vector `PortraitRig` characters.
- All 6 SCAMPER arcade + Langton's-ant puzzle minigames: **Autopilot Route** (Substitute · Visibility), **Ripple Fire** (Combine · Feedback), **Color Code** (Adapt · Consistency), **Frequency Overload** (Modify · Hick's Law), **Deadman's Lane** (Eliminate · Error Prevention), and **Rewind Run** (Reverse · User Control and Freedom).
- **Outfit Hunt** (*El-Anaqa Boutique*, Put to other use · Recognition over recall): downtown Cairo hidden-object outfit shop featuring 10 distinct item silhouettes, 10 grounded Cairo decoy props, Sherlock Hint spotlight, live slot equip/swap preview, and Ammo Adel banter.
- **Family Salon Endings**: 3×3 alignment reaction grid (`Lawful/Neutral/Chaotic` × `Good/Neutral/Evil`) with bespoke **Ahwa El-Arees** Farah dialogue across all 9 endings, El-Abd sweets box bonus, overtime arrival beat, and persistent `X/9` Salon Verdict Album (`user://endings.cfg`).
- Live **Farah CairoChat** toast alerts between scenes, CRT monitor bezel with live Patron Reaction chips, and post-gig `CYBER DEV NOTE` HCI takeaways.
- Automated headless playtest suite ([`tests/playtest_suite.gd`](tests/playtest_suite.gd)) plus Game Design, Creative Direction, Asset References, Team Split, Mermaid Architecture specs, and multi-iteration Playtest Report under `docs/`.

### Changed
- Replaced Aether Shard crystals with bi-metallic **Egyptian Pound (`1 EGP`)** coins and unified `Earned` / `Wallet` HUD accounting across every screen.
- Rebalanced EGP economy (`~100` base EGP per gig against `600 / 900 / 1200` difficulty caps), normalized survival spawn budgets across Relaxed/Normal/Rush, and moved SCAMPER/HCI labels out of live gameplay HUDs so players experience each principle before reading the takeaway.

### Fixed
- Closed 4 EGP exploits (abort-keep, pause-restart leak, replay stacking, and stage coin respawn) using commit-on-complete delta accounting and per-stage coin tracking.
- Fixed **Autopilot Route** Warden-blind ghost predictions & crash-frame skip; **Ripple Fire** instant-pop feedback leaks; **Color Code** Row-0 bypasses & 60Hz Green/Mirror oscillation; **Frequency Overload** digit cheats & stale shields on Simplify; **Deadman's Lane** Frame-1 friendly fire during `FULL_LANES`; **Rewind Run** phase-through, timeline desync & stationary-ship click soft-lock; **Outfit Hunt** duplicate silhouettes & `% 5` decoy rendering bug; **Pause Menu** Esc modal stacking; and Mama's hijab drape in `PortraitRig`.
