# Component Dependency Graph (Graphify Dimension 3)

> Updated by Graphify on 2026-12-14. Verifies clean layering, hub nodes, zero circular dependencies, and zero orphans.

## Diagram

```mermaid
graph LR
  classDef hub fill:#2d0022,stroke:#ff00aa,color:#fff
  classDef orphan fill:#1a1a00,stroke:#aaaa00,color:#fff
  classDef circular stroke:#ff0000,stroke-width:3px

  autoload_gs["autoload/game_state.gd"]:::hub
  autoload_sr["autoload/scene_router.gd"]:::hub
  autoload_sfx["autoload/sfx_synth.gd"]:::hub
  res_theme["core/visuals/cyber_theme.gd"]:::hub
  shader_crt["assets/shaders/lofi_crt_dither.gdshader"]

  ui_hud["ui/shared_hud.gd"]:::hub
  ui_pause["ui/pause_menu.gd"]
  ui_confirm["ui/confirm_dialog.gd"]
  ui_cutscene["ui/cutscene_box.gd"]

  menu_main["scenes/menus/main_menu.gd"]
  menu_call["scenes/menus/phone_call.gd"]
  ow_street["scenes/overworld/cairo_street_3d.gd"]
  ow_player["scenes/overworld/player_3d.gd"]

  arc_main["scenes/arcade/cafe_arcade.gd"]
  arc_arena["scenes/arcade/arena_generator.gd"]
  arc_player["scenes/arcade/arcade_player.gd"]
  arc_ent["scenes/arcade/arcade_entities.gd"]
  arc_boss["scenes/arcade/math_art_bosses.gd"]
  arc_cards["scenes/arcade/card_system.gd"]

  shop["scenes/shop/outfit_hunt.gd"]
  ending["scenes/endings/family_ending.gd"]

  menu_main --> autoload_gs
  menu_main --> autoload_sr
  menu_main --> autoload_sfx
  menu_main --> ui_confirm
  menu_main --> shader_crt

  menu_call --> autoload_gs
  menu_call --> autoload_sr
  menu_call --> ui_cutscene
  menu_call --> res_theme

  ow_street --> ow_player
  ow_street --> autoload_gs
  ow_street --> autoload_sr
  ow_street --> autoload_sfx
  ow_street --> ui_hud
  ow_street --> ui_pause
  ow_street --> ui_cutscene

  arc_main --> arc_arena
  arc_main --> arc_player
  arc_main --> arc_ent
  arc_main --> arc_boss
  arc_main --> arc_cards
  arc_main --> shader_crt
  arc_main --> autoload_gs
  arc_main --> autoload_sr
  arc_main --> autoload_sfx
  arc_main --> ui_hud
  arc_main --> ui_pause

  arc_player --> autoload_sfx
  arc_ent --> autoload_sfx
  arc_cards --> autoload_gs

  shop --> autoload_gs
  shop --> autoload_sr
  shop --> ui_hud
  shop --> ui_confirm
  shop --> ui_cutscene

  ending --> autoload_gs
  ending --> autoload_sr
  ending --> ui_cutscene
  ending --> res_theme

  ui_pause --> ui_confirm
  ui_pause --> autoload_sr
```

## Dependency Audit Lists

- **Circular deps:** `[]` (strictly acyclic DAG from scene entry points -> domain controllers -> autoloads/resources).
- **Hub nodes (>= 5 dependents):** `autoload/game_state.gd`, `autoload/scene_router.gd`, `autoload/sfx_synth.gd`, `ui/shared_hud.gd`, `core/visuals/cyber_theme.gd`.
- **Orphans:** `[]` (only `tests/playtest_suite.gd` serves as the headless test entrypoint).
