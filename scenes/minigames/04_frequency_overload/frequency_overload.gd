extends MinigameBase
## Minigame 4: Frequency Overload
## SCAMPER Lens: Modify | HCI Principle: Simplicity (Hick's law)
##
## TODO(mg-04-owner):
## - Spawn Wardens with color-coded shields matched to weapon frequency keys (freq_1..freq_8).
## - Escalate active keys across waves: 2 -> 4 -> 8, then fold back via "Simplify" upgrade to 2 smart keys.
## - Award Shards per shield broken + speed bonus for fast matches.


func _init() -> void:
	minigame_id = "mg_04_frequency_overload"
	scamper_lens = "Modify"
	hci_principle = "Simplicity (Hick's law)"
