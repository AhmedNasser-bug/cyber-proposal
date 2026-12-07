class_name MinigameBase
extends Node2D
## Shared lifecycle base class for all 6 SCAMPER paid-gig minigames.
## Provides unified countdown initialization, Shard multiplier hooks, and hub routing.

signal minigame_completed(shards: int)
signal minigame_aborted

@export var minigame_id: String = ""
@export var scamper_lens: String = ""
@export var hci_principle: String = ""

var time_remaining: float = 0.0
var earned_shards: int = 0
var is_running: bool = false


func _ready() -> void:
	start_minigame()
	_wire_placeholder_controls()


## Initializes timers and state using GameState difficulty rules.
func start_minigame() -> void:
	time_remaining = GameState.get_minigame_duration()
	earned_shards = 0
	is_running = true
	if not scamper_lens.is_empty():
		GameState.current_zone_label = "%s — %s" % [scamper_lens, hci_principle]
	var hud := get_node_or_null("SharedHUD") as SharedHUD
	if hud:
		hud.refresh_all()


## Awards base Shards scaled by the active difficulty multiplier.
func award_shards(base_amount: int) -> void:
	var scaled: int = int(round(float(base_amount) * GameState.get_shard_multiplier()))
	earned_shards += maxi(0, scaled)
	GameState.add_shards(scaled)


## Marks the gig complete, emits completion signal, and returns to the hub.
## TODO(shared-kit): Wire end-of-gig summary / HUD celebration before returning.
func complete_minigame() -> void:
	if not is_running:
		return
	is_running = false
	GameState.mark_minigame_completed(minigame_id)
	minigame_completed.emit(earned_shards)
	SceneRouter.go_to("hub")


## Aborts the gig early (guarded by ConfirmDialog) and returns to hub.
func abort_minigame() -> void:
	if not is_running:
		return
	is_running = false
	minigame_aborted.emit()
	SceneRouter.go_to("hub")


func _wire_placeholder_controls() -> void:
	var title_label := get_node_or_null("%StubTitleLabel") as Label
	if title_label:
		title_label.text = "%s\nSCAMPER: %s | HCI: %s" % [name, scamper_lens, hci_principle]

	var complete_btn := get_node_or_null("%CompleteStubButton") as Button
	if complete_btn:
		complete_btn.pressed.connect(func() -> void:
			award_shards(50)
			complete_minigame()
		)

	var leave_btn := get_node_or_null("%LeaveStubButton") as Button
	var confirm_dialog := get_node_or_null("%ConfirmDialog") as ConfirmDialog
	if leave_btn and confirm_dialog:
		leave_btn.pressed.connect(func() -> void:
			confirm_dialog.open("Leave Gig Early?", "Abandon this gig and return to the Cyber Café?", "Leave Gig")
		)
		confirm_dialog.confirmed.connect(abort_minigame)
	elif leave_btn:
		leave_btn.pressed.connect(abort_minigame)
