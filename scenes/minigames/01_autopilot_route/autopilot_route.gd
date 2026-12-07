extends MinigameBase
## Minigame 1: Autopilot Route
## SCAMPER Lens: Substitute | HCI Principle: Visibility of system status
##
## TODO(mg-01-owner):
## - Vanguard moves automatically along AntGrid via Langton's-ant rules.
## - Player toggles/charges cells pre-launch and on cooldown during flight.
## - Draw dotted cobalt Ghost Route; shrink preview horizon from 20 steps down to 5.
## - Collect Aether Shards on path + award exit gate bonus.


func _init() -> void:
	minigame_id = "mg_01_autopilot_route"
	scamper_lens = "Substitute"
	hci_principle = "Visibility of system status"
