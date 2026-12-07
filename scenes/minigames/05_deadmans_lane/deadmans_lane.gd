extends MinigameBase
## Minigame 5: Deadman's Lane
## SCAMPER Lens: Eliminate | HCI Principle: Error prevention
##
## TODO(mg-05-owner):
## - Eliminate manual fire input: Vanguard auto-fires down its current lane.
## - Drift rounded-white CivilianPods between Void Wardens.
## - Lane tiles lock player safely out of civilian corridors; later waves reduce/remove lanes.
## - Award Shards for Wardens destroyed; penalize Shards if a CivilianPod is shot.


func _init() -> void:
	minigame_id = "mg_05_deadmans_lane"
	scamper_lens = "Eliminate"
	hci_principle = "Error prevention"
