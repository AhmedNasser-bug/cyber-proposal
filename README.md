# Cyber Proposal · 3D Cairo Overworld & The Café Arcade

A Godot **4.7.2** (`GDScript 2.0` / `Forward+ D3D12`) hybrid narrative roguelike built for CS310 HCI: sprint a **3D third-person Cairo street** into **Cyber El-Sa3ada Café**, jack into a **curved retro lo-fi Bayer-dithered CRT roguelike arcade**, gamble your score & burn clothes money on corrupted card fusions, outplay **5 upper-sky Math-Art Bosses**, and rush to Farah's painted Cairo family salon before Overtime catches up with you.

> **Playtest Recording:** Watch the full end-to-end walkthrough in [recordings/cyber_proposal_full_playthrough.mp4](recordings/cyber_proposal_full_playthrough.mp4).

---

## Core Experience

1. **Creepy Dual-Style Main Menu**: Radiant hand-painted anime impasto Cairo morning art that flashes for split-second bursts into a dark-fantasy quantized CRT frame.
2. **Phone Call (4 Modes)**:
   - **Easy** (*"Give me a few hours, I'm on my way later."*) — `7:00` clock · `x1.0` EGP
   - **Medium** (*"I'll be there this afternoon."*) — `4:30` clock · `x1.5` EGP
   - **Hard** (*"I'm leaving the house right now."*) — `2:45` clock · `x2.2` EGP
   - **Cozy** (*"Actually... let's raincheck today."*) — Endless build hoarding & boss hunting with no proposal timer.
3. **3D Third-Person Overworld (`scenes/overworld/cairo_street_3d.tscn`)**: Nimble `Player3D` movement (`WASD` move, `Space` jump, `Shift` dash, `E` interact) populated with CC0 Kenney 3D `.glb` buildings, café furniture, PCs, Ammo Sayed, and the flickering CRT Arcade Rig.
4. **The Café Arcade (`scenes/arcade/cafe_arcade.tscn`)**:
   - **Controls**: `WASD`/Arrows move & drop-through, `Space` jump / wall-jump, `Shift` invulnerable dash, `J` / `LMB` 4-direction melee (`2x` tower damage + ring-outs), `K` / `RMB` aimed firearm, `L`/`Q` arcing Void Bomb, `C` Cash Out.
   - **Streaming Archipelago**: Continuously generated *Brawlhalla*-style floating islands ahead; old islands crumble behind.
   - **Adaptive Endless Vitality & Vector-Icon Draft**: `100 HP + 40 Regenerating Shield`, kill siphon recovery, wave Max HP scaling, **Smart Auto-Aim**, and decluttered visual-icon Draft cards (`2->3->4->5` Hick's Law scaling) or **[F] Forge Merge** sacrificing permanent **Clothes EGP**.
   - **5 Upper-Sky Math-Art Bosses + Tower Resonance**: *Golden Bloom*, *Strange Drift*, *Tessellated Hive*, *Phase Shifter*, *Recursive Canopy* — framed in the upper horizon with Tower Shatter Resonance Shockwaves.
5. **Painted Cutscenes, Outfit Hunt & Cairo Salon Endings**: Animated `2.39:1` letterboxed dialogue with painted character portraits, ACES Filmic bloom + atmospheric screen vignette across unified motorsport UI, Sherlock silhouette boutique, and 3×3 Family Alignment outcomes inside Farah's salon.

---

## Verification & Testing

```powershell
# Script compile check (expect: broken: 0)
& "D:\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "d:\Work\hci-game" -s "C:\Users\enjoy\.agents\skills\godot-gdscript\assets\check_scripts_compile.gd"

# Scene & project integrity lint (expect: 0 errors, 0 warnings)
python "C:\Users\enjoy\.agents\skills\godot-nodes-scenes\scripts\check_godot_project.py" "d:\Work\hci-game" --json

# Automated headless playtest suite (6/6 suites)
& "D:\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "d:\Work\hci-game" -s "res://tests/playtest_suite.gd"
```

---

## License & Credits

- **3D Models, 1-Bit Sprites & OGG Audio:** [Kenney.nl](https://kenney.nl/assets) CC0 Public Domain packs documented in [docs/ASSET_REFERENCES.md](docs/ASSET_REFERENCES.md).
- **Architecture Diagrams:** [docs/architecture/GRAPHIFY_INDEX.md](docs/architecture/GRAPHIFY_INDEX.md).
