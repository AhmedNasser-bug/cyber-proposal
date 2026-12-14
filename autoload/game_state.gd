extends Node
## Global run state singleton for Cyber Proposal: 3D Cairo Overworld & The Café Arcade.
## Tracks 4 difficulty modes (Easy/Medium/Hard/Cozy), proposal clock, Voluntary Overtime rage tiers,
## unified Clothes Wallet EGP, Forge merge burns, outfit pieces, and 3x3 alignment.

signal global_deadline_reached
signal overtime_tier_changed(new_tier: LateTier)
signal egp_earned_changed(new_total: int)
signal egp_changed(new_balance: int)
signal difficulty_changed(new_difficulty: Difficulty)
signal clock_updated(seconds_remaining: float)
signal outfit_changed

enum Difficulty {
	EASY,
	MEDIUM,
	HARD,
	COZY,
}

enum LateTier {
	ON_TIME,
	FASHIONABLY_LATE,
	BABA_FUMING,
	STOOD_UP,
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
	Difficulty.EASY: {
		"label": "Easy — Give me a few hours",
		"reply": "Give me a few hours, I'm on my way later.",
		"arrival_time": "9 PM",
		"global_seconds": 420.0,
		"egp_multiplier": 1.0,
		"enemy_aggro": 0.85,
		"tower_rate_mult": 0.85,
		"hint_cooldown": 8.0,
		"max_possible_egp": 900,
		"has_clock": true,
	},
	Difficulty.MEDIUM: {
		"label": "Medium — This afternoon",
		"reply": "I'll be there this afternoon.",
		"arrival_time": "7 PM",
		"global_seconds": 270.0,
		"egp_multiplier": 1.5,
		"enemy_aggro": 1.0,
		"tower_rate_mult": 1.0,
		"hint_cooldown": 12.0,
		"max_possible_egp": 1200,
		"has_clock": true,
	},
	Difficulty.HARD: {
		"label": "Hard — Leaving right now!",
		"reply": "I'm leaving the house right now.",
		"arrival_time": "5 PM",
		"global_seconds": 165.0,
		"egp_multiplier": 2.2,
		"enemy_aggro": 1.25,
		"tower_rate_mult": 1.25,
		"hint_cooldown": 16.0,
		"max_possible_egp": 1500,
		"has_clock": true,
	},
	Difficulty.COZY: {
		"label": "Cozy — Raincheck Today (Endless)",
		"reply": "Actually... let's raincheck today.",
		"arrival_time": "Endless",
		"global_seconds": 0.0,
		"egp_multiplier": 1.0,
		"enemy_aggro": 0.9,
		"tower_rate_mult": 0.95,
		"hint_cooldown": 6.0,
		"max_possible_egp": 999999,
		"has_clock": false,
	},
}

const SWEETS_BOX_PRICE: int = 60

const OUTFIT_CATALOG: Array[Dictionary] = [
	{
		"id": "formal_suit",
		"name": "Tailored Navy Suit",
		"slot": "top",
		"style": OutfitStyle.FORMAL,
		"price_egp": 190,
		"color": Color("1e3a8a"),
	},
	{
		"id": "formal_tie",
		"name": "Silk Burgundy Tie",
		"slot": "acc",
		"style": OutfitStyle.FORMAL,
		"price_egp": 110,
		"color": Color("9f1239"),
	},
	{
		"id": "formal_shoes",
		"name": "Polished Oxfords",
		"slot": "shoes",
		"style": OutfitStyle.FORMAL,
		"price_egp": 140,
		"color": Color("451a03"),
	},
	{
		"id": "casual_blazer",
		"name": "Linen Smart Blazer",
		"slot": "top",
		"style": OutfitStyle.SMART_CASUAL,
		"price_egp": 95,
		"color": Color("0f766e"),
	},
	{
		"id": "casual_jeans",
		"name": "Clean Dark Jeans",
		"slot": "bottom",
		"style": OutfitStyle.SMART_CASUAL,
		"price_egp": 80,
		"color": Color("1d4ed8"),
	},
	{
		"id": "casual_sneakers",
		"name": "Crisp White Sneakers",
		"slot": "shoes",
		"style": OutfitStyle.SMART_CASUAL,
		"price_egp": 75,
		"color": Color("e2e8f0"),
	},
	{
		"id": "wild_jersey",
		"name": "Ahly / Cyber Jersey",
		"slot": "top",
		"style": OutfitStyle.WILD,
		"price_egp": 35,
		"color": Color("dc2626"),
	},
	{
		"id": "wild_shorts",
		"name": "Cargo Beach Shorts",
		"slot": "bottom",
		"style": OutfitStyle.WILD,
		"price_egp": 30,
		"color": Color("ca8a04"),
	},
	{
		"id": "wild_shibshib",
		"name": "Plastic Shibshib",
		"slot": "shoes",
		"style": OutfitStyle.WILD,
		"price_egp": 25,
		"color": Color("f97316"),
	},
]

const ENDINGS_SAVE_PATH: String = "user://endings.cfg"

const ENDING_ALBUM_META: Array[Dictionary] = [
	{
		"key": "lawful_good",
		"short": "LG",
		"order_label": "Lawful (Formal)",
		"moral_label": "Good",
		"title": "THE GOLDEN GROOM",
		"hint": "Wear Formal attire & earn >=70% EGP (reach Wave 2+).",
	},
	{
		"key": "lawful_neutral",
		"short": "LN",
		"order_label": "Lawful (Formal)",
		"moral_label": "Neutral",
		"title": "POLISHED & EARNEST",
		"hint": "Wear Formal attire & earn 35%-69% EGP (or Cozy mode).",
	},
	{
		"key": "lawful_evil",
		"short": "LE",
		"order_label": "Lawful (Formal)",
		"moral_label": "Evil",
		"title": "EMPTY-WALLET TAILORING",
		"hint": "Wear Formal attire with <35% EGP earned.",
	},
	{
		"key": "neutral_good",
		"short": "NG",
		"order_label": "Neutral (Smart Casual)",
		"moral_label": "Good",
		"title": "WARM & AUTHENTIC",
		"hint": "Wear Smart Casual attire & earn >=70% EGP (Wave 2+).",
	},
	{
		"key": "neutral_neutral",
		"short": "NN",
		"order_label": "Neutral (Smart Casual)",
		"moral_label": "Neutral",
		"title": "THE HONEST EFFORT",
		"hint": "Wear Smart Casual attire & earn 35%-69% EGP.",
	},
	{
		"key": "neutral_evil",
		"short": "NE",
		"order_label": "Neutral (Smart Casual)",
		"moral_label": "Evil",
		"title": "HALF-BROKE & FLAKY",
		"hint": "Wear Smart Casual (or bare) with <35% EGP & unspent wallet.",
	},
	{
		"key": "chaotic_good",
		"short": "CG",
		"order_label": "Chaotic (Wild)",
		"moral_label": "Good",
		"title": "THE LEGEND IN FLIP-FLOPS",
		"hint": "Wear Wild gear (jersey/shorts/shibshib) & earn >=70% EGP (Wave 2+).",
	},
	{
		"key": "chaotic_neutral",
		"short": "CN",
		"order_label": "Chaotic (Wild)",
		"moral_label": "Neutral",
		"title": "BOLDLY UNDERDRESSED",
		"hint": "Wear Wild attire & earn 35%-69% EGP.",
	},
	{
		"key": "chaotic_evil",
		"short": "CE",
		"order_label": "Chaotic (Wild)",
		"moral_label": "Evil",
		"title": "SALON CATASTROPHE",
		"hint": "Wear Wild attire (or show up broke with 0 clothes) & <35% EGP.",
	},
]

var difficulty: Difficulty = Difficulty.MEDIUM
var global_time_remaining: float = 270.0
var overtime_seconds: float = 0.0
var late_tier: LateTier = LateTier.ON_TIME
var total_egp_earned: int = 0
var egp_balance: int = 0
var egp_burned_on_merges: int = 0
var max_possible_egp: int = 1200
var best_wave_reached: int = 0
var bosses_defeated: int = 0
var arcade_runs_played: int = 0
var return_to_cabinet_spawn: bool = false

var owned_outfit_pieces: Array[Dictionary] = []
var equipped_slots: Dictionary[String, String] = {}
var _explicit_equip_touched: bool = false
var has_sweets_box: bool = false
var current_zone_label: String = "Cairo Dusk Street"
var street_intro_seen: bool = false
var shop_intro_seen: bool = false
var arrived_late: bool = false
var _deadline_fired: bool = false
var shown_farah_chats: Array[String] = []
var unlocked_endings: Array[String] = []


func _ready() -> void:
	_load_unlocked_endings()
	reset_run(Difficulty.MEDIUM)


## Resets all run state for a fresh playthrough at the chosen difficulty.
func reset_run(chosen_difficulty: Difficulty = Difficulty.MEDIUM) -> void:
	difficulty = chosen_difficulty
	var config: Dictionary = DIFFICULTY_CONFIG.get(difficulty, DIFFICULTY_CONFIG[Difficulty.MEDIUM])
	global_time_remaining = float(config.get("global_seconds", 270.0))
	max_possible_egp = int(config.get("max_possible_egp", 1200))
	overtime_seconds = 0.0
	late_tier = LateTier.ON_TIME
	total_egp_earned = 0
	egp_balance = 0
	egp_burned_on_merges = 0
	best_wave_reached = 0
	bosses_defeated = 0
	arcade_runs_played = 0
	return_to_cabinet_spawn = false
	owned_outfit_pieces.clear()
	equipped_slots.clear()
	_explicit_equip_touched = false
	has_sweets_box = false
	street_intro_seen = false
	shop_intro_seen = false
	arrived_late = false
	_deadline_fired = false
	shown_farah_chats.clear()
	current_zone_label = "Cozy Raincheck · Endless" if is_cozy_mode() else "Cairo Dusk Street"

	difficulty_changed.emit(difficulty)
	clock_updated.emit(global_time_remaining)
	egp_earned_changed.emit(total_egp_earned)
	egp_changed.emit(egp_balance)
	outfit_changed.emit()


func restart_current_run() -> void:
	reset_run(difficulty)


func get_difficulty_short_label() -> String:
	match difficulty:
		Difficulty.EASY:
			return "EASY"
		Difficulty.MEDIUM:
			return "MEDIUM"
		Difficulty.HARD:
			return "HARD"
		Difficulty.COZY:
			return "COZY"
		_:
			return "MEDIUM"


func is_cozy_mode() -> bool:
	return difficulty == Difficulty.COZY


func has_clock() -> bool:
	var config: Dictionary = DIFFICULTY_CONFIG.get(difficulty, DIFFICULTY_CONFIG[Difficulty.MEDIUM])
	return bool(config.get("has_clock", true))


## Advances proposal countdown or Voluntary Overtime when the clock passes 00:00.
func tick_global_clock(delta: float) -> void:
	if not has_clock() or delta <= 0.0:
		return
	if global_time_remaining > 0.0:
		var overflow: float = maxf(0.0, delta - global_time_remaining)
		global_time_remaining = maxf(0.0, global_time_remaining - delta)
		clock_updated.emit(global_time_remaining)
		if global_time_remaining <= 0.0:
			if not _deadline_fired:
				_deadline_fired = true
				arrived_late = true
				global_deadline_reached.emit()
			if overflow > 0.0:
				_advance_overtime(overflow)
			else:
				_update_late_tier(LateTier.FASHIONABLY_LATE)
	else:
		_advance_overtime(delta)


func _advance_overtime(delta: float) -> void:
	overtime_seconds += delta
	arrived_late = true
	clock_updated.emit(-overtime_seconds)
	var next_tier: LateTier = LateTier.FASHIONABLY_LATE
	if overtime_seconds >= 75.0:
		next_tier = LateTier.STOOD_UP
	elif overtime_seconds >= 35.0:
		next_tier = LateTier.BABA_FUMING
	_update_late_tier(next_tier)


func _update_late_tier(next_tier: LateTier) -> void:
	if int(next_tier) > int(late_tier):
		late_tier = next_tier
		overtime_tier_changed.emit(late_tier)


func get_late_tier_label() -> String:
	match late_tier:
		LateTier.FASHIONABLY_LATE:
			return "FASHIONABLY LATE"
		LateTier.BABA_FUMING:
			return "BABA IS FUMING!"
		LateTier.STOOD_UP:
			return "STOOD THEM UP!!"
		_:
			return "ON TIME"


func get_overtime_display() -> String:
	var sec_int: int = int(ceil(overtime_seconds))
	var mins: int = sec_int / 60
	var secs: int = sec_int % 60
	return "+%02d:%02d LATE" % [mins, secs]


func get_egp_multiplier() -> float:
	var config: Dictionary = DIFFICULTY_CONFIG.get(difficulty, DIFFICULTY_CONFIG[Difficulty.MEDIUM])
	return float(config.get("egp_multiplier", 1.5))


func get_enemy_aggro_mult() -> float:
	var config: Dictionary = DIFFICULTY_CONFIG.get(difficulty, DIFFICULTY_CONFIG[Difficulty.MEDIUM])
	return float(config.get("enemy_aggro", 1.0))


func get_tower_rate_mult() -> float:
	var config: Dictionary = DIFFICULTY_CONFIG.get(difficulty, DIFFICULTY_CONFIG[Difficulty.MEDIUM])
	return float(config.get("tower_rate_mult", 1.0))


func get_hint_cooldown() -> float:
	var config: Dictionary = DIFFICULTY_CONFIG.get(difficulty, DIFFICULTY_CONFIG[Difficulty.MEDIUM])
	return float(config.get("hint_cooldown", 12.0))


## Adds Egyptian Pounds to both lifetime score and spendable Clothes Wallet.
func add_egp(amount: int) -> void:
	total_egp_earned = maxi(0, total_egp_earned + amount)
	egp_balance = maxi(0, egp_balance + amount)
	egp_earned_changed.emit(total_egp_earned)
	egp_changed.emit(egp_balance)


## Banks an Arcade Cash-Out Run Pot straight into lifetime score and Clothes Wallet.
func deposit_arcade_pot(egp_amount: int) -> int:
	var banked: int = maxi(0, egp_amount)
	if banked > 0:
		add_egp(banked)
	return banked


## Sacrifices spendable Clothes Wallet EGP to power a Card Forge fusion.
func burn_clothes_egp(amount: int) -> bool:
	if amount < 0 or egp_balance < amount:
		return false
	egp_balance -= amount
	egp_burned_on_merges += amount
	egp_changed.emit(egp_balance)
	return true


func spend_egp(amount: int) -> bool:
	if amount < 0 or egp_balance < amount:
		return false
	egp_balance -= amount
	egp_changed.emit(egp_balance)
	return true


func record_arcade_progress(wave_num: int, bosses_cleared_in_run: int) -> void:
	arcade_runs_played += 1
	best_wave_reached = maxi(best_wave_reached, wave_num)
	bosses_defeated += maxi(0, bosses_cleared_in_run)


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
	var slot_name: String = str(item.get("slot", "top"))
	equipped_slots[slot_name] = piece_id
	_explicit_equip_touched = true
	outfit_changed.emit()
	return true


func is_piece_equipped(piece_id: String) -> bool:
	for slot_key: String in equipped_slots.keys():
		if equipped_slots.get(slot_key, "") == piece_id:
			return true
	return false


func toggle_equip_piece(piece_id: String) -> bool:
	if not has_outfit_piece(piece_id):
		return false
	var item: Dictionary = get_catalog_item(piece_id)
	if item.is_empty():
		return false
	var slot_name: String = str(item.get("slot", "top"))
	_explicit_equip_touched = true
	if equipped_slots.get(slot_name, "") == piece_id:
		equipped_slots.erase(slot_name)
	else:
		equipped_slots[slot_name] = piece_id
	outfit_changed.emit()
	return true


func get_equipped_pieces() -> Array[Dictionary]:
	if not _explicit_equip_touched and equipped_slots.is_empty():
		return owned_outfit_pieces.duplicate()
	var result: Array[Dictionary] = []
	for slot_key: String in equipped_slots.keys():
		var pid: String = equipped_slots.get(slot_key, "")
		if not pid.is_empty():
			var item: Dictionary = get_catalog_item(pid)
			if not item.is_empty():
				result.append(item)
	return result


func buy_sweets_box() -> bool:
	if has_sweets_box:
		return false
	if not spend_egp(SWEETS_BOX_PRICE):
		return false
	has_sweets_box = true
	outfit_changed.emit()
	return true


func refund_outfit_piece(piece_id: String) -> bool:
	var remove_idx: int = -1
	var price: int = 0
	var slot_name: String = ""
	for i: int in range(owned_outfit_pieces.size()):
		if str(owned_outfit_pieces[i].get("id", "")) == piece_id:
			remove_idx = i
			price = int(owned_outfit_pieces[i].get("price_egp", 0))
			slot_name = str(owned_outfit_pieces[i].get("slot", "top"))
			break
	if remove_idx < 0:
		return false
	owned_outfit_pieces.remove_at(remove_idx)
	if equipped_slots.get(slot_name, "") == piece_id:
		equipped_slots.erase(slot_name)
	egp_balance += price
	egp_changed.emit(egp_balance)
	outfit_changed.emit()
	return true


func refund_sweets_box() -> bool:
	if not has_sweets_box:
		return false
	has_sweets_box = false
	egp_balance += SWEETS_BOX_PRICE
	egp_changed.emit(egp_balance)
	outfit_changed.emit()
	return true


func get_egp_percentage() -> float:
	if is_cozy_mode() or max_possible_egp <= 0:
		return 100.0
	return (float(total_egp_earned) / float(max_possible_egp)) * 100.0


func get_moral_axis() -> MoralAxis:
	if is_cozy_mode():
		return MoralAxis.NEUTRAL
	var pct: float = get_egp_percentage()
	if pct >= 70.0 and best_wave_reached >= 2:
		return MoralAxis.GOOD
	if pct >= 35.0:
		return MoralAxis.NEUTRAL
	return MoralAxis.EVIL


func get_dominant_style() -> OutfitStyle:
	var active_pieces: Array[Dictionary] = get_equipped_pieces()
	if active_pieces.is_empty():
		return OutfitStyle.SMART_CASUAL

	var formal_count: int = 0
	var smart_count: int = 0
	var wild_count: int = 0

	for piece: Dictionary in active_pieces:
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


func record_ending_unlocked(ending_key: String) -> void:
	if ending_key.is_empty():
		return
	if not unlocked_endings.has(ending_key):
		unlocked_endings.append(ending_key)
		var cfg := ConfigFile.new()
		cfg.set_value("endings", "unlocked", unlocked_endings)
		cfg.save(ENDINGS_SAVE_PATH)


func get_unlocked_ending_count() -> int:
	return unlocked_endings.size()


func reset_unlocked_endings() -> void:
	unlocked_endings.clear()
	var cfg := ConfigFile.new()
	cfg.set_value("endings", "unlocked", unlocked_endings)
	cfg.save(ENDINGS_SAVE_PATH)


func _load_unlocked_endings() -> void:
	unlocked_endings.clear()
	var cfg := ConfigFile.new()
	if cfg.load(ENDINGS_SAVE_PATH) == OK:
		var saved: Variant = cfg.get_value("endings", "unlocked", [])
		if saved is Array:
			for item: Variant in saved:
				var s: String = str(item)
				if not s.is_empty() and not unlocked_endings.has(s):
					unlocked_endings.append(s)
