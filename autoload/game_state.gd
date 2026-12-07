extends Node
## Global run state singleton for Cyber Proposal.
## Tracks difficulty parameters, global clock, Aether Shards, EGP balance,
## completed minigames, purchased outfit pieces, and 3x3 alignment axes.

signal shards_changed(new_total: int)
signal egp_changed(new_balance: int)
signal difficulty_changed(new_difficulty: Difficulty)
signal clock_updated(seconds_remaining: float)

enum Difficulty {
	RELAXED,
	NORMAL,
	RUSH,
}

enum MoralAxis {
	EVIL,
	NEUTRAL,
	GOOD,
}

enum OrderAxis {
	LAWFUL,
	NEUTRAL,
	CHAOTIC,
}

enum OutfitStyle {
	FORMAL,
	SMART_CASUAL,
	WILD,
}

## Baseline difficulty tuning values (to calibrate during playtesting).
const DIFFICULTY_CONFIG: Dictionary = {
	Difficulty.RELAXED: {
		"label": "9 PM — Relaxed",
		"minigame_seconds": 90.0,
		"shard_multiplier": 1.0,
		"global_seconds": 540.0,
		"max_possible_shards": 600,
	},
	Difficulty.NORMAL: {
		"label": "7 PM — Normal",
		"minigame_seconds": 60.0,
		"shard_multiplier": 1.5,
		"global_seconds": 360.0,
		"max_possible_shards": 900,
	},
	Difficulty.RUSH: {
		"label": "5 PM — Rush",
		"minigame_seconds": 40.0,
		"shard_multiplier": 2.0,
		"global_seconds": 240.0,
		"max_possible_shards": 1200,
	},
}

## Fixed conversion rate from Aether Shards to EGP (placeholder to tune).
const SHARDS_TO_EGP_RATE: float = 1.0

var difficulty: Difficulty = Difficulty.NORMAL
var global_time_remaining: float = 360.0
var total_shards: int = 0
var egp_balance: int = 0
var max_possible_shards: int = 900
var completed_minigames: Array[String] = []
var owned_outfit_pieces: Array[Dictionary] = []
var has_sweets_box: bool = false
var current_zone_label: String = "Cyber Café"


func _ready() -> void:
	reset_run(Difficulty.NORMAL)


## Resets all run state for a fresh playthrough at the chosen difficulty.
func reset_run(chosen_difficulty: Difficulty = Difficulty.NORMAL) -> void:
	difficulty = chosen_difficulty
	var config: Dictionary = DIFFICULTY_CONFIG.get(difficulty, DIFFICULTY_CONFIG[Difficulty.NORMAL])
	global_time_remaining = float(config.get("global_seconds", 360.0))
	max_possible_shards = int(config.get("max_possible_shards", 900))
	total_shards = 0
	egp_balance = 0
	completed_minigames.clear()
	owned_outfit_pieces.clear()
	has_sweets_box = false
	current_zone_label = "Cyber Café"

	difficulty_changed.emit(difficulty)
	clock_updated.emit(global_time_remaining)
	shards_changed.emit(total_shards)
	egp_changed.emit(egp_balance)


## Returns the per-minigame countdown in seconds for the current difficulty.
func get_minigame_duration() -> float:
	var config: Dictionary = DIFFICULTY_CONFIG.get(difficulty, DIFFICULTY_CONFIG[Difficulty.NORMAL])
	return float(config.get("minigame_seconds", 60.0))


## Returns the Shard score multiplier for the current difficulty.
func get_shard_multiplier() -> float:
	var config: Dictionary = DIFFICULTY_CONFIG.get(difficulty, DIFFICULTY_CONFIG[Difficulty.NORMAL])
	return float(config.get("shard_multiplier", 1.5))


## Adds (or subtracts) Aether Shards and converts positive gains to EGP.
func add_shards(amount: int) -> void:
	total_shards = maxi(0, total_shards + amount)
	shards_changed.emit(total_shards)
	if amount > 0:
		var earned_egp: int = int(round(float(amount) * SHARDS_TO_EGP_RATE))
		egp_balance += earned_egp
		egp_changed.emit(egp_balance)


## Marks a minigame ID as completed during this run.
func mark_minigame_completed(minigame_id: String) -> void:
	if not completed_minigames.has(minigame_id):
		completed_minigames.append(minigame_id)


## Returns total Shards as a percentage [0.0..100.0+] of the difficulty maximum.
func get_shard_percentage() -> float:
	if max_possible_shards <= 0:
		return 0.0
	return (float(total_shards) / float(max_possible_shards)) * 100.0


## Computes MoralAxis from total Shards percentage: >=75% Good, 40-74% Neutral, <40% Evil.
func get_moral_axis() -> MoralAxis:
	var pct: float = get_shard_percentage()
	if pct >= 75.0:
		return MoralAxis.GOOD
	if pct >= 40.0:
		return MoralAxis.NEUTRAL
	return MoralAxis.EVIL


## Computes OrderAxis from the majority style of owned outfit pieces.
func get_order_axis() -> OrderAxis:
	if owned_outfit_pieces.is_empty():
		return OrderAxis.NEUTRAL

	var formal_count: int = 0
	var smart_count: int = 0
	var wild_count: int = 0

	for piece: Dictionary in owned_outfit_pieces:
		var style: int = int(piece.get("style", OutfitStyle.SMART_CASUAL))
		match style:
			OutfitStyle.FORMAL:
				formal_count += 1
			OutfitStyle.SMART_CASUAL:
				smart_count += 1
			OutfitStyle.WILD:
				wild_count += 1

	if formal_count > smart_count and formal_count > wild_count:
		return OrderAxis.LAWFUL
	if wild_count > formal_count and wild_count > smart_count:
		return OrderAxis.CHAOTIC
	return OrderAxis.NEUTRAL


## Returns the 3x3 ending key (e.g. "lawful_good") combining OrderAxis and MoralAxis.
func get_ending_key() -> String:
	var order_names: Dictionary[int, String] = {
		OrderAxis.LAWFUL: "lawful",
		OrderAxis.NEUTRAL: "neutral",
		OrderAxis.CHAOTIC: "chaotic",
	}
	var moral_names: Dictionary[int, String] = {
		MoralAxis.GOOD: "good",
		MoralAxis.NEUTRAL: "neutral",
		MoralAxis.EVIL: "evil",
	}
	var order_str: String = order_names.get(get_order_axis(), "neutral")
	var moral_str: String = moral_names.get(get_moral_axis(), "neutral")
	return "%s_%s" % [order_str, moral_str]
