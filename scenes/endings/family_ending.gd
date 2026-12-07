extends Control
## Family Ending screen: displays 1 of 9 alignment reactions
## based on Outfit Style (Lawful / Neutral / Chaotic) x Shards % (Good / Neutral / Evil).
## TODO(ending-owner): Add 9 illustrated reaction screens + 2-line dialogue + sweets bonus line.

@onready var ending_label: Label = %EndingLabel
@onready var stats_label: Label = %StatsLabel
@onready var play_again_button: Button = %PlayAgainButton
@onready var main_menu_button: Button = %MainMenuButton


func _ready() -> void:
	var ending_key: String = GameState.get_ending_key()
	var shard_pct: float = GameState.get_shard_percentage()
	ending_label.text = "Family Reaction Alignment: %s" % ending_key.to_upper()
	stats_label.text = "Shards: %d (%.1f%%) | EGP: %d | Sweets Box: %s" % [
		GameState.total_shards,
		shard_pct,
		GameState.egp_balance,
		"Yes" if GameState.has_sweets_box else "No",
	]
	play_again_button.pressed.connect(func() -> void: SceneRouter.go_to("phone_call"))
	main_menu_button.pressed.connect(func() -> void: SceneRouter.go_to("main_menu"))
