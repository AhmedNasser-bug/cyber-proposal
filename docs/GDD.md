# Game Design Document — *Cyber Proposal: The Café Arcade*

## 1. Story & 4-Mode Premise
On his proposal morning in Cairo, Youssef answers Farah's call outside **Cyber El-Sa3ada**. His reply chooses **Easy**, **Medium**, **Hard**, or **Cozy** (raincheck endless grind). After sprinting the 3D neighborhood block into the glowing café, he jacks into a retro lo-fi CRT roguelike machine to build EGP for his outfit — risking everything on push-your-luck waves, Card Forge burns, and Voluntary Overtime.

## 2. Combat, Streaming Islands & Orb Economy
- **Movement (*Super Meat Boy*):** Zero-floatiness ground acceleration, coyote time, jump buffering, variable jump cutoff, wall-slide, momentum-preserving wall-jumps, and Shift dash.
- **Arsenal (*Brawlhalla* + Passives):** Directional melee (`J`/`LMB`) with ring-out knockback and 2x tower damage, aimed firearms (`K`/`RMB`, hard projectile cap of `<= 48` active shots / `<= 5` multishot), arcing Void Bombs (`L`/`Q`), and auto-proccing passives (Orbital Saw Ring, Wall-Jump Chain Lightning, Dash Burn Trail, Streak Shock Aura).
- **Dual-Actor Pressure & Orb Slots (*Dead Cells*):** Active islands maintain a ~20:1 enemy-to-tower pressure ratio. Slain enemies drop magnetic orbs into finite carrying slots; full slots pulse bright white with audio alerts until banked at a Crystal Tower or wave checkpoint.

## 3. Procedural Wave Cards, Card Forge & LLM Seam
- `data/arcade_cards.json` defines 24+ cards across all 6 upgrade levers (**Player Stats, Arsenal, Staging, Tower Mods, Environment Mutators, Currency Multipliers**).
- `CardSystem.CardGeneratorBase` isolates draft & merge generation behind a clean interface seam so a future local tiny LLM can synthesize bespoke cards dynamically.
- **Card Forge:** Players can burn permanent **Clothes Wallet EGP** (`GameState.burn_clothes_egp`) to fuse any 2 owned cards into a boosted `CORRUPTED` Tier-II card (`1.45x` combined stats + `+30% EGP`).

## 4. 5 Real-Time Procedural Background Math-Art Bosses
Rendered at stepped `9 FPS` inside `lofi_crt_dither.gdshader` to communicate phase timing via motion & brightness alone (**Visibility of System Status**):
1. **The Golden Bloom** (Golden Spiral + Rose Curves)
2. **The Strange Drift** (Chaotic Attractor + Velocity Brightness)
3. **The Tessellated Hive** (Hex Grid + Superformula Morphing)
4. **The Phase Shifter** (Counter-Rotating Animated Moiré)
5. **The Recursive Canopy** (Fractal Trees on Hex Lattice)

## 5. Voluntary Overtime & 3×3 Alignment
If the proposal clock hits `00:00` in non-Cozy modes, gameplay continues seamlessly in crimson `+LATE` Overtime while Farah's panicked SMS pings escalate across 3 tiers (`FASHIONABLY LATE` -> `BABA IS FUMING` -> `STOOD THEM UP`). Family reactions synthesize Outfit Style (`Lawful/Neutral/Chaotic`), EGP % (`Good/Neutral/Evil`), Sweets Box bonus, Overtime tier, and Forge EGP burns.
