extends Node
## Centralized scene navigation singleton for Cyber Proposal.

const SCENES: Dictionary[String, String] = {
	"main_menu": "res://scenes/menus/main_menu.tscn",
	"phone_call": "res://scenes/menus/phone_call.tscn",
	"hub": "res://scenes/hub/cyber_cafe_hub.tscn",
	"mg_01": "res://scenes/minigames/01_autopilot_route/autopilot_route.tscn",
	"mg_02": "res://scenes/minigames/02_ripple_fire/ripple_fire.tscn",
	"mg_03": "res://scenes/minigames/03_color_code/color_code.tscn",
	"mg_04": "res://scenes/minigames/04_frequency_overload/frequency_overload.tscn",
	"mg_05": "res://scenes/minigames/05_deadmans_lane/deadmans_lane.tscn",
	"mg_06": "res://scenes/minigames/06_rewind_run/rewind_run.tscn",
	"outfit_hunt": "res://scenes/shop/outfit_hunt.tscn",
	"family_ending": "res://scenes/endings/family_ending.tscn",
}


## Transitions to a registered scene key and clears pause state.
func go_to(scene_key: String) -> void:
	if not SCENES.has(scene_key):
		push_error("SceneRouter: unknown scene key '%s'" % scene_key)
		return

	get_tree().paused = false
	var target_path: String = SCENES[scene_key]
	var err: Error = get_tree().change_scene_to_file(target_path)
	if err != OK:
		push_error("SceneRouter: failed to load '%s' (err=%d)" % [target_path, err])


## Reloads the active scene cleanly (used by PauseMenu Restart).
func reload_current() -> void:
	get_tree().paused = false
	var err: Error = get_tree().reload_current_scene()
	if err != OK:
		push_error("SceneRouter: failed to reload current scene (err=%d)" % err)
