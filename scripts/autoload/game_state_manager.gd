class_name GameStateManager
extends RefCounted

const SAVE_PATH := "user://shadows_of_sanctuary_save_v1.json"
const ITEMS_JSON_PATH := "res://src/data/items.json"
const ENEMIES_JSON_PATH := "res://src/data/enemies.json"
const SKILLS_JSON_PATH := "res://src/data/skills.json"

const EQUIPMENT_SLOTS := [
	"helmet",
	"chest",
	"shoulders",
	"gloves",
	"boots",
	"mainHand",
	"offHand",
	"amulet",
	"ring1",
	"ring2",
]

const MAX_COMPANION_LEVEL := 10
const MAX_TALENT_RANK := 10

const BIOMES := {
	"ruined_forest": {
		"id": "ruined_forest",
		"worldIndex": 1,
		"nextBiome": "blood_cathedral",
		"name": "Zrujnowany Las",
		"portalName": "Błękitny Portal",
		"title": "ŚWIAT 1: ZRUJNOWANY LAS",
		"objective": "Zdobądź 3 Kamienie Portalu i otwórz Szczelinę",
		"desc": "Mroczny las i kamienne ruiny spowite błękitną mgłą księżyca.",
		"accent": Color(0.28, 0.78, 1.0),
		"portalColor": Color(0.18, 0.68, 1.0),
		"portalHot": Color(0.78, 0.96, 1.0),
		"enemyWorldMult": 1.0,
		"goldXpMult": 1.0,
		"minDropRarity": "common",
		"runeTierBonus": 0,
	},
	"blood_cathedral": {
		"id": "blood_cathedral",
		"worldIndex": 2,
		"nextBiome": "abyss_of_ashes",
		"name": "Krwawa Katedra",
		"portalName": "Szkarłatny Portal",
		"title": "ŚWIAT 2: KRWAWA KATEDRA",
		"objective": "Zdobądź 3 Kamienie Portalu (+50% Złota/XP)",
		"desc": "Gotycka świątynia, czerwone witraże, nowi przeciwnicy i +50% złota/XP.",
		"accent": Color(0.96, 0.24, 0.28),
		"portalColor": Color(0.96, 0.14, 0.22),
		"portalHot": Color(1.0, 0.78, 0.74),
		"enemyWorldMult": 1.55,
		"goldXpMult": 1.5,
		"minDropRarity": "rare",
		"runeTierBonus": 0,
	},
	"abyss_of_ashes": {
		"id": "abyss_of_ashes",
		"worldIndex": 3,
		"nextBiome": "ruined_forest",
		"name": "Otchłań Popiołów",
		"portalName": "Ognisty Portal",
		"title": "ŚWIAT 3: OTCHŁAŃ POPIOŁÓW",
		"objective": "Zdobądź 3 Kamienie Portalu (Epickie/Legendarne łupy)",
		"desc": "Lawa, spalone skały, demonologiczni bossowie, gwarantowane Epiki/Legendy i runy II+.",
		"accent": Color(1.0, 0.52, 0.14),
		"portalColor": Color(1.0, 0.42, 0.08),
		"portalHot": Color(1.0, 0.9, 0.56),
		"enemyWorldMult": 2.4,
		"goldXpMult": 2.25,
		"minDropRarity": "epic",
		"runeTierBonus": 1,
	},
}

const PORTAL_KEYSTONES := {
	"blood": {
		"id": "blood",
		"name": "Kamień Krwi",
		"short": "Krew",
		"hint": "Zachodnie ruiny (strzeżony przez Elitarnego Rycerza)",
		"color": Color(1.0, 0.2, 0.26),
		"icon": "res://art/icons/rune_vampirism.png",
	},
	"shadow": {
		"id": "shadow",
		"name": "Kamień Cienia",
		"short": "Cień",
		"hint": "Starożytny grobowiec / skrzynia na cmentarzu",
		"color": Color(0.72, 0.36, 1.0),
		"icon": "res://art/icons/rune_iron.png",
	},
	"astral": {
		"id": "astral",
		"name": "Kamień Astralny",
		"short": "Astral",
		"hint": "Mini-Boss we wschodniej części mapy",
		"color": Color(0.28, 0.88, 1.0),
		"icon": "res://art/icons/rune_frost.png",
	},
}

const KEYSTONE_ORDER := ["blood", "shadow", "astral"]

const BESTIARY_THRESHOLDS := [10, 50, 100]
const BESTIARY_REWARDS := {10: 80, 50: 180, 100: 350}

const BESTIARY_ORDER := [
	"enemy_skeleton_warrior",
	"enemy_shadow_beast",
	"elite_blood_knight",
	"miniboss_astral_warden",
	"boss_altar_lord",
]

const BESTIARY_DB := {
	"enemy_skeleton_warrior": {
		"id": "enemy_skeleton_warrior",
		"name": "Szkielet Wojownik",
		"tier": "ZWYKŁY",
		"prefab": "res://prefabs/enemy_skeleton.tscn",
		"scale": 1.0,
		"hp": 420,
		"dmg": 38,
		"armor": 45,
		"weakness": "Ogień (+20%)",
		"weakElement": "fire",
		"accent": Color(0.66, 0.78, 0.92),
		"lore": "Ożywieni strażnicy dawnego zakonu Sanktuarium, bez wytchnienia patrolujący ruiny.",
	},
	"enemy_shadow_beast": {
		"id": "enemy_shadow_beast",
		"name": "Bestia Cienia",
		"tier": "ZWYKŁY",
		"prefab": "res://prefabs/enemy_shadow_beast.tscn",
		"scale": 1.0,
		"hp": 540,
		"dmg": 52,
		"armor": 32,
		"weakness": "Błyskawice (+20%)",
		"weakElement": "lightning",
		"accent": Color(0.72, 0.42, 1.0),
		"lore": "Zwinny drapieżnik zrodzony z mrocznej mgły, atakujący stadem z flanki.",
	},
	"elite_blood_knight": {
		"id": "elite_blood_knight",
		"name": "Elitarny Rycerz Krwi",
		"tier": "ELITARNY",
		"prefab": "res://prefabs/enemy_skeleton.tscn",
		"scale": 1.25,
		"hp": 780,
		"dmg": 62,
		"armor": 75,
		"weakness": "Mróz (+20%)",
		"weakElement": "cold",
		"accent": Color(1.0, 0.28, 0.32),
		"lore": "Opancerzony czempion strzegący Kamienia Krwi w zachodnich ruinach mostu.",
	},
	"miniboss_astral_warden": {
		"id": "miniboss_astral_warden",
		"name": "Strażnik Astralny",
		"tier": "MINI-BOSS",
		"prefab": "res://prefabs/enemy_skeleton.tscn",
		"scale": 1.45,
		"hp": 1150,
		"dmg": 78,
		"armor": 95,
		"weakness": "Ogień (+20%)",
		"weakElement": "fire",
		"accent": Color(0.32, 0.88, 1.0),
		"lore": "Kustosz wschodniej krypty niosący w sercu Kamień Astralny otwierający szczeliny.",
	},
	"boss_altar_lord": {
		"id": "boss_altar_lord",
		"name": "Władca Ołtarza",
		"tier": "BOSS",
		"prefab": "res://prefabs/enemy_skeleton.tscn",
		"scale": 1.55,
		"hp": 1850,
		"dmg": 96,
		"armor": 120,
		"weakness": "Mróz / Ogień (+20%)",
		"weakElement": "cold",
		"accent": Color(1.0, 0.68, 0.16),
		"lore": "Pradawny władca Komnaty Ołtarza broniący dostępu do Portalu Międzyświatowego.",
	},
}

const DIFFICULTIES := {
	"normal": {
		"id": "normal",
		"name": "NORMALNY",
		"enemyMult": 1.0,
		"enemyDamageMult": 0.75,
		"goldMult": 1.0,
		"lootBonus": 0.0,
		"guaranteedRune": false,
		"spawnBoss": false,
		"desc": "Wrogowie zadają -25% obrażeń • Standardowe łupy (1×)",
		"color": Color(0.78, 0.86, 0.94),
	},
	"nightmare": {
		"id": "nightmare",
		"name": "KOSZMAR",
		"enemyMult": 2.0,
		"goldMult": 1.5,
		"lootBonus": 0.18,
		"guaranteedRune": false,
		"spawnBoss": false,
		"desc": "Wrogowie 2× silniejsi • +50% złota • Wyższa szansa na Epiki i Legendy",
		"color": Color(0.76, 0.42, 1.0),
	},
	"hell": {
		"id": "hell",
		"name": "PIEKŁO",
		"enemyMult": 3.5,
		"goldMult": 2.25,
		"lootBonus": 0.34,
		"guaranteedRune": true,
		"spawnBoss": true,
		"desc": "Wrogowie 3.5× silniejsi • Gwarantowane rzadkie runy • BOSSOWIE",
		"color": Color(1.0, 0.3, 0.22),
	},
}

static var _initialized: bool = false
static var items_db: Array = []
static var enemies_db: Dictionary = {}
static var skills_db: Array = []

static var save_data: Dictionary = {}
static var computed_stats: Dictionary = {}
static var selected_biome: String = "ruined_forest"
static var selected_difficulty: String = "normal"
static var collected_keystones: Dictionary = {"blood": false, "shadow": false, "astral": false}

static var quest_title: String = "ZAPOMNIANA KRYPTA"
static var quest_objective: String = "Oczyść Zrujnowany Las"
static var quest_kills: int = 0
static var quest_target_kills: int = 5

static var _state_listeners: Array[Callable] = []
static var _quest_listeners: Array[Callable] = []


static func ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true
	_load_databases()
	save_data = _create_default_save()
	load_from_storage()
	_normalize_save_items()
	recalculate_stats(false)


static func subscribe_state(cb: Callable) -> void:
	ensure_initialized()
	if not _state_listeners.has(cb):
		_state_listeners.append(cb)


static func unsubscribe_state(cb: Callable) -> void:
	_state_listeners.erase(cb)


static func subscribe_quest(cb: Callable) -> void:
	ensure_initialized()
	if not _quest_listeners.has(cb):
		_quest_listeners.append(cb)


static func unsubscribe_quest(cb: Callable) -> void:
	_quest_listeners.erase(cb)


static func _notify_state() -> void:
	for i in range(_state_listeners.size() - 1, -1, -1):
		var cb: Callable = _state_listeners[i]
		if cb.is_valid():
			cb.call()
		else:
			_state_listeners.remove_at(i)


static func _notify_quest() -> void:
	for i in range(_quest_listeners.size() - 1, -1, -1):
		var cb: Callable = _quest_listeners[i]
		if cb.is_valid():
			cb.call(quest_kills, quest_target_kills)
		else:
			_quest_listeners.remove_at(i)


static func _load_databases() -> void:
	var loaded_items = _read_json_file(ITEMS_JSON_PATH)
	if loaded_items is Array:
		items_db = loaded_items

	var loaded_enemies = _read_json_file(ENEMIES_JSON_PATH)
	if loaded_enemies is Array:
		enemies_db.clear()
		for entry in loaded_enemies:
			if entry is Dictionary and entry.has("id"):
				enemies_db[str(entry["id"])] = entry

	var loaded_skills = _read_json_file(SKILLS_JSON_PATH)
	if loaded_skills is Array:
		skills_db = loaded_skills


static func _read_json_file(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_warning("GameStateManager: missing JSON file: " + path)
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var text := f.get_as_text()
	f.close()
	return JSON.parse_string(text)


static func max_sockets_for_rarity(rarity: String) -> int:
	match rarity:
		"legendary":
			return 3
		"epic":
			return 2
		"rare":
			return 1
		_:
			return 0


static func is_equipment_slot(slot: String) -> bool:
	return EQUIPMENT_SLOTS.has(slot)


static func normalize_item(item: Dictionary) -> Dictionary:
	var slot := str(item.get("slot", ""))
	if is_equipment_slot(slot):
		if not item.has("upgradeLevel"):
			item["upgradeLevel"] = 0
		var rar := str(item.get("rarity", "common"))
		item["maxSockets"] = max_sockets_for_rarity(rar)
		if not item.has("sockets") or not (item["sockets"] is Array):
			item["sockets"] = []
	elif slot == "rune":
		if not item.has("runeTier"):
			item["runeTier"] = 1
		if not item.has("runeBaseName"):
			item["runeBaseName"] = str(item.get("name", "Runa")).trim_suffix(" I")
	return item


static func _create_default_save() -> Dictionary:
	var starter_ids := [
		"sword_sanctuary_flame",
		"helm_horned_dread",
		"chest_obsidian_citadel",
		"shield_runed_bulwark",
		"rune_flame_1",
		"potion_health_greater",
		"potion_health_greater",
	]
	var starter_backpack: Array = []
	var idx := 0
	for item_id in starter_ids:
		var tpl := get_item_template(item_id)
		if not tpl.is_empty():
			var copy := normalize_item(tpl.duplicate(true))
			copy["id"] = "%s_s%d" % [item_id, idx]
			starter_backpack.append(copy)
			idx += 1

	return {
		"playerName": "VALERIAN",
		"gold": 142520,
		"rubies": 3450,
		"shards": 210,
		"level": 1,
		"xp": 0,
		"baseAttributes": {
			"strength": 25,
			"dexterity": 14,
			"vitality": 20,
		},
		"equipped": {},
		"backpack": starter_backpack,
		"companion": {
			"id": "spirit_raven",
			"name": "Kruk Cienia",
			"level": 1,
			"active": true,
		},
		"talents": {
			"fury": 0,
			"bastion": 0,
			"arcane": 0,
		},
		"bounties": _create_default_bounties(),
		"selectedBiome": "ruined_forest",
		"selectedDifficulty": "normal",
		"bestiary": {},
		"discoveredItems": {},
		"settings": _create_default_settings(),
		"career": _create_default_career(),
		"dailyReward": {"lastClaimDate": "", "streak": 0},
	}


static func _create_default_settings() -> Dictionary:
	return {
		"quality": "high",
		"musicVolume": 0.75,
		"sfxVolume": 0.85,
		"haptics": true,
		"joystickSensitivity": 1.0,
		"floatingJoystick": false,
	}


static func _create_default_career() -> Dictionary:
	return {
		"highestWorld": 1,
		"highestWave": 1,
		"totalKills": 0,
		"biggestCrit": 0,
		"playTimeSeconds": 0.0,
	}


static func _create_default_bounties() -> Array:
	return [
		{
			"id": "kill_enemies",
			"title": "Pokonaj 15 wrogów",
			"progress": 0,
			"target": 15,
			"rubies": 120,
			"shards": 18,
			"claimed": false,
		},
		{
			"id": "upgrade_item",
			"title": "Ulepsz przedmiot u Kowala",
			"progress": 0,
			"target": 1,
			"rubies": 90,
			"shards": 15,
			"claimed": false,
		},
		{
			"id": "cast_whirlwind",
			"title": "Zastosuj 3× Wir Ostrzy",
			"progress": 0,
			"target": 3,
			"rubies": 100,
			"shards": 12,
			"claimed": false,
		},
	]


static func _normalize_save_items() -> void:
	var equipped: Dictionary = save_data.get("equipped", {})
	for slot in equipped.keys():
		if equipped[slot] is Dictionary:
			equipped[slot] = normalize_item(equipped[slot])

	var backpack: Array = save_data.get("backpack", [])
	var has_rune := false
	for i in range(backpack.size()):
		if backpack[i] is Dictionary:
			backpack[i] = normalize_item(backpack[i])
			if str(backpack[i].get("slot", "")) == "rune":
				has_rune = true

	# Grant starter runes to existing saves that predate the rune system so players can immediately socket & fuse
	if not has_rune:
		var bonus_runes := ["rune_flame_1", "rune_flame_1", "rune_flame_1", "rune_frost_1", "rune_vampirism_1"]
		var k := 0
		for rid in bonus_runes:
			if backpack.size() >= 40:
				break
			var tpl := get_item_template(rid)
			if not tpl.is_empty():
				var copy := normalize_item(tpl.duplicate(true))
				copy["id"] = "%s_gift_%d" % [rid, k]
				backpack.append(copy)
				k += 1

	save_data["equipped"] = equipped
	save_data["backpack"] = backpack

	if not save_data.has("companion") or not (save_data["companion"] is Dictionary):
		save_data["companion"] = {"id": "spirit_raven", "name": "Kruk Cienia", "level": 1, "active": true}
	if not save_data.has("talents") or not (save_data["talents"] is Dictionary):
		save_data["talents"] = {"fury": 0, "bastion": 0, "arcane": 0}
	if not save_data.has("bounties") or not (save_data["bounties"] is Array) or (save_data["bounties"] as Array).is_empty():
		save_data["bounties"] = _create_default_bounties()
	var saved_b := str(save_data.get("selectedBiome", "ruined_forest"))
	selected_biome = saved_b if BIOMES.has(saved_b) else "ruined_forest"
	var saved_d := str(save_data.get("selectedDifficulty", "normal"))
	selected_difficulty = saved_d if DIFFICULTIES.has(saved_d) else "normal"

	if not save_data.has("dailyReward") or not (save_data["dailyReward"] is Dictionary):
		save_data["dailyReward"] = {"lastClaimDate": "", "streak": 0}
	if not save_data.has("bestiary") or not (save_data["bestiary"] is Dictionary):
		save_data["bestiary"] = {}
	if not save_data.has("discoveredItems") or not (save_data["discoveredItems"] is Dictionary):
		save_data["discoveredItems"] = {}
	if not save_data.has("settings") or not (save_data["settings"] is Dictionary):
		save_data["settings"] = _create_default_settings()
	if not save_data.has("career") or not (save_data["career"] is Dictionary):
		save_data["career"] = _create_default_career()

	# Sync discovered items codex from existing equipment and backpack
	for slot in equipped.keys():
		if equipped[slot] is Dictionary:
			_register_discovered_silent(equipped[slot])
	for bp_it in backpack:
		if bp_it is Dictionary:
			_register_discovered_silent(bp_it)


static func get_item_template(item_id: String) -> Dictionary:
	for item in items_db:
		if item is Dictionary and str(item.get("id", "")) == item_id:
			return item
	return {}


static func get_gear_templates() -> Array:
	ensure_initialized()
	var list: Array = []
	for item in items_db:
		if item is Dictionary and is_equipment_slot(str(item.get("slot", ""))):
			list.append(item)
	return list


static func get_rune_templates() -> Array:
	ensure_initialized()
	var list: Array = []
	for item in items_db:
		if item is Dictionary and str(item.get("slot", "")) == "rune":
			list.append(item)
	return list


static func roll_random_gear_drop(wave_num: int = 1, guaranteed_min_rarity: String = "common") -> Dictionary:
	var gear := get_gear_templates()
	if gear.is_empty():
		return {}

	var r := randf()
	var diff_info := get_difficulty_info()
	var loot_bonus := float(diff_info.get("lootBonus", 0.0))
	var target_rarity := "common"
	var leg_chance := minf(0.52, 0.08 + float(wave_num - 1) * 0.04 + loot_bonus * 0.65)
	var epic_chance := minf(0.78, 0.26 + float(wave_num - 1) * 0.05 + loot_bonus)
	var rare_chance := minf(0.96, 0.68 + loot_bonus * 0.5)

	if r < leg_chance:
		target_rarity = "legendary"
	elif r < epic_chance:
		target_rarity = "epic"
	elif r < rare_chance:
		target_rarity = "rare"

	var order := {"common": 0, "rare": 1, "epic": 2, "legendary": 3}
	if int(order.get(target_rarity, 0)) < int(order.get(guaranteed_min_rarity, 0)):
		target_rarity = guaranteed_min_rarity

	var candidates: Array = []
	for g in gear:
		if str(g.get("rarity", "common")) == target_rarity:
			candidates.append(g)
	if candidates.is_empty():
		candidates = gear

	var picked: Dictionary = candidates[randi() % candidates.size()].duplicate(true)
	picked = normalize_item(picked)
	picked["id"] = "%s_%d_%d" % [str(picked.get("id", "gear")), Time.get_ticks_msec(), randi() % 9999]
	return picked


static func roll_random_rune_drop(min_tier: int = 1) -> Dictionary:
	var runes := get_rune_templates()
	if runes.is_empty():
		return {}
	var picked: Dictionary = runes[randi() % runes.size()].duplicate(true)
	picked = normalize_item(picked)

	var biome_tier_bonus := int(get_biome_info().get("runeTierBonus", 0))
	var final_tier := clampi(maxi(min_tier, 1 + biome_tier_bonus), 1, 5)
	if final_tier > 1:
		var romans := ["I", "II", "III", "IV", "V"]
		var roman: String = romans[mini(final_tier - 1, romans.size() - 1)]
		var base_name := str(picked.get("runeBaseName", "Runa"))
		picked["runeTier"] = final_tier
		picked["name"] = "%s %s" % [base_name, roman]
		picked["rarity"] = "legendary" if final_tier >= 3 else "epic"
		var tier_scale := pow(1.65, float(final_tier - 1))
		var scaled_mods: Array = []
		for mod in picked.get("modifiers", []):
			if mod is Dictionary:
				var nm: Dictionary = (mod as Dictionary).duplicate(true)
				var st := str(nm.get("stat", ""))
				var v := float(nm.get("value", 0.0)) * tier_scale
				if st == "critChance" or st == "attackSpeed" or st == "lifeSteal" or st == "slowChance":
					nm["value"] = snappedf(v, 0.01)
				else:
					nm["value"] = int(round(v))
				scaled_mods.append(nm)
		picked["modifiers"] = scaled_mods
		picked["sellPrice"] = int(round(float(picked.get("sellPrice", 220)) * pow(2.2, float(final_tier - 1))))

	picked["id"] = "%s_t%d_%d_%d" % [str(picked.get("id", "rune")), final_tier, Time.get_ticks_msec(), randi() % 9999]
	return picked


static func get_enemy_definition(enemy_id: String) -> Dictionary:
	ensure_initialized()
	if enemies_db.has(enemy_id):
		return enemies_db[enemy_id]
	return {}


static func get_skills() -> Array:
	ensure_initialized()
	return skills_db


static func get_save_data() -> Dictionary:
	ensure_initialized()
	return save_data


static func get_stats() -> Dictionary:
	ensure_initialized()
	return computed_stats


static func recalculate_stats(preserve_vitals: bool = true) -> Dictionary:
	ensure_initialized()
	var prev_hp_ratio := 1.0
	var prev_mana_ratio := 1.0
	if not computed_stats.is_empty():
		prev_hp_ratio = float(computed_stats.get("currentHp", 1)) / max(1.0, float(computed_stats.get("maxHp", 1)))
		prev_mana_ratio = float(computed_stats.get("currentMana", 1)) / max(1.0, float(computed_stats.get("maxMana", 1)))

	var base_attrs: Dictionary = save_data.get("baseAttributes", {"strength": 25, "dexterity": 14, "vitality": 20})
	var attrs := {
		"strength": int(base_attrs.get("strength", 25)),
		"dexterity": int(base_attrs.get("dexterity", 14)),
		"vitality": int(base_attrs.get("vitality", 20)),
	}

	var bonus_damage := 0.0
	var bonus_armor := 0.0
	var bonus_crit := 0.0
	var bonus_hp := 0.0
	var bonus_mana := 0.0
	var bonus_attack_speed := 0.0
	var bonus_life_steal := 0.0
	var bonus_slow_chance := 0.0

	var weapon_element := ""
	var weapon_upgrade_level := 0

	var equipped: Dictionary = save_data.get("equipped", {})
	for slot in EQUIPMENT_SLOTS:
		if not equipped.has(slot):
			continue
		var item = equipped[slot]
		if not (item is Dictionary):
			continue
		item = normalize_item(item)
		var upg_lvl := int(item.get("upgradeLevel", 0))
		var upg_mult := 1.0 + 0.12 * float(upg_lvl)

		if slot == "mainHand":
			weapon_upgrade_level = upg_lvl

		# Base item modifiers (damage & armor scale +12% per Blacksmith upgrade level!)
		for mod in item.get("modifiers", []):
			if not (mod is Dictionary):
				continue
			var stat_name := str(mod.get("stat", ""))
			var val := float(mod.get("value", 0))
			if stat_name == "damage" or stat_name == "armor":
				val *= upg_mult
			match stat_name:
				"strength": attrs["strength"] += int(round(val))
				"dexterity": attrs["dexterity"] += int(round(val))
				"vitality": attrs["vitality"] += int(round(val))
				"damage": bonus_damage += val
				"armor": bonus_armor += val
				"critChance": bonus_crit += val
				"maxHp": bonus_hp += val
				"maxMana": bonus_mana += val
				"attackSpeed": bonus_attack_speed += val
				"lifeSteal": bonus_life_steal += val
				"slowChance": bonus_slow_chance += val

		# Socketed rune modifiers
		for sock in item.get("sockets", []):
			if not (sock is Dictionary):
				continue
			if slot == "mainHand" and weapon_element == "" and str(sock.get("element", "")) != "":
				weapon_element = str(sock.get("element", ""))
			for rmod in sock.get("modifiers", []):
				if not (rmod is Dictionary):
					continue
				var rstat := str(rmod.get("stat", ""))
				var rval := float(rmod.get("value", 0))
				match rstat:
					"strength": attrs["strength"] += int(round(rval))
					"dexterity": attrs["dexterity"] += int(round(rval))
					"vitality": attrs["vitality"] += int(round(rval))
					"damage": bonus_damage += rval
					"armor": bonus_armor += rval
					"critChance": bonus_crit += rval
					"maxHp": bonus_hp += rval
					"maxMana": bonus_mana += rval
					"attackSpeed": bonus_attack_speed += rval
					"lifeSteal": bonus_life_steal += rval
					"slowChance": bonus_slow_chance += rval

	var lvl := int(save_data.get("level", 1))
	var talents: Dictionary = save_data.get("talents", {"fury": 0, "bastion": 0, "arcane": 0})
	var fury_rank := clampi(int(talents.get("fury", 0)), 0, MAX_TALENT_RANK)
	var bastion_rank := clampi(int(talents.get("bastion", 0)), 0, MAX_TALENT_RANK)
	var arcane_rank := clampi(int(talents.get("arcane", 0)), 0, MAX_TALENT_RANK)

	var max_hp_raw: float = 250.0 + float(lvl) * 45.0 + float(attrs["vitality"]) * 12.0 + bonus_hp
	var max_hp := int(round(max_hp_raw * (1.0 + 0.08 * float(bastion_rank))))
	var max_mana := int(round(100.0 + float(lvl) * 10.0 + bonus_mana))
	var base_dmg_raw: float = 18.0 + float(attrs["strength"]) * 2.5 + bonus_damage
	var base_damage := int(round(base_dmg_raw * (1.0 + 0.05 * float(fury_rank))))
	var armor_raw: float = 30.0 + float(attrs["strength"]) * 1.2 + float(attrs["dexterity"]) * 0.8 + bonus_armor
	var armor := int(round(armor_raw * (1.0 + 0.06 * float(bastion_rank))))
	var crit_chance := minf(0.85, 0.05 + float(attrs["dexterity"]) * 0.001 + bonus_crit + 0.02 * float(fury_rank))
	var mana_regen_mult := 1.0 + 0.10 * float(arcane_rank)
	var cdr := minf(0.60, 0.04 * float(arcane_rank))

	computed_stats = {
		"level": lvl,
		"xp": int(save_data.get("xp", 0)),
		"xpToNextLevel": lvl * 250,
		"currentHp": int(round(max_hp * prev_hp_ratio)) if preserve_vitals else max_hp,
		"maxHp": max_hp,
		"currentMana": (float(max_mana) * prev_mana_ratio) if preserve_vitals else float(max_mana),
		"maxMana": float(max_mana),
		"attributes": attrs,
		"baseDamage": base_damage,
		"armor": armor,
		"critChance": crit_chance,
		"critMultiplier": 1.75,
		"moveSpeed": 6.2,
		"attackSpeed": minf(2.2, 1.0 + bonus_attack_speed),
		"lifeSteal": minf(0.45, bonus_life_steal),
		"slowChance": minf(0.85, bonus_slow_chance),
		"manaRegenMult": mana_regen_mult,
		"cooldownReduction": cdr,
		"weaponElement": weapon_element,
		"weaponUpgradeLevel": weapon_upgrade_level,
		"resistances": {
			"fire": 25,
			"cold": 20,
			"poison": 30,
			"lightning": 20,
		},
	}

	_notify_state()
	return computed_stats


static func add_xp(amount: int) -> void:
	ensure_initialized()
	save_data["xp"] = int(save_data.get("xp", 0)) + amount
	var leveled := false
	while int(save_data["xp"]) >= int(computed_stats.get("xpToNextLevel", 250)):
		save_data["xp"] = int(save_data["xp"]) - int(computed_stats["xpToNextLevel"])
		save_data["level"] = int(save_data["level"]) + 1
		var base_attrs: Dictionary = save_data["baseAttributes"]
		base_attrs["strength"] = int(base_attrs["strength"]) + 3
		base_attrs["dexterity"] = int(base_attrs["dexterity"]) + 2
		base_attrs["vitality"] = int(base_attrs["vitality"]) + 3
		recalculate_stats(false)
		leveled = true
	if not leveled:
		computed_stats["xp"] = int(save_data["xp"])
		_notify_state()
	save_to_storage()


static func add_gold(amount: int) -> void:
	ensure_initialized()
	save_data["gold"] = max(0, int(save_data.get("gold", 0)) + amount)
	_notify_state()


static func spend_gold(amount: int) -> bool:
	ensure_initialized()
	var cur := int(save_data.get("gold", 0))
	if cur < amount:
		return false
	save_data["gold"] = cur - amount
	_notify_state()
	save_to_storage()
	return true


static func spend_resources(gold_cost: int, shard_cost: int) -> bool:
	ensure_initialized()
	var cur_g := int(save_data.get("gold", 0))
	var cur_s := int(save_data.get("shards", 0))
	if cur_g < gold_cost or cur_s < shard_cost:
		return false
	save_data["gold"] = cur_g - gold_cost
	save_data["shards"] = cur_s - shard_cost
	_notify_state()
	save_to_storage()
	return true


static func modify_hp(delta: int) -> void:
	ensure_initialized()
	var max_hp := int(computed_stats.get("maxHp", 250))
	var cur_hp := int(computed_stats.get("currentHp", max_hp))
	computed_stats["currentHp"] = clampi(cur_hp + delta, 0, max_hp)
	_notify_state()


static func restore_full_vitals() -> void:
	ensure_initialized()
	computed_stats["currentHp"] = int(computed_stats.get("maxHp", 250))
	computed_stats["currentMana"] = float(computed_stats.get("maxMana", 110.0))
	_notify_state()


static func consume_mana(amount: float) -> bool:
	ensure_initialized()
	var cur := float(computed_stats.get("currentMana", 0.0))
	if cur < amount:
		return false
	computed_stats["currentMana"] = cur - amount
	_notify_state()
	return true


static func restore_mana(amount: float) -> void:
	ensure_initialized()
	var max_m := float(computed_stats.get("maxMana", 110.0))
	var cur := float(computed_stats.get("currentMana", 0.0))
	computed_stats["currentMana"] = minf(max_m, cur + amount)
	_notify_state()


static func regenerate_mana(dt: float) -> void:
	ensure_initialized()
	var max_m := float(computed_stats.get("maxMana", 110.0))
	var cur := float(computed_stats.get("currentMana", 0.0))
	if cur < max_m:
		var regen_mult := float(computed_stats.get("manaRegenMult", 1.0))
		computed_stats["currentMana"] = minf(max_m, cur + 8.0 * regen_mult * dt)
		_notify_state()


static func add_rubies(amount: int) -> void:
	ensure_initialized()
	save_data["rubies"] = maxi(0, int(save_data.get("rubies", 0)) + amount)
	_notify_state()
	save_to_storage()


static func spend_rubies(amount: int) -> bool:
	ensure_initialized()
	var cur := int(save_data.get("rubies", 0))
	if cur < amount:
		return false
	save_data["rubies"] = cur - amount
	_notify_state()
	save_to_storage()
	return true


static func add_shards(amount: int) -> void:
	ensure_initialized()
	save_data["shards"] = maxi(0, int(save_data.get("shards", 0)) + amount)
	_notify_state()
	save_to_storage()



# === DAILY REWARD (1.0.4): login streak, 7-day cycle, free for everyone ===
static func _daily_today() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


static func _daily_day_number(date_str: String) -> int:
	var parts := date_str.split("-")
	if parts.size() != 3:
		return -1000000
	var dt := {"year": int(parts[0]), "month": int(parts[1]), "day": int(parts[2]),
		"hour": 0, "minute": 0, "second": 0}
	return int(Time.get_unix_time_from_datetime_dict(dt)) / 86400


static func daily_reward_for_day(cycle_day: int) -> Dictionary:
	var d := clampi(cycle_day, 1, 7)
	return {"gold": 1500 + 500 * (d - 1), "shards": 8 + 4 * (d - 1),
		"rubies": 5 + 5 * (d - 1), "potion": d >= 4}


static func get_daily_reward_state() -> Dictionary:
	ensure_initialized()
	var dr: Dictionary = save_data.get("dailyReward", {})
	var last := str(dr.get("lastClaimDate", ""))
	var streak := int(dr.get("streak", 0))
	var today := _daily_today()
	var claimable := last != today
	var next_streak := streak
	if claimable:
		next_streak = streak + 1 if _daily_day_number(today) - _daily_day_number(last) == 1 else 1
	var cycle_day := ((maxi(next_streak, 1) - 1) % 7) + 1
	return {"claimable": claimable, "streak": next_streak, "cycleDay": cycle_day,
		"reward": daily_reward_for_day(cycle_day)}


static func claim_daily_reward() -> Dictionary:
	ensure_initialized()
	var state := get_daily_reward_state()
	if not bool(state["claimable"]):
		return {"claimed": false}
	var reward: Dictionary = state["reward"]
	save_data["gold"] = int(save_data.get("gold", 0)) + int(reward["gold"])
	save_data["shards"] = int(save_data.get("shards", 0)) + int(reward["shards"])
	save_data["rubies"] = int(save_data.get("rubies", 0)) + int(reward["rubies"])
	var potion_added := false
	if bool(reward["potion"]):
		var backpack: Array = save_data.get("backpack", [])
		if backpack.size() < 40:
			var tpl := get_item_template("potion_health_greater")
			if not tpl.is_empty():
				var copy := normalize_item(tpl.duplicate(true))
				copy["id"] = "potion_daily_%d" % int(Time.get_unix_time_from_system())
				backpack.append(copy)
				save_data["backpack"] = backpack
				potion_added = true
	save_data["dailyReward"] = {"lastClaimDate": _daily_today(), "streak": int(state["streak"])}
	_notify_state()
	save_to_storage()
	return {"claimed": true, "streak": int(state["streak"]), "cycleDay": int(state["cycleDay"]),
		"gold": int(reward["gold"]), "shards": int(reward["shards"]),
		"rubies": int(reward["rubies"]), "potion": potion_added}


# === BIOMES & DIFFICULTY ===
static func set_selected_biome(biome_id: String) -> void:
	ensure_initialized()
	if BIOMES.has(biome_id):
		selected_biome = biome_id
		save_data["selectedBiome"] = biome_id
		save_to_storage()


static func set_selected_difficulty(diff_id: String) -> void:
	ensure_initialized()
	if DIFFICULTIES.has(diff_id):
		selected_difficulty = diff_id
		save_data["selectedDifficulty"] = diff_id
		save_to_storage()


static func get_biome_info(biome_id: String = "") -> Dictionary:
	ensure_initialized()
	var bid := selected_biome if biome_id == "" else biome_id
	if BIOMES.has(bid):
		return BIOMES[bid]
	return BIOMES["ruined_forest"]


static func get_difficulty_info(diff_id: String = "") -> Dictionary:
	ensure_initialized()
	var did := selected_difficulty if diff_id == "" else diff_id
	if DIFFICULTIES.has(did):
		return DIFFICULTIES[did]
	return DIFFICULTIES["normal"]


# === PORTAL KEYSTONES (3 INTERDIMENSIONAL KEYS PER WORLD) ===
static func reset_keystones() -> void:
	collected_keystones = {"blood": false, "shadow": false, "astral": false}
	_notify_state()


static func has_keystone(keystone_id: String) -> bool:
	return bool(collected_keystones.get(keystone_id, false))


static func get_collected_keystone_count() -> int:
	var cnt := 0
	for k in KEYSTONE_ORDER:
		if bool(collected_keystones.get(k, false)):
			cnt += 1
	return cnt


static func collect_keystone(keystone_id: String) -> bool:
	ensure_initialized()
	if not PORTAL_KEYSTONES.has(keystone_id):
		return false
	if bool(collected_keystones.get(keystone_id, false)):
		return false
	collected_keystones[keystone_id] = true
	save_to_storage()
	_notify_state()
	_notify_quest()
	return true


static func get_keystone_info(keystone_id: String) -> Dictionary:
	if PORTAL_KEYSTONES.has(keystone_id):
		return PORTAL_KEYSTONES[keystone_id]
	return PORTAL_KEYSTONES["blood"]


# === BESTIARY & ITEM CODEX ===
static func _extract_template_id(item: Dictionary) -> String:
	var raw_id := str(item.get("id", ""))
	for tpl in items_db:
		if tpl is Dictionary:
			var tid := str((tpl as Dictionary).get("id", ""))
			if raw_id == tid or raw_id.begins_with(tid + "_"):
				return tid
	var item_name := str(item.get("name", ""))
	for tpl in items_db:
		if tpl is Dictionary and str((tpl as Dictionary).get("name", "")) == item_name:
			return str((tpl as Dictionary).get("id", ""))
	return raw_id


static func _register_discovered_silent(item: Dictionary) -> void:
	var tid := _extract_template_id(item)
	if tid != "":
		var disc: Dictionary = save_data.get("discoveredItems", {})
		disc[tid] = true
		save_data["discoveredItems"] = disc


static func mark_item_discovered(item: Dictionary) -> void:
	ensure_initialized()
	var tid := _extract_template_id(item)
	if tid == "":
		return
	var disc: Dictionary = save_data.get("discoveredItems", {})
	if not bool(disc.get(tid, false)):
		disc[tid] = true
		save_data["discoveredItems"] = disc
		save_to_storage()


static func is_item_discovered(template_id: String) -> bool:
	ensure_initialized()
	var disc: Dictionary = save_data.get("discoveredItems", {})
	return bool(disc.get(template_id, false))


static func get_discovered_count() -> int:
	ensure_initialized()
	var cnt := 0
	for tpl in items_db:
		if tpl is Dictionary and is_item_discovered(str((tpl as Dictionary).get("id", ""))):
			cnt += 1
	return cnt


static func record_bestiary_kill(species_id: String) -> void:
	ensure_initialized()
	var best: Dictionary = save_data.get("bestiary", {})
	var key := species_id if BESTIARY_DB.has(species_id) else "enemy_skeleton_warrior"
	var entry: Dictionary = best.get(key, {"kills": 0, "claimedTiers": []})
	entry["kills"] = int(entry.get("kills", 0)) + 1
	if not (entry.get("claimedTiers", []) is Array):
		entry["claimedTiers"] = []
	best[key] = entry
	save_data["bestiary"] = best

	var career: Dictionary = get_career_stats()
	career["totalKills"] = int(career.get("totalKills", 0)) + 1
	save_data["career"] = career
	_notify_state()


static func get_bestiary_entry(species_id: String) -> Dictionary:
	ensure_initialized()
	var best: Dictionary = save_data.get("bestiary", {})
	var entry: Dictionary = best.get(species_id, {"kills": 0, "claimedTiers": []})
	if not (entry.get("claimedTiers", []) is Array):
		entry["claimedTiers"] = []
	return entry


static func get_bestiary_damage_bonus(species_id: String) -> float:
	var entry := get_bestiary_entry(species_id)
	var claimed: Array = entry.get("claimedTiers", [])
	return 0.02 * float(claimed.size())


static func claim_bestiary_tier(species_id: String, threshold: int) -> Dictionary:
	ensure_initialized()
	var best: Dictionary = save_data.get("bestiary", {})
	var entry: Dictionary = best.get(species_id, {"kills": 0, "claimedTiers": []})
	var kills := int(entry.get("kills", 0))
	var claimed: Array = entry.get("claimedTiers", [])
	if kills < threshold:
		return {"ok": false, "msg": "Wymagane %d zabójstw (masz %d)." % [threshold, kills]}
	for c in claimed:
		if int(c) == threshold:
			return {"ok": false, "msg": "Nagroda za ten próg została już odebrana."}
	claimed.append(threshold)
	entry["claimedTiers"] = claimed
	best[species_id] = entry
	save_data["bestiary"] = best
	var rubies := int(BESTIARY_REWARDS.get(threshold, 100))
	save_data["rubies"] = int(save_data.get("rubies", 0)) + rubies
	save_to_storage()
	_notify_state()
	return {"ok": true, "rubies": rubies, "msg": "+2% OBR vs gatunek i +%d Rubinów!" % rubies}


# === MOBILE SETTINGS & GRAPHICS QUALITY ===
static func get_settings() -> Dictionary:
	ensure_initialized()
	if not save_data.has("settings") or not (save_data["settings"] is Dictionary):
		save_data["settings"] = _create_default_settings()
	return save_data["settings"]


static func update_setting(key: String, value: Variant, tree: SceneTree = null) -> void:
	var st := get_settings()
	st[key] = value
	save_data["settings"] = st
	save_to_storage()
	if tree:
		apply_settings_to_tree(tree)
	_notify_state()


static func apply_settings_to_tree(tree: SceneTree) -> void:
	if tree == null:
		return
	var st := get_settings()
	var qual := str(st.get("quality", "high"))
	var sfx_vol := clampf(float(st.get("sfxVolume", 0.85)), 0.0, 1.0)
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_volume_db(master_idx, linear_to_db(maxf(0.0001, sfx_vol)))

	var vp := tree.root
	if vp:
		match qual:
			"low":
				vp.scaling_3d_scale = 0.72
			"medium":
				vp.scaling_3d_scale = 0.88
			_:
				vp.scaling_3d_scale = 1.0

	var vfx_scale := 0.45 if qual == "low" else (0.75 if qual == "medium" else 1.0)
	CombatVFX.vfx_quality_scale = vfx_scale

	var root_scene := tree.current_scene
	if root_scene:
		_apply_quality_recursive(root_scene, qual, vfx_scale)


static func _apply_quality_recursive(node: Node, qual: String, vfx_scale: float) -> void:
	if node is DirectionalLight3D:
		(node as DirectionalLight3D).shadow_enabled = (qual != "low")
	elif node is WorldEnvironment and (node as WorldEnvironment).environment != null:
		var env: Environment = (node as WorldEnvironment).environment
		env.volumetric_fog_enabled = (qual != "low")
		env.glow_enabled = (qual != "low")
		env.fog_density = 0.012 if qual == "low" else (0.015 if qual == "medium" else 0.016)
	elif node is GPUParticles3D:
		(node as GPUParticles3D).amount_ratio = vfx_scale
	for ch in node.get_children():
		_apply_quality_recursive(ch, qual, vfx_scale)


# === CAREER RECORDS & SAVE EXPORT / IMPORT ===
static func get_career_stats() -> Dictionary:
	ensure_initialized()
	if not save_data.has("career") or not (save_data["career"] is Dictionary):
		save_data["career"] = _create_default_career()
	return save_data["career"]


static func record_crit_damage(amount: int) -> void:
	var c := get_career_stats()
	if amount > int(c.get("biggestCrit", 0)):
		c["biggestCrit"] = amount
		save_data["career"] = c


static func record_world_wave(world_idx: int, wave_num: int) -> void:
	var c := get_career_stats()
	var changed := false
	if world_idx > int(c.get("highestWorld", 1)):
		c["highestWorld"] = world_idx
		changed = true
	if wave_num > int(c.get("highestWave", 1)):
		c["highestWave"] = wave_num
		changed = true
	if changed:
		save_data["career"] = c
		save_to_storage()
		_notify_state()


static func add_play_time(dt: float) -> void:
	if not _initialized:
		return
	var c := get_career_stats()
	c["playTimeSeconds"] = float(c.get("playTimeSeconds", 0.0)) + dt
	save_data["career"] = c


static func format_play_time() -> String:
	var total := int(float(get_career_stats().get("playTimeSeconds", 0.0)))
	var hrs := floori(float(total) / 3600.0)
	var mins := floori(float(total % 3600) / 60.0)
	var secs := total % 60
	if hrs > 0:
		return "%dh %02dm" % [hrs, mins]
	return "%02dm %02ds" % [mins, secs]


static func export_save_code() -> String:
	ensure_initialized()
	var raw_json := JSON.stringify(save_data)
	return Marshalls.utf8_to_base64(raw_json)


static func import_save_code(code: String) -> Dictionary:
	ensure_initialized()
	var trimmed := code.strip_edges()
	if trimmed == "":
		return {"ok": false, "msg": "Wklej kod zapisu przed importem."}
	var decoded := Marshalls.base64_to_utf8(trimmed)
	if decoded == "":
		return {"ok": false, "msg": "Nieprawidłowy format kodu Base64."}
	var parsed: Variant = JSON.parse_string(decoded)
	if not (parsed is Dictionary) or not (parsed as Dictionary).has("playerName") or not (parsed as Dictionary).has("baseAttributes"):
		return {"ok": false, "msg": "Kod nie zawiera poprawnego zapisu Shadows of Sanctuary."}
	save_data = parsed
	_normalize_save_items()
	recalculate_stats(false)
	save_to_storage()
	return {"ok": true, "msg": "Pomyślnie zaimportowano zapis bohatera %s!" % str(save_data.get("playerName", "VALERIAN"))}


# === AUTO-LOOT COMPANION PET ===
static func get_companion_data() -> Dictionary:
	ensure_initialized()
	if not save_data.has("companion") or not (save_data["companion"] is Dictionary):
		save_data["companion"] = {"id": "spirit_raven", "name": "Kruk Cienia", "level": 1, "active": true}
	return save_data["companion"]


static func get_companion_radius() -> float:
	var comp := get_companion_data()
	var lvl := maxi(1, int(comp.get("level", 1)))
	return 8.0 + float(lvl - 1) * 1.5


static func get_companion_gold_bonus() -> float:
	var comp := get_companion_data()
	var lvl := maxi(1, int(comp.get("level", 1)))
	return 0.10 * float(lvl)


static func get_companion_upgrade_cost() -> int:
	var comp := get_companion_data()
	var lvl := maxi(1, int(comp.get("level", 1)))
	return 150 + (lvl - 1) * 120


static func upgrade_companion() -> Dictionary:
	var comp := get_companion_data()
	var lvl := int(comp.get("level", 1))
	if lvl >= MAX_COMPANION_LEVEL:
		return {"ok": false, "msg": "Towarzysz osiągnął maksymalny poziom (%d)!" % MAX_COMPANION_LEVEL}
	var cost := get_companion_upgrade_cost()
	if not spend_rubies(cost):
		return {"ok": false, "msg": "Za mało Rubinów (wymagane: %d)." % cost}
	comp["level"] = lvl + 1
	save_data["companion"] = comp
	_notify_state()
	save_to_storage()
	return {"ok": true, "msg": "Ulepszono Towarzysza do Poz. %d!" % (lvl + 1)}


static func toggle_companion_active() -> bool:
	var comp := get_companion_data()
	var new_val := not bool(comp.get("active", true))
	comp["active"] = new_val
	save_data["companion"] = comp
	_notify_state()
	save_to_storage()
	return new_val


# === PASSIVE TALENT TREE ===
static func get_talents() -> Dictionary:
	ensure_initialized()
	if not save_data.has("talents") or not (save_data["talents"] is Dictionary):
		save_data["talents"] = {"fury": 0, "bastion": 0, "arcane": 0}
	return save_data["talents"]


static func get_total_talent_points() -> int:
	ensure_initialized()
	return maxi(1, int(save_data.get("level", 1)))


static func get_spent_talent_points() -> int:
	var t := get_talents()
	return int(t.get("fury", 0)) + int(t.get("bastion", 0)) + int(t.get("arcane", 0))


static func get_available_talent_points() -> int:
	return maxi(0, get_total_talent_points() - get_spent_talent_points())


static func spend_talent_point(branch: String) -> String:
	ensure_initialized()
	var t := get_talents()
	if not t.has(branch):
		return "Nieznana gałąź talentu."
	if get_available_talent_points() <= 0:
		return "Brak dostępnych Punktów Talentu (zdobądź kolejny poziom!)."
	var cur := int(t.get(branch, 0))
	if cur >= MAX_TALENT_RANK:
		return "Osiągnięto maksymalną rangę (%d/%d)!" % [MAX_TALENT_RANK, MAX_TALENT_RANK]
	t[branch] = cur + 1
	save_data["talents"] = t
	recalculate_stats(true)
	save_to_storage()
	return "OK"


static func reset_talents() -> void:
	ensure_initialized()
	save_data["talents"] = {"fury": 0, "bastion": 0, "arcane": 0}
	recalculate_stats(true)
	save_to_storage()


# === DAILY BOUNTIES ===
static func get_bounties() -> Array:
	ensure_initialized()
	if not save_data.has("bounties") or not (save_data["bounties"] is Array) or (save_data["bounties"] as Array).is_empty():
		save_data["bounties"] = _create_default_bounties()
	return save_data["bounties"]


static func progress_bounty(bounty_id: String, delta: int = 1) -> void:
	ensure_initialized()
	var list := get_bounties()
	var changed := false
	for b in list:
		if b is Dictionary and str(b.get("id", "")) == bounty_id and not bool(b.get("claimed", false)):
			var cur := int(b.get("progress", 0))
			var tgt := int(b.get("target", 1))
			if cur < tgt:
				b["progress"] = mini(tgt, cur + delta)
				changed = true
	if changed:
		save_data["bounties"] = list
		_notify_state()
		save_to_storage()


static func claim_bounty(bounty_id: String) -> Dictionary:
	ensure_initialized()
	var list := get_bounties()
	for b in list:
		if b is Dictionary and str(b.get("id", "")) == bounty_id:
			if bool(b.get("claimed", false)):
				return {"ok": false, "msg": "Nagroda już odebrana."}
			if int(b.get("progress", 0)) < int(b.get("target", 1)):
				return {"ok": false, "msg": "Zlecenie nieukończone."}
			b["claimed"] = true
			var rub := int(b.get("rubies", 100))
			var sha := int(b.get("shards", 15))
			save_data["rubies"] = int(save_data.get("rubies", 0)) + rub
			save_data["shards"] = int(save_data.get("shards", 0)) + sha
			save_data["bounties"] = list
			_notify_state()
			save_to_storage()
			return {"ok": true, "rubies": rub, "shards": sha, "title": str(b.get("title", ""))}
	return {"ok": false, "msg": "Nie znaleziono zlecenia."}


static func reset_daily_bounties() -> void:
	ensure_initialized()
	save_data["bounties"] = _create_default_bounties()
	_notify_state()
	save_to_storage()


static func reset_quest(title: String, objective: String, target: int) -> void:
	ensure_initialized()
	quest_title = title
	quest_objective = objective
	quest_kills = 0
	quest_target_kills = target
	_notify_quest()


static func register_enemy_kill() -> void:
	ensure_initialized()
	quest_kills = mini(quest_target_kills, quest_kills + 1)
	progress_bounty("kill_enemies", 1)
	_notify_quest()


static func save_to_storage() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(save_data, "\t"))
	f.close()


static func load_from_storage() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if parsed is Dictionary and parsed.has("playerName") and parsed.has("baseAttributes"):
		save_data = parsed
		if not save_data.has("equipped") or not (save_data["equipped"] is Dictionary):
			save_data["equipped"] = {}
		if not save_data.has("backpack") or not (save_data["backpack"] is Array):
			save_data["backpack"] = []
