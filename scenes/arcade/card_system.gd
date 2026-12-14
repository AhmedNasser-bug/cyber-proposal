class_name CardSystem
extends RefCounted
## Café Arcade Card Deck, Build Stacker, Card Forge Fusion, and Future Tiny-LLM Seam.
## Supports infinite stat hoarding across 6 upgrade levers with a hard projectile cap.

const CARDS_JSON_PATH: String = "res://data/arcade_cards.json"

## Performance Guardrails (explicitly required by design brief for Godot 4 FPS)
const MAX_MULTISHOT: int = 5
const MAX_ACTIVE_PROJECTILES: int = 48
const MIN_FIRE_COOLDOWN: float = 0.14
const MAX_PIERCE: int = 4

var catalog: Array[Dictionary] = []
var owned_cards: Array[Dictionary] = []
var merges_completed: int = 0
var _generator: CardGeneratorBase = null


class CardGeneratorBase:
	extends RefCounted
	## Abstract interface seam: swap in a local tiny-LLM card provider here later.
	func generate_draft(_wave: int, _count: int, _deck: Array[Dictionary], _build: Dictionary) -> Array[Dictionary]:
		return []

	func generate_merge(card_a: Dictionary, card_b: Dictionary) -> Dictionary:
		var merged_stats: Dictionary = {}
		var sa: Dictionary = card_a.get("stats", {})
		var sb: Dictionary = card_b.get("stats", {})
		for k: Variant in sa.keys():
			merged_stats[str(k)] = float(sa[k]) * 1.45
		for k: Variant in sb.keys():
			var ks: String = str(k)
			var prev: float = float(merged_stats.get(ks, 0.0))
			merged_stats[ks] = prev + float(sb[k]) * 1.45
		# Bonus corrupted kicker on every Forge merge
		merged_stats["egp_mult_add"] = float(merged_stats.get("egp_mult_add", 0.0)) + 0.30

		var name_a: String = str(card_a.get("name", "Card")).split(" ")[0]
		var name_b: String = str(card_b.get("name", "Core")).split(" ")[-1]
		return {
			"id": "corrupted_%s_%s_%d" % [str(card_a.get("id", "a")), str(card_b.get("id", "b")), randi() % 9999],
			"name": "CORRUPTED %s-%s" % [name_a.to_upper(), name_b.to_upper()],
			"category": "CORRUPTED",
			"glyph": "**!",
			"chip": "FUSED x1.45 + 30% EGP",
			"rarity": "CORRUPTED",
			"projectile_budget": bool(card_a.get("projectile_budget", false)) or bool(card_b.get("projectile_budget", false)),
			"stats": merged_stats,
		}


class JsonCardGenerator:
	extends CardGeneratorBase
	func generate_draft(wave: int, count: int, deck: Array[Dictionary], build: Dictionary) -> Array[Dictionary]:
		var pool: Array[Dictionary] = []
		var multishot_capped: bool = int(build.get("multishot", 1)) >= MAX_MULTISHOT
		for card: Dictionary in deck:
			var stats: Dictionary = card.get("stats", {})
			if multishot_capped and stats.has("multishot_add"):
				continue
			pool.append(card.duplicate(true))
		pool.shuffle()

		var chosen: Array[Dictionary] = []
		for i: int in range(mini(count, pool.size())):
			var c: Dictionary = pool[i]
			# Subtle wave power scaling without changing schema
			if wave >= 4 and randf() < 0.35:
				var scaled: Dictionary = c.get("stats", {}).duplicate()
				for k: Variant in scaled.keys():
					scaled[k] = float(scaled[k]) * 1.2
				c["stats"] = scaled
				c["chip"] = str(c.get("chip", "")) + " +"
			chosen.append(c)
		return chosen


func _init() -> void:
	_generator = JsonCardGenerator.new()
	load_catalog()


func set_generator(custom_generator: CardGeneratorBase) -> void:
	if custom_generator != null:
		_generator = custom_generator


func load_catalog() -> void:
	catalog.clear()
	if not FileAccess.file_exists(CARDS_JSON_PATH):
		push_error("CardSystem: missing %s" % CARDS_JSON_PATH)
		return
	var text: String = FileAccess.get_file_as_string(CARDS_JSON_PATH)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		var raw_cards: Variant = (parsed as Dictionary).get("cards", [])
		if raw_cards is Array:
			for item: Variant in raw_cards:
				if item is Dictionary:
					catalog.append((item as Dictionary).duplicate(true))


## Hick's Law: Wave 1 -> 2 choices, Wave 2 -> 3, Wave 3 -> 4, Wave 4+ -> 5 choices.
static func get_draft_choice_count(wave: int) -> int:
	return clampi(1 + wave, 2, 5)


func roll_wave_draft(wave: int, build: Dictionary) -> Array[Dictionary]:
	var count: int = get_draft_choice_count(wave)
	return _generator.generate_draft(wave, count, catalog, build)


func add_card(card: Dictionary) -> void:
	owned_cards.append(card.duplicate(true))


func get_next_merge_cost() -> int:
	return 40 + merges_completed * 25


static func _gs() -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null("GameState")
	return null


func can_forge_merge() -> bool:
	var gs: Node = _gs()
	if gs == null:
		return false
	return owned_cards.size() >= 2 and int(gs.egp_balance) >= get_next_merge_cost()


## Sacrifices permanent Clothes Wallet EGP to merge two owned cards into one Corrupted fusion.
func forge_merge(idx_a: int, idx_b: int) -> Dictionary:
	if idx_a == idx_b or idx_a < 0 or idx_b < 0:
		return {}
	if idx_a >= owned_cards.size() or idx_b >= owned_cards.size():
		return {}
	var gs: Node = _gs()
	if gs == null:
		return {}
	var cost: int = get_next_merge_cost()
	if not bool(gs.burn_clothes_egp(cost)):
		return {}

	var hi: int = maxi(idx_a, idx_b)
	var lo: int = mini(idx_a, idx_b)
	var card_a: Dictionary = owned_cards[lo]
	var card_b: Dictionary = owned_cards[hi]
	owned_cards.remove_at(hi)
	owned_cards.remove_at(lo)

	var fused: Dictionary = _generator.generate_merge(card_a, card_b)
	owned_cards.append(fused)
	merges_completed += 1
	return fused


## Recomputes total build state from all collected cards (infinite stacking + bullet-hell cap).
func compute_build() -> Dictionary:
	var b: Dictionary = {
		"move_speed_mult": 1.0,
		"air_control_bonus": 0.0,
		"jump_mult": 1.0,
		"dash_cooldown_mult": 1.0,
		"max_hp": 100.0,
		"max_shield": 40.0,
		"siphon_bonus": 0.0,
		"pending_heal": 0.0,
		"melee_damage_mult": 1.0,
		"firearm_damage_mult": 1.0,
		"throwable_damage_mult": 1.0,
		"throwable_radius_mult": 1.0,
		"attack_speed_mult": 1.0,
		"knockback_mult": 1.0,
		"multishot": 1,
		"firearm_pierce": 1,
		"orbit_blades": 0,
		"wall_lightning_level": 0,
		"burn_trail_level": 0,
		"aura_pulse_level": 0,
		"orb_slots": 6,
		"magnet_radius": 105.0,
		"bank_bonus_mult": 1.0,
		"tower_damage_mult": 1.0,
		"tower_spawn_slow": 0.0,
		"tower_jackpot_orbs": 0,
		"gravity_mult": 1.0,
		"jump_pad_boost": 1.0,
		"crystal_zone_chance": 0.25,
		"egp_mult_bonus": 0.0,
		"streak_bonus_add": 0.0,
		"orb_value_mult": 1.0,
		"fire_cooldown": 0.28,
		"active_projectile_cap": MAX_ACTIVE_PROJECTILES,
	}

	var heal_total: float = 0.0
	for card: Dictionary in owned_cards:
		var s: Dictionary = card.get("stats", {})
		b["move_speed_mult"] = float(b["move_speed_mult"]) + float(s.get("move_speed_mult", 0.0))
		b["air_control_bonus"] = float(b["air_control_bonus"]) + float(s.get("air_control_bonus", 0.0))
		b["jump_mult"] = float(b["jump_mult"]) + float(s.get("jump_mult", 0.0))
		b["dash_cooldown_mult"] = maxf(0.35, float(b["dash_cooldown_mult"]) + float(s.get("dash_cooldown_mult", 0.0)))
		b["max_hp"] = float(b["max_hp"]) + float(s.get("max_hp_add", 0.0))
		b["max_shield"] = float(b["max_shield"]) + float(s.get("shield_add", 0.0))
		b["siphon_bonus"] = float(b["siphon_bonus"]) + float(s.get("siphon_add", 0.0))
		heal_total += float(s.get("heal_add", 0.0))
		b["melee_damage_mult"] = float(b["melee_damage_mult"]) + float(s.get("melee_damage_mult", 0.0))
		b["firearm_damage_mult"] = float(b["firearm_damage_mult"]) + float(s.get("firearm_damage_mult", 0.0))
		b["throwable_damage_mult"] = float(b["throwable_damage_mult"]) + float(s.get("throwable_damage_mult", 0.0))
		b["throwable_radius_mult"] = float(b["throwable_radius_mult"]) + float(s.get("throwable_radius_mult", 0.0))
		b["attack_speed_mult"] = float(b["attack_speed_mult"]) + float(s.get("attack_speed_mult", 0.0))
		b["knockback_mult"] = float(b["knockback_mult"]) + float(s.get("knockback_mult", 0.0))
		b["multishot"] = mini(MAX_MULTISHOT, int(b["multishot"]) + int(round(float(s.get("multishot_add", 0.0)))))
		b["firearm_pierce"] = mini(MAX_PIERCE, int(b["firearm_pierce"]) + int(round(float(s.get("firearm_pierce_add", 0.0)))))
		b["orbit_blades"] = int(b["orbit_blades"]) + int(round(float(s.get("orbit_blades_add", 0.0))))
		b["wall_lightning_level"] = int(b["wall_lightning_level"]) + int(round(float(s.get("wall_lightning_level", 0.0))))
		b["burn_trail_level"] = int(b["burn_trail_level"]) + int(round(float(s.get("burn_trail_level", 0.0))))
		b["aura_pulse_level"] = int(b["aura_pulse_level"]) + int(round(float(s.get("aura_pulse_level", 0.0))))
		b["orb_slots"] = int(b["orb_slots"]) + int(round(float(s.get("orb_slots_add", 0.0))))
		b["magnet_radius"] = float(b["magnet_radius"]) + float(s.get("magnet_radius_add", 0.0))
		b["bank_bonus_mult"] = float(b["bank_bonus_mult"]) + float(s.get("bank_bonus_mult", 0.0))
		b["tower_damage_mult"] = float(b["tower_damage_mult"]) + float(s.get("tower_damage_mult", 0.0))
		b["tower_spawn_slow"] = minf(0.65, float(b["tower_spawn_slow"]) + float(s.get("tower_spawn_slow", 0.0)))
		b["tower_jackpot_orbs"] = int(b["tower_jackpot_orbs"]) + int(round(float(s.get("tower_jackpot_orbs", 0.0))))
		b["gravity_mult"] = maxf(0.55, float(b["gravity_mult"]) + float(s.get("gravity_mult", 0.0)))
		b["jump_pad_boost"] = float(b["jump_pad_boost"]) + float(s.get("jump_pad_boost", 0.0))
		b["crystal_zone_chance"] = minf(0.75, float(b["crystal_zone_chance"]) + float(s.get("crystal_zone_chance", 0.0)))
		b["egp_mult_bonus"] = float(b["egp_mult_bonus"]) + float(s.get("egp_mult_bonus", float(s.get("egp_mult_add", 0.0))))
		b["streak_bonus_add"] = float(b["streak_bonus_add"]) + float(s.get("streak_bonus_add", 0.0))
		b["orb_value_mult"] = float(b["orb_value_mult"]) + float(s.get("orb_value_mult", 0.0))

	b["pending_heal"] = heal_total
	# Hard-cap firearm cadence so bullet-hell never stalls Godot frame time
	var atk_spd: float = float(b["attack_speed_mult"])
	b["fire_cooldown"] = maxf(MIN_FIRE_COOLDOWN, 0.28 / maxf(0.5, atk_spd))
	return b
