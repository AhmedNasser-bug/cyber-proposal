extends Node
## Centralized scene navigation singleton for Cyber Proposal.

const SCENES: Dictionary[String, String] = {
	"main_menu": "res://scenes/menus/main_menu.tscn",
	"intro_bento": "res://scenes/menus/intro_bento.tscn",
	"phone_call": "res://scenes/menus/phone_call.tscn",
	"overworld_3d": "res://scenes/overworld/cairo_street_3d.tscn",
	"net_cafe_3d": "res://scenes/overworld/net_cafe_3d.tscn",
	"boutique_3d": "res://scenes/overworld/boutique_3d.tscn",
	"family_salon_3d": "res://scenes/overworld/family_salon_3d.tscn",
	"arcade": "res://scenes/arcade/cafe_arcade.tscn",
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
