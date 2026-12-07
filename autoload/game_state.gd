extends Node
## Global run state singleton for Cyber Proposal.
## Tracks difficulty parameters, global clock, Aether Shards, EGP balance,
## completed minigames, purchased outfit pieces, and 3x3 alignment axes.

signal shards_changed(new_total: int)
signal egp_changed(new_balance: int)
signal difficulty_changed(new_difficulty: Difficulty)
signal clock_updated(seconds_remaining: float)
signal outfit_changed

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

const DIFFICULTY_CONFIG: Dictionary = {
	Difficulty.RELAXED: {
		"label": "9 PM — Relaxed",
		"arrival_time": "9 PM",
		"minigame_seconds": 90.0,
		"shard_multiplier": 1.0,
		"hint_cooldown": 8.0,
		"global_seconds": 540.0,
		"max_possible_shards": 600,
	},
	Difficulty.NORMAL: {
		"label": "7 PM — Normal",
		"arrival_time": "7 PM",
		"minigame_seconds": 60.0,
		"shard_multiplier": 1.5,
		"hint_cooldown": 12.0,
		"global_seconds": 360.0,
		"max_possible_shards": 900,
	},
	Difficulty.RUSH: {
		"label": "5 PM — Rush",
		"arrival_time": "5 PM",
		"minigame_seconds": 40.0,
		"shard_multiplier": 2.0,
		"hint_cooldown": 18.0,
		"global_seconds": 240.0,
		"max_possible_shards": 1200,
	},
}

const SHARDS_TO_EGP_RATE: float = 1.0
const SWEETS_BOX_PRICE: int = 60

const OUTFIT_CATALOG: Array[Dictionary] = [
	{
		"id": "formal_suit",
		"name": "Tailored Navy Suit",
		"slot": "top",
		"style": OutfitStyle.FORMAL,
		"price_egp": 210,
		"color": Color("1e3a8a"),
	},
	{
		"id": "formal_tie",
		"name": "Silk Burgundy Tie",
		"slot": "acc",
		"style": OutfitStyle.FORMAL,
		"price_egp": 140,
		"color": Color("9f1239"),
	},
	{
		"id": "formal_shoes",
		"name": "Polished Oxfords",
		"slot": "shoes",
		"style": OutfitStyle.FORMAL,
		"price_egp": 170,
		"color": Color("451a03"),
	},
	{
		"id": "casual_blazer",
		"name": "Linen Smart Blazer",
		"slot": "top",
		"style": OutfitStyle.SMART_CASUAL,
		"price_egp": 110,
		"color": Color("0f766e"),
	},
	{
		"id": "casual_jeans",
		"name": "Clean Dark Jeans",
		"slot": "bottom",
		"style": OutfitStyle.SMART_CASUAL,
		"price_egp": 95,
		"color": Color("1d4ed8"),
	},
	{
		"id": "casual_sneakers",
		"name": "Crisp White Sneakers",
		"slot": "shoes",
		"style": OutfitStyle.SMART_CASUAL,
		"price_egp": 90,
		"color": Color("e2e8f0"),
	},
	{
		"id": "wild_jersey",
		"name": "Ahly / Cyber Jersey",
		"slot": "top",
		"style": OutfitStyle.WILD,
		"price_egp": 40,
		"color": Color("dc2626"),
	},
	{
		"id": "wild_shorts",
		"name": "Cargo Beach Shorts",
		"slot": "bottom",
		"style": OutfitStyle.WILD,
		"price_egp": 35,
		"color": Color("ca8a04"),
	},
	{
		"id": "wild_shibshib",
		"name": "Plastic Shibshib",
		"slot": "shoes",
		"style": OutfitStyle.WILD,
		"price_egp": 30,
		"color": Color("f97316"),
	},
]

var difficulty: Difficulty = Difficulty.NORMAL
var global_time_remaining: float = 360.0
var total_shards: int = 0
var egp_balance: int = 0
var max_possible_shards: int = 900
var completed_minigames: Array[String] = []
var minigame_scores: Dictionary[String, int] = {}
var owned_outfit_pieces: Array[Dictionary] = []
var has_sweets_box: bool = false
var current_zone_label: String = "Cairo Dusk"
var hub_intro_seen: bool = false
var shop_intro_seen: bool = false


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
	minigame_scores.clear()
	owned_outfit_pieces.clear()
	has_sweets_box = false
	hub_intro_seen = false
	shop_intro_seen = false
	current_zone_label = "Cyber Café"

	difficulty_changed.emit(difficulty)
	clock_updated.emit(global_time_remaining)
	shards_changed.emit(total_shards)
	egp_changed.emit(egp_balance)
	outfit_changed.emit()


## Decrements the global proposal deadline clock during active gameplay.
func tick_global_clock(delta: float) -> void:
	if global_time_remaining <= 0.0:
		return
	global_time_remaining = maxf(0.0, global_time_remaining - delta)
	clock_updated.emit(global_time_remaining)


func get_minigame_duration() -> float:
	var config: Dictionary = DIFFICULTY_CONFIG.get(difficulty, DIFFICULTY_CONFIG[Difficulty.NORMAL])
	return float(config.get("minigame_seconds", 60.0))


func get_shard_multiplier() -> float:
	var config: Dictionary = DIFFICULTY_CONFIG.get(difficulty, DIFFICULTY_CONFIG[Difficulty.NORMAL])
	return float(config.get("shard_multiplier", 1.5))


func get_hint_cooldown() -> float:
	var config: Dictionary = DIFFICULTY_CONFIG.get(difficulty, DIFFICULTY_CONFIG[Difficulty.NORMAL])
	return float(config.get("hint_cooldown", 12.0))


## Adds (or subtracts) Aether Shards and converts positive gains to EGP.
func add_shards(amount: int) -> void:
	total_shards = maxi(0, total_shards + amount)
	shards_changed.emit(total_shards)
	if amount > 0:
		var earned_egp: int = int(round(float(amount) * SHARDS_TO_EGP_RATE))
		egp_balance += earned_egp
		egp_changed.emit(egp_balance)


func record_minigame_score(minigame_id: String, gig_shards: int) -> void:
	var prev: int = minigame_scores.get(minigame_id, 0)
	minigame_scores[minigame_id] = maxi(prev, gig_shards)


func mark_minigame_completed(minigame_id: String) -> void:
	if not completed_minigames.has(minigame_id):
		completed_minigames.append(minigame_id)


func spend_egp(amount: int) -> bool:
	if amount < 0 or egp_balance < amount:
		return false
	egp_balance -= amount
	egp_changed.emit(egp_balance)
	return true


func has_outfit_piece(piece_id: String) -> bool:
	for piece: Dictionary in owned_outfit_pieces:
		if str(piece.get("id", "")) == piece_id:
			return true
	return false


func get_catalog_item(piece_id: String) -> Dictionary:
	for item: Dictionary in OUTFIT_CATALOG:
		if str(item.get("id", "")) == piece_id:
			return item
	return {}


func buy_outfit_piece(piece_id: String) -> bool:
	if has_outfit_piece(piece_id):
		return false
	var item: Dictionary = get_catalog_item(piece_id)
	if item.is_empty():
		return false
	var price: int = int(item.get("price_egp", 0))
	if not spend_egp(price):
		return false
	owned_outfit_pieces.append(item.duplicate())
	outfit_changed.emit()
	return true


func buy_sweets_box() -> bool:
	if has_sweets_box:
		return false
	if not spend_egp(SWEETS_BOX_PRICE):
		return false
	has_sweets_box = true
	outfit_changed.emit()
	return true


func get_shard_percentage() -> float:
	if max_possible_shards <= 0:
		return 0.0
	return (float(total_shards) / float(max_possible_shards)) * 100.0


func get_moral_axis() -> MoralAxis:
	var pct: float = get_shard_percentage()
	if pct >= 75.0:
		return MoralAxis.GOOD
	if pct >= 40.0:
		return MoralAxis.NEUTRAL
	return MoralAxis.EVIL


func get_dominant_style() -> OutfitStyle:
	if owned_outfit_pieces.is_empty():
		return OutfitStyle.SMART_CASUAL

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
		return OutfitStyle.FORMAL
	if wild_count > formal_count and wild_count > smart_count:
		return OutfitStyle.WILD
	return OutfitStyle.SMART_CASUAL


func get_order_axis() -> OrderAxis:
	if owned_outfit_pieces.is_empty():
		return OrderAxis.CHAOTIC if egp_balance <= 0 else OrderAxis.NEUTRAL

	match get_dominant_style():
		OutfitStyle.FORMAL:
			return OrderAxis.LAWFUL
		OutfitStyle.WILD:
			return OrderAxis.CHAOTIC
		_:
			return OrderAxis.NEUTRAL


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
