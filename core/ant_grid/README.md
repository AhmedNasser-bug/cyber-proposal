# AntGrid (Shared Puzzle Core)

Shared Langton's-ant rule grid and zone tile container reused by:

- **1. Autopilot Route** (`scenes/minigames/01_autopilot_route/`)
- **2. Ripple Fire** (`scenes/minigames/02_ripple_fire/`)
- **3. Color Code** (`scenes/minigames/03_color_code/`)
- **6. Rewind Run** (`scenes/minigames/06_rewind_run/`)

## Contract
- **Rule cells:** Dark (`false`) turns right and flips to teal (`true`); teal (`true`) turns left and flips to dark (`false`).
- **Zones:** `NONE`, `LANE` (grey stripes), `RUSH` (green chevrons), `PUSH` (purple arrows), `MIRROR` (magenta frame).
- **Rendering & signals:** Week-1 shared kit team will add grid cell rendering, ghost-route preview drawing, and tilemap/node pooling without breaking the public API in `ant_grid.gd`.
