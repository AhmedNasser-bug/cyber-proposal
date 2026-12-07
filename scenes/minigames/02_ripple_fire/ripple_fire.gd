extends MinigameBase
## Minigame 2: Ripple Fire
## SCAMPER Lens: Combine | HCI Principle: Feedback
##
## TODO(mg-02-owner):
## - Classic shooter controls; missed shots flip the AntGrid cell they hit.
## - Warden drones move via AntGrid Langton's-ant rules, so misses alter enemy paths.
## - Escalation: instant hit flash/SFX -> 0.5s delayed feedback -> muted wave -> restored instant feedback.
## - Award Shards per drone kill + 3-kill no-miss combo bonus.


func _init() -> void:
	minigame_id = "mg_02_ripple_fire"
	scamper_lens = "Combine"
	hci_principle = "Feedback"
