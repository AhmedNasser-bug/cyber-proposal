extends MinigameBase
## Minigame 3: Color Code
## SCAMPER Lens: Adapt | HCI Principle: Consistency
##
## TODO(mg-03-owner):
## - Sector race using AntGrid zone tiles: lane (grey), rush (green), push (purple), mirror (magenta).
## - Collect Aether Shards and dodge Void Wardens across sectors.
## - Final "corrupted" sector breaks consistency: green pushes and purple accelerates.
## - Award Shards collected + exit time bonus.


func _init() -> void:
	minigame_id = "mg_03_color_code"
	scamper_lens = "Adapt"
	hci_principle = "Consistency"
