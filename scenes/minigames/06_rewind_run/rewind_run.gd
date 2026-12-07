extends MinigameBase
## Minigame 6: Rewind Run
## SCAMPER Lens: Reverse | HCI Principle: User control and freedom
##
## TODO(mg-06-owner):
## - Vanguard navigates hazard field on AntGrid via reversible Langton's-ant rules.
## - Player triggers `rewind` (Z) to step backwards with AntGrid.step_ant_reverse() and re-charge cells.
## - Escalate available rewinds: Unlimited -> 3 -> 1 -> 0.
## - Award Shards collected + bonus per unused rewind remaining.


func _init() -> void:
	minigame_id = "mg_06_rewind_run"
	scamper_lens = "Reverse"
	hci_principle = "User control and freedom"
