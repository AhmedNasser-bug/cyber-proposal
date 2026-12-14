# Asset References & Attributions — *Cyber Proposal: 3D Cairo Overworld & The Café Arcade*

All external third-party 3D models, audio SFX, sprites, and fonts used in this project carry permissive **CC0 (Public Domain)** or **OFL 1.0** licenses. Zero copyright-restricted assets are bundled.

---

## 1. Downloaded 3D Models (CC0 1.0 — Kenney.nl)

| Pack | Verified Official Source | Local Directory | Files Extracted | Role in Game |
| --- | --- | --- | --- | --- |
| **Kenney Retro Urban Kit** | `https://kenney.nl/assets/retro-urban-kit` | `assets/models/urban/` | 124 `.glb` + textures + `License.txt` | Cairo dusk asphalt street, sidewalks, park trees, street benches |
| **Kenney City Kit (Commercial)** | `https://kenney.nl/assets/city-kit-commercial` | `assets/models/commercial/` | 41 `.glb` + textures + `License.txt` | Storefront commercial buildings & cyber-café entrance awning |
| **Kenney City Kit (Roads)** | `https://kenney.nl/assets/city-kit-roads` | `assets/models/roads/` | 95 `.glb` + textures + `License.txt` | Curved streetlights illuminating Cairo dusk sidewalk |
| **Kenney Furniture Kit** | `https://kenney.nl/assets/furniture-kit` | `assets/models/furniture/` | 140 `.glb` + textures + `License.txt` | Cyber El-Sa3ada tiled floor, gaming desks, monitors, chairs, sofas, bookshelves, potted plants, TV console |
| **Kenney Mini Characters 1** | `https://kenney.nl/assets/mini-characters-1` | `assets/models/characters/` | 43 `.glb` + textures + `License.txt` | Playable 3D Youssef (`character-male-a.glb`) & NPC Ammo Sayed (`character-male-d.glb`) |

---

## 2. Downloaded Audio SFX & 1-Bit Sprites (CC0 1.0 — Kenney.nl)

| Pack | Verified Official Source | Local Directory | Files Extracted | Role in Game |
| --- | --- | --- | --- | --- |
| **Kenney Impact Sounds** | `https://kenney.nl/assets/impact-sounds` | `assets/audio/sfx/impact/` | 130 `.ogg` + `License.txt` | Footsteps, melee hits, Crystal Tower glass shatters, heavy bell banking |
| **Kenney Sci-Fi Sounds** | `https://kenney.nl/assets/sci-fi-sounds` | `assets/audio/sfx/scifi/` | 73 `.ogg` + `License.txt` | Firearms, melee swings, dash forcefield, explosions, boss warnings |
| **Kenney Interface Sounds** | `https://kenney.nl/assets/interface-sounds` | `assets/audio/sfx/ui/` | 100 `.ogg` + `License.txt` | Button clicks, confirmations, card picks, Forge merges, horror glitch buzz, Farah SMS pings |
| **Kenney 1-Bit Pack** | `https://kenney.nl/assets/1-bit-pack` | `assets/sprites/1bit/` | 2 packed sprite sheets + `License.txt` | Reference & monochrome pixel tiles |

---

## 3. Fonts & Custom Shader / Procedural Modules

| Asset | Source / License | Local Path | Notes |
| --- | --- | --- | --- |
| **Cairo Bold** | Google Fonts (SIL OFL 1.1) | `assets/fonts/Cairo-Bold.ttf` | Clean UI body & Arabic-inspired typography |
| **Chakra Petch Bold** | Google Fonts (SIL OFL 1.1) | `assets/fonts/ChakraPetch-Bold.ttf` | Crisp futuristic arcade & CRT display headers |
| **JetBrains Mono Medium** | JetBrains (SIL OFL 1.1) | `assets/fonts/JetBrainsMono-Medium.ttf` | Aligned HUD timers & EGP counters |
| **Main Menu Dual Art** | Project bespoke generated artwork | `assets/art/menu_sunlit_cairo.png`, `assets/art/menu_crt_horror_flash.png` | Sunlit hand-painted gouache Cairo entryway & quantized Bayer-dithered horror flash |
| **Lo-Fi CRT Shader** | Custom Godot 4 `canvas_item` shader | `assets/shaders/lofi_crt_dither.gdshader` | 4x4 Bayer ordered dithering, 4-color ramp quantization, phosphor bloom, RGB aberration, scanlines & glitch tears |
| **5 Procedural Math-Art Bosses** | Custom Godot `Node2D` vector/particle renderers | `scenes/arcade/math_art_bosses.gd` | Stepped 9 FPS Golden Bloom, Strange Drift, Tessellated Hive, Phase Shifter & Recursive Canopy |
