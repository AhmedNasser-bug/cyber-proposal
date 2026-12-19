class_name CardSystem
extends RefCounted
## Café Arcade Card Deck, Multiplicative Incremental Stat/Gun Progression, Card Forge, and Tiny-LLM Seam.
## Separates multiplicative stat scaling from card additions, converts cap overflows into raw power,
## and enforces hard projectile caps to preserve Godot 4 60 FPS frame budgets.

const CARDS_JSON_PATH: String = "res://data/arcade_cards.json"

## Performance Guardrails (protect Godot 4 FPS even on endless runs)
const MAX_MULTISHOT: int = 4
const MAX_ACTIVE_PROJECTILES: int = 32
const MIN_FIRE_COOLDOWN: float = 0.18
const MAX_PIERCE: int = 3
const MAX_RICOCHET: int = 2
const MAX_ORBIT_BLADES: int = 4
const MAX_GUN_TIER: int = 5

const GUN_TIER_NAMES: Array[String] = [
	"SIDEARM Mk1",
	"TWIN SMG Mk2",
	"RAIL CARBINE Mk3",
	"RICOCHET REPEATER Mk4",
	"HYPER CANNON Mk5",
]

var catalog: Array[Dictionary] = []
var owned_cards: Array[Dictionary] = []
var merges_completed: int = 0
var stat_upgrades: Dictionary[String, int] = {
	"punch": 0,
	"gun": 0,
	"agility": 0,
	"vitality": 0,
}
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
			merged_stats[str(k)] = float(sa[k]) * 1.35
		for k: Variant in sb.keys():
			var ks: String = str(k)
			var prev: float = float(merged_stats.get(ks, 0.0))
			merged_stats[ks] = prev + float(sb[k]) * 1.35
		merged_stats["egp_mult_add"] = float(merged_stats.get("egp_mult_add", 0.0)) + 0.25

		var twist_explode: bool = randf() < 0.5
		if twist_explode:
			merged_stats["corrupted_explode_ko"] = 1.0
		else:
			merged_stats["corrupted_vamp"] = 1.0
		var twist_tag: String = "KO BLAST" if twist_explode else "CRIT VAMP"

		var name_a: String = str(card_a.get("name", "Card")).split(" ")[0]
		var name_b: String = str(card_b.get("name", "Core")).split(" ")[-1]
		return {
			"id": "corrupted_%s_%s_%d" % [str(card_a.get("id", "a")), str(card_b.get("id", "b")), randi() % 9999],
			"name": "FUSED %s + %s" % [name_a.to_upper(), name_b.to_upper()],
			"icon": "fused_blast" if twist_explode else "fused_vamp",
			"category": "CORRUPTED",
			"glyph": "**!",
			"chip": "FUSED x1.35 · %s" % twist_tag,
			"rarity": "CORRUPTED",
			"projectile_budget": bool(card_a.get("projectile_budget", false)) or bool(card_b.get("projectile_budget", false)),
			"stats": merged_stats,
		}


class JsonCardGenerator:
	extends CardGeneratorBase
	func generate_draft(wave: int, count: int, deck: Array[Dictionary], build: Dictionary) -> Array[Dictionary]:
		var pool: Array[Dictionary] = []
		var multishot_capped: bool = int(build.get("multishot", 1)) >= MAX_MULTISHOT
		var pierce_capped: bool = int(build.get("firearm_pierce", 1)) >= MAX_PIERCE
		var ricochet_capped: bool = int(build.get("firearm_ricochet", 0)) >= MAX_RICOCHET
		var tier_capped: bool = int(build.get("gun_tier", 1)) >= MAX_GUN_TIER
		for card: Dictionary in deck:
			var stats: Dictionary = card.get("stats", {})
			if multishot_capped and stats.has("multishot_add") and stats.size() <= 1:
				continue
			if pierce_capped and stats.has("firearm_pierce_add") and not stats.has("firearm_damage_mult"):
				continue
			if ricochet_capped and stats.has("firearm_ricochet_add") and not stats.has("firearm_damage_mult"):
				continue
			if tier_capped and stats.has("gun_tier_add") and not stats.has("firearm_damage_mult"):
				continue
			pool.append(card.duplicate(true))
		pool.shuffle()

		var chosen: Array[Dictionary] = []
		for i: int in range(mini(count, pool.size())):
			var c: Dictionary = pool[i]
			if wave >= 3 and randf() < 0.45:
				var scaled: Dictionary = c.get("stats", {}).duplicate()
				for k: Variant in scaled.keys():
					scaled[k] = float(scaled[k]) * (1.18 + float(wave) * 0.03)
				c["stats"] = scaled
				c["chip"] = str(c.get("chip", "")) + " ★"
			chosen.append(c)
		return chosen


func _init() -> void:
	_generator = JsonCardGenerator.new()
	load_catalog()


func set_generator(custom_generator: CardGeneratorBase) -> void:
	if custom_generator != null:
		_generator = custom_generator


func set_stat_upgrades_from_dict(d: Dictionary) -> void:
	for k: String in ["punch", "gun", "agility", "vitality"]:
		if d.has(k):
			stat_upgrades[k] = maxi(0, int(d[k]))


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


static func get_stat_upgrade_cost(stat_key: String, current_lvl: int) -> int:
	# Exponential progression paced at ~5-10% of proposal time per tier
	var base: float = 65.0 if stat_key == "gun" else (60.0 if stat_key == "punch" else 55.0)
	var pace_mult: float = 1.0
	var gs: Node = _gs()
	if gs != null and gs.has_method("get_egp_multiplier"):
		pace_mult = clampf(float(gs.call("get_egp_multiplier")), 1.0, 2.2) * 0.72 + 0.28
	return int(round(base * pow(1.85, float(current_lvl)) * pace_mult))


func buy_stat_upgrade(stat_key: String, available_pot_egp: int) -> Dictionary:
	if not stat_upgrades.has(stat_key):
		return {"ok": false, "cost": 0, "new_level": 0}
	var cur_lvl: int = int(stat_upgrades[stat_key])
	var cost: int = get_stat_upgrade_cost(stat_key, cur_lvl)
	if available_pot_egp < cost:
		return {"ok": false, "cost": cost, "new_level": cur_lvl}
	stat_upgrades[stat_key] = cur_lvl + 1
	return {"ok": true, "cost": cost, "new_level": cur_lvl + 1}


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


## Recomputes multiplicative incremental stats + card synergies + overflow-to-damage conversion.
func compute_build() -> Dictionary:
	var punch_lvl: int = int(stat_upgrades.get("punch", 0))
	var gun_lvl: int = int(stat_upgrades.get("gun", 0))
	var agility_lvl: int = int(stat_upgrades.get("agility", 0))
	var vitality_lvl: int = int(stat_upgrades.get("vitality", 0))

	var b: Dictionary = {
		"punch_lvl": punch_lvl,
		"gun_lvl": gun_lvl,
		"agility_lvl": agility_lvl,
		"vitality_lvl": vitality_lvl,
		"move_speed_mult": 1.0 + float(agility_lvl) * 0.10,
		"air_control_bonus": float(agility_lvl) * 0.10,
		"jump_mult": 1.0 + float(agility_lvl) * 0.06,
		"dash_cooldown_mult": maxf(0.35, 1.0 - float(agility_lvl) * 0.08),
		"extra_air_jumps": 1 if agility_lvl >= 3 else 0,
		"max_hp": 100.0 + float(vitality_lvl) * 25.0,
		"max_shield": 40.0 + float(vitality_lvl) * 12.0,
		"siphon_bonus": float(vitality_lvl) * 2.0,
		"damage_reduction": minf(0.40, float(vitality_lvl) * 0.05),
		"shield_regen_delay": maxf(1.4, 3.2 - float(vitality_lvl) * 0.25),
		"vitality_power_bonus": float(vitality_lvl) * 0.08,
		"pending_heal": 0.0,
		"melee_damage_mult": 1.0,
		"melee_reach_mult": 1.0 + float(punch_lvl) * 0.06,
		"crit_chance": minf(0.75, 0.06 + float(punch_lvl) * 0.06),
		"wall_splat_mult": 1.0 + float(punch_lvl) * 0.12,
		"firearm_damage_mult": 1.0,
		"throwable_damage_mult": 1.0,
		"throwable_radius_mult": 1.0,
		"attack_speed_mult": 1.0 + float(gun_lvl) * 0.06 + float(punch_lvl) * 0.04,
		"knockback_mult": 1.0 + float(punch_lvl) * 0.10,
		"multishot": 1,
		"firearm_pierce": 1,
		"firearm_ricochet": 0,
		"gun_tier": 1 + int(gun_lvl / 2),
		"weapon_drop_dur_mult": 1.0 + float(gun_lvl) * 0.20,
		"weapon_drop_ammo_add": gun_lvl * 3,
		"hyper_splash": false,
		"orbit_blades": 0,
		"orbit_blade_damage": 14.0,
		"wall_lightning_level": 0,
		"burn_trail_level": 0,
		"aura_pulse_level": 0,
		"orb_slots": 6 + (1 if agility_lvl >= 2 else 0) + (1 if agility_lvl >= 4 else 0),
		"magnet_radius": 110.0 + float(agility_lvl) * 18.0,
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
		"fire_cooldown": 0.44,
		"active_projectile_cap": MAX_ACTIVE_PROJECTILES,
	}

	var heal_total: float = 0.0
	var card_melee_add: float = 0.0
	var card_gun_add: float = 0.0
	var raw_multishot: int = 1
	var raw_pierce: int = 1
	var raw_ricochet: int = 0
	var raw_tier: int = int(b["gun_tier"])
	var raw_blades: int = 0
	var has_corrupted: bool = false
	var corr_explode: int = 0
	var corr_vamp: int = 0

	for card: Dictionary in owned_cards:
		var s: Dictionary = card.get("stats", {})
		if str(card.get("category", "")) == "CORRUPTED":
			has_corrupted = true
		corr_explode += int(round(float(s.get("corrupted_explode_ko", 0.0))))
		corr_vamp += int(round(float(s.get("corrupted_vamp", 0.0))))
		b["move_speed_mult"] = float(b["move_speed_mult"]) + float(s.get("move_speed_mult", 0.0))
		b["air_control_bonus"] = float(b["air_control_bonus"]) + float(s.get("air_control_bonus", 0.0))
		b["jump_mult"] = float(b["jump_mult"]) + float(s.get("jump_mult", 0.0))
		b["dash_cooldown_mult"] = maxf(0.35, float(b["dash_cooldown_mult"]) + float(s.get("dash_cooldown_mult", 0.0)))
		b["extra_air_jumps"] = mini(3, int(b["extra_air_jumps"]) + int(round(float(s.get("extra_air_jumps_add", 0.0)))))
		b["max_hp"] = float(b["max_hp"]) + float(s.get("max_hp_add", 0.0))
		b["max_shield"] = float(b["max_shield"]) + float(s.get("shield_add", 0.0))
		b["siphon_bonus"] = float(b["siphon_bonus"]) + float(s.get("siphon_add", 0.0))
		heal_total += float(s.get("heal_add", 0.0))
		card_melee_add += float(s.get("melee_damage_mult", 0.0))
		card_gun_add += float(s.get("firearm_damage_mult", 0.0))
		b["melee_reach_mult"] = minf(1.8, float(b["melee_reach_mult"]) + float(s.get("melee_reach_mult", 0.0)))
		b["crit_chance"] = minf(0.75, float(b["crit_chance"]) + float(s.get("crit_chance_add", 0.0)))
		b["wall_splat_mult"] = float(b["wall_splat_mult"]) + float(s.get("wall_splat_mult", 0.0))
		b["throwable_damage_mult"] = float(b["throwable_damage_mult"]) + float(s.get("throwable_damage_mult", 0.0))
		b["throwable_radius_mult"] = float(b["throwable_radius_mult"]) + float(s.get("throwable_radius_mult", 0.0))
		b["attack_speed_mult"] = float(b["attack_speed_mult"]) + float(s.get("attack_speed_mult", 0.0))
		b["knockback_mult"] = float(b["knockback_mult"]) + float(s.get("knockback_mult", 0.0))
		raw_multishot += int(ceil(float(s.get("multishot_add", 0.0))))
		raw_pierce += int(ceil(float(s.get("firearm_pierce_add", 0.0))))
		raw_ricochet += int(ceil(float(s.get("firearm_ricochet_add", 0.0))))
		raw_tier += int(ceil(float(s.get("gun_tier_add", 0.0))))
		raw_blades += int(ceil(float(s.get("orbit_blades_add", 0.0))))
		b["wall_lightning_level"] = int(b["wall_lightning_level"]) + int(ceil(float(s.get("wall_lightning_level", 0.0))))
		b["burn_trail_level"] = int(b["burn_trail_level"]) + int(ceil(float(s.get("burn_trail_level", 0.0))))
		b["aura_pulse_level"] = int(b["aura_pulse_level"]) + int(ceil(float(s.get("aura_pulse_level", 0.0))))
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

	# Additive Gun Tier evolution perks (so earlier drafted scatter/pierce/ricochet cards never get swallowed!)
	var eff_tier: int = clampi(raw_tier, 1, MAX_GUN_TIER)
	if eff_tier >= 2:
		raw_multishot += 1
	if eff_tier >= 3:
		raw_pierce += 1
	if eff_tier >= 4:
		raw_ricochet += 1
	if eff_tier >= 5:
		raw_multishot += 1
		b["hyper_splash"] = true

	var overflow_stacks: int = maxi(0, raw_tier - MAX_GUN_TIER) + maxi(0, raw_multishot - MAX_MULTISHOT) + maxi(0, raw_pierce - MAX_PIERCE) + maxi(0, raw_ricochet - MAX_RICOCHET)
	b["gun_tier"] = eff_tier
	b["multishot"] = clampi(raw_multishot, 1, MAX_MULTISHOT)
	b["firearm_pierce"] = clampi(raw_pierce, 1, MAX_PIERCE)
	b["firearm_ricochet"] = clampi(raw_ricochet, 0, MAX_RICOCHET)
	b["orbit_blades"] = mini(raw_blades, MAX_ORBIT_BLADES)
	b["orbit_blade_damage"] = 14.0 + float(maxi(0, raw_blades - MAX_ORBIT_BLADES)) * 5.0

	var tier_rate_bonus: float = 1.0 + float(eff_tier - 1) * 0.08
	var atk_spd: float = float(b["attack_speed_mult"]) * tier_rate_bonus
	var raw_cd: float = 0.44 / maxf(0.5, atk_spd)
	b["fire_cooldown"] = maxf(MIN_FIRE_COOLDOWN, raw_cd)
	var rate_overflow_mult: float = 1.0 if raw_cd >= MIN_FIRE_COOLDOWN else minf(1.5, MIN_FIRE_COOLDOWN / maxf(0.02, raw_cd))

	# Exponential base stat x card multipliers + cap-overflow damage bonus + Alley Espresso buff
	var punch_stat_mult: float = pow(1.22, float(punch_lvl))
	var gun_stat_mult: float = pow(1.20, float(gun_lvl))
	var vit_stat_mult: float = pow(1.18, float(vitality_lvl))
	b["max_hp"] = 100.0 * vit_stat_mult
	b["max_shield"] = 40.0 * vit_stat_mult
	var gs_e: Node = _gs()
	var espresso_on: bool = gs_e != null and bool(gs_e.get("dealer_espresso_buff"))
	var esp_dmg: float = 1.25 if espresso_on else 1.0
	if espresso_on:
		b["move_speed_mult"] = float(b["move_speed_mult"]) * 1.15
	if gs_e != null and gs_e.has_method("get_drug_cooldown") and float(gs_e.call("get_drug_cooldown", "herbal_smoke")) > 0.0:
		b["magnet_radius"] = float(b.get("magnet_radius", 80.0)) * 1.45
		b["crit_chance"] = minf(0.85, float(b.get("crit_chance", 0.05)) + 0.10)
	b["melee_damage_mult"] = punch_stat_mult * (1.0 + card_melee_add) * rate_overflow_mult * esp_dmg
	b["firearm_damage_mult"] = (gun_stat_mult * (1.0 + card_gun_add) + float(overflow_stacks) * 0.12) * rate_overflow_mult
	b["pending_heal"] = heal_total
	b["gun_name"] = GUN_TIER_NAMES[eff_tier - 1]
	b["has_corrupted"] = has_corrupted
	b["corrupted_explode_ko"] = corr_explode
	b["corrupted_vamp"] = corr_vamp
	var synergies: Array[String] = []
	b["ricochet_dmg_mult"] = 1.0
	b["burn_radius_mult"] = 1.0
	b["aura_cd_mult"] = 1.0
	if int(b["multishot"]) >= 2 and int(b["firearm_ricochet"]) >= 1:
		synergies.append("PINBALL STORM")
		b["ricochet_dmg_mult"] = 1.25
	if int(b["burn_trail_level"]) >= 1 and float(b["dash_cooldown_mult"]) <= 0.80:
		synergies.append("INFERNO RUNNER")
		b["burn_radius_mult"] = 1.40
	if float(b["wall_splat_mult"]) >= 1.40 and float(b["knockback_mult"]) >= 1.30:
		synergies.append("CONCRETE BREAKER")
		b["wall_splat_mult"] = float(b["wall_splat_mult"]) + 0.25
	if int(b["orbit_blades"]) >= 1 and int(b["aura_pulse_level"]) >= 1:
		synergies.append("TESLA BLENDER")
		b["aura_cd_mult"] = 0.70
	b["synergies"] = synergies
	return b


func get_card_synergy_preview(candidate: Dictionary) -> String:
	var before_b: Dictionary = compute_build()
	var before_syn: Array = before_b.get("synergies", []) as Array
	owned_cards.append(candidate)
	var after_b: Dictionary = compute_build()
	var after_syn: Array = after_b.get("synergies", []) as Array
	owned_cards.pop_back()
	for s_name: Variant in after_syn:
		if not before_syn.has(s_name):
			return "★ %s" % str(s_name)
	return ""
