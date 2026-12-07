extends Control
## Opening phone call scene: the player's answer ("When are you getting here?")
## sets the difficulty, per-minigame timer, and Shard multiplier.

@onready var relaxed_button: Button = %RelaxedButton
@onready var normal_button: Button = %NormalButton
@onready var rush_button: Button = %RushButton
@onready var back_button: Button = %BackButton


func _ready() -> void:
	relaxed_button.pressed.connect(func() -> void: _start_with_difficulty(GameState.Difficulty.RELAXED))
	normal_button.pressed.connect(func() -> void: _start_with_difficulty(GameState.Difficulty.NORMAL))
	rush_button.pressed.connect(func() -> void: _start_with_difficulty(GameState.Difficulty.RUSH))
	back_button.pressed.connect(func() -> void: SceneRouter.go_to("main_menu"))
	normal_button.grab_focus()


func _start_with_difficulty(chosen: GameState.Difficulty) -> void:
	GameState.reset_run(chosen)
	SceneRouter.go_to("hub")
