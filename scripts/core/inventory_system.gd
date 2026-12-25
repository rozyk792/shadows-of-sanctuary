class_name InventorySystem
extends RefCounted

const MAX_BACKPACK_SLOTS := 40 # Grid 5x8
const MAX_UPGRADE_LEVEL := 10
const ROMAN_TIERS := ["I", "II", "III", "IV", "V", "VI"]

static var _icon_cache: Dictionary = {}


static func load_icon_texture(res_path: String) -> Texture2D:
	if res_path == "":
		return null
	if _icon_cache.has(res_path):
		return _icon_cache[res_path]
	var tex: Variant = load(res_path)
	if tex is Texture2D:
		_icon_cache[res_path] = tex
		return tex
	return null


static func get_item_icon_path(item: Dictionary) -> String:
	if item.is_empty():
		return ""
	var raw_icon := str(item.get("icon", ""))
	if raw_icon.begins_with("res://art/icons/") and ResourceLoader.exists(raw_icon):
		return raw_icon

	var id_str := str(item.get("id", "")).to_lower()
	var slot := str(item.get("slot", ""))
	var rarity := str(item.get("rarity", "common"))
	var wtype := str(item.get("weaponType", "")).to_lower()
	var rtype := str(item.get("runeType", "")).to_lower()

	match slot:
		"rune":
			match rtype:
				"flame":
					return "res://art/icons/rune_flame.png"
				"frost":
					return "res://art/icons/rune_frost.png"
				"iron":
					return "res://art/icons/rune_iron.png"
				"lightning":
					return "res://art/icons/rune_lightning.png"
				"vampirism":
					return "res://art/icons/rune_vampirism.png"
				_:
					return "res://art/icons/rune_flame.png"
		"consumable":
			return "res://art/icons/potion_health.png"
		"mainHand":
			if id_str.find("flame") != -1:
				return "res://art/icons/weapon_flame_sword.png"
			if id_str.find("blood") != -1:
				return "res://art/icons/weapon_blood_axe.png"
			if wtype == "axe" or id_str.find("axe") != -1:
				return "res://art/icons/weapon_axe.png"
			if wtype == "hammer" or id_str.find("hammer") != -1:
				return "res://art/icons/weapon_hammer.png"
			if wtype == "greatsword" or id_str.find("greatsword") != -1 or rarity == "epic" or rarity == "legendary":
				return "res://art/icons/weapon_greatsword.png"
			return "res://art/icons/weapon_sword.png"
		"offHand":
			if rarity == "epic" or rarity == "legendary":
				return "res://art/icons/armor_shield_epic.png"
			return "res://art/icons/armor_shield.png"
		"helmet":
			if rarity == "epic" or rarity == "legendary":
				return "res://art/icons/armor_helmet_epic.png"
			return "res://art/icons/armor_helmet.png"
		"chest":
			if rarity == "common":
				return "res://art/icons/armor_chest_common.png"
			return "res://art/icons/armor_chest.png"
		"shoulders":
			return "res://art/icons/armor_shoulders.png"
		"gloves":
			if rarity == "epic" or rarity == "legendary":
				return "res://art/icons/armor_gloves_plate.png"
			return "res://art/icons/armor_gloves.png"
		"boots":
			if rarity == "epic" or rarity == "legendary":
				return "res://art/icons/armor_boots_plate.png"
			return "res://art/icons/armor_boots.png"
		"amulet":
			return "res://art/icons/acc_amulet.png"
		"ring1":
			return "res://art/icons/acc_ring_rare.png"
		"ring2":
			return "res://art/icons/acc_ring_epic.png"
		_:
			return "res://art/icons/weapon_sword.png"


static func get_item_icon_texture(item: Dictionary) -> Texture2D:
	return load_icon_texture(get_item_icon_path(item))


static func get_slot_placeholder_icon(slot_name: String) -> Texture2D:
	match slot_name:
		"helmet":
			return load_icon_texture("res://art/icons/armor_helmet.png")
		"chest":
			return load_icon_texture("res://art/icons/armor_chest.png")
		"shoulders":
			return load_icon_texture("res://art/icons/armor_shoulders.png")
		"gloves":
			return load_icon_texture("res://art/icons/armor_gloves_plate.png")
		"boots":
			return load_icon_texture("res://art/icons/armor_boots_plate.png")
		"mainHand":
			return load_icon_texture("res://art/icons/weapon_greatsword.png")
		"offHand":
			return load_icon_texture("res://art/icons/armor_shield_epic.png")
		"amulet":
			return load_icon_texture("res://art/icons/acc_amulet.png")
		"ring1":
			return load_icon_texture("res://art/icons/acc_ring_rare.png")
		"ring2":
			return load_icon_texture("res://art/icons/acc_ring_epic.png")
		_:
			return null


static func get_display_name(item: Dictionary) -> String:
	var base := str(item.get("name", "Przedmiot"))
	var upg := int(item.get("upgradeLevel", 0))
	if upg > 0:
		return "%s +%d" % [base, upg]
	return base


static func rarity_color(rarity: String) -> Color:
	match rarity:
		"legendary":
			return Color(1.0, 0.68, 0.14) # Gold
		"epic":
			return Color(0.76, 0.38, 1.0) # Purple
		"rare":
			return Color(0.32, 0.7, 1.0) # Blue
		_:
			return Color(0.92, 0.94, 0.96) # White


static func rarity_label_pl(rarity: String) -> String:
	match rarity:
		"legendary":
			return "LEGENDARNY"
		"epic":
			return "EPICKI"
		"rare":
			return "RZADKI"
		_:
			return "ZWYKŁY"


static func add_item_to_backpack(item: Dictionary) -> bool:
	var save := GameStateManager.get_save_data()
	var backpack: Array = save.get("backpack", [])
	if backpack.size() >= MAX_BACKPACK_SLOTS:
		return false
	var normalized := GameStateManager.normalize_item(item.duplicate(true))
	backpack.append(normalized)
	save["backpack"] = backpack
	GameStateManager.mark_item_discovered(normalized)
	GameStateManager.recalculate_stats(true)
	GameStateManager.save_to_storage()
	return true


static func equip_item(backpack_index: int) -> bool:
	var save := GameStateManager.get_save_data()
	var backpack: Array = save.get("backpack", [])
	if backpack_index < 0 or backpack_index >= backpack.size():
		return false
	var item: Dictionary = GameStateManager.normalize_item(backpack[backpack_index])
	var slot := str(item.get("slot", ""))
	if not GameStateManager.is_equipment_slot(slot):
		return false

	var equipped: Dictionary = save.get("equipped", {})
	var currently_equipped = equipped.get(slot, null)

	equipped[slot] = item
	backpack.remove_at(backpack_index)
	if currently_equipped is Dictionary and not currently_equipped.is_empty():
		backpack.append(currently_equipped)

	save["equipped"] = equipped
	save["backpack"] = backpack
	GameStateManager.recalculate_stats(true)
	GameStateManager.save_to_storage()
	return true


static func unequip_slot(slot_name: String) -> bool:
	var save := GameStateManager.get_save_data()
	var equipped: Dictionary = save.get("equipped", {})
	var backpack: Array = save.get("backpack", [])
	if not equipped.has(slot_name) or backpack.size() >= MAX_BACKPACK_SLOTS:
		return false
	var item = equipped[slot_name]
	equipped.erase(slot_name)
	if item is Dictionary:
		backpack.append(item)
	save["equipped"] = equipped
	save["backpack"] = backpack
	GameStateManager.recalculate_stats(true)
	GameStateManager.save_to_storage()
	return true


static func use_consumable(backpack_index: int) -> bool:
	var save := GameStateManager.get_save_data()
	var backpack: Array = save.get("backpack", [])
	if backpack_index < 0 or backpack_index >= backpack.size():
		return false
	var item: Dictionary = backpack[backpack_index]
	if str(item.get("slot", "")) != "consumable":
		return false

	if item.has("healAmount"):
		GameStateManager.modify_hp(int(item["healAmount"]))
	if item.has("manaAmount"):
		GameStateManager.restore_mana(float(item["manaAmount"]))

	backpack.remove_at(backpack_index)
	save["backpack"] = backpack
	GameStateManager.recalculate_stats(true)
	GameStateManager.save_to_storage()
	return true


static func use_first_health_potion() -> bool:
	var save := GameStateManager.get_save_data()
	var backpack: Array = save.get("backpack", [])
	for i in range(backpack.size()):
		var item = backpack[i]
		if item is Dictionary and str(item.get("slot", "")) == "consumable" and item.has("healAmount"):
			return use_consumable(i)
	return false


static func count_health_potions() -> int:
	var save := GameStateManager.get_save_data()
	var backpack: Array = save.get("backpack", [])
	var count := 0
	for item in backpack:
		if item is Dictionary and str(item.get("slot", "")) == "consumable" and item.has("healAmount"):
			count += 1
	return count


static func salvage_item(backpack_index: int) -> int:
	var save := GameStateManager.get_save_data()
	var backpack: Array = save.get("backpack", [])
	if backpack_index < 0 or backpack_index >= backpack.size():
		return 0
	var item: Dictionary = backpack[backpack_index]
	var rarity := str(item.get("rarity", "common"))
	var shards_gained := 18 if rarity == "legendary" else (10 if rarity == "epic" else (5 if rarity == "rare" else 1))
	shards_gained += int(item.get("upgradeLevel", 0)) * 2

	# Return any socketed runes safely before removing the item
	var recovered_runes: Array = item.get("sockets", []).duplicate(true)
	backpack.remove_at(backpack_index)
	for r in recovered_runes:
		if backpack.size() < MAX_BACKPACK_SLOTS:
			backpack.append(r)

	save["shards"] = int(save.get("shards", 0)) + shards_gained
	save["backpack"] = backpack
	GameStateManager.recalculate_stats(true)
	GameStateManager.save_to_storage()
	return shards_gained



static func count_common_items() -> int:
	var save := GameStateManager.get_save_data()
	var backpack: Array = save.get("backpack", [])
	var count := 0
	for item in backpack:
		if item is Dictionary and str(item.get("rarity", "common")) == "common" and str(item.get("slot", "")) != "consumable":
			count += 1
	return count


# Salvage every common (white) gear piece at once; potions are kept.
# Returns {"count": items salvaged, "shards": shards gained}.
static func salvage_all_common() -> Dictionary:
	var save := GameStateManager.get_save_data()
	var backpack: Array = save.get("backpack", [])
	var kept: Array = []
	var count := 0
	var shards_gained := 0
	for item in backpack:
		if item is Dictionary and str(item.get("rarity", "common")) == "common" and str(item.get("slot", "")) != "consumable":
			count += 1
			shards_gained += 1 + int(item.get("upgradeLevel", 0)) * 2
			for r in item.get("sockets", []):
				kept.append(r)
		else:
			kept.append(item)
	if count == 0:
		return {"count": 0, "shards": 0}
	save["backpack"] = kept
	save["shards"] = int(save.get("shards", 0)) + shards_gained
	GameStateManager.recalculate_stats(true)
	GameStateManager.save_to_storage()
	return {"count": count, "shards": shards_gained}

static func sell_item(backpack_index: int) -> int:
	var save := GameStateManager.get_save_data()
	var backpack: Array = save.get("backpack", [])
	if backpack_index < 0 or backpack_index >= backpack.size():
		return 0
	var item: Dictionary = backpack[backpack_index]
	var price := int(item.get("sellPrice", 10)) + int(item.get("upgradeLevel", 0)) * 120
	save["gold"] = int(save.get("gold", 0)) + price
	backpack.remove_at(backpack_index)
	save["backpack"] = backpack
	GameStateManager.recalculate_stats(true)
	GameStateManager.save_to_storage()
	return price


# === SOCKET SYSTEM ===
static func _get_target_item(is_equipped: bool, key: Variant) -> Dictionary:
	var save := GameStateManager.get_save_data()
	if is_equipped:
		var eq: Dictionary = save.get("equipped", {})
		if eq.has(str(key)) and eq[str(key)] is Dictionary:
			return GameStateManager.normalize_item(eq[str(key)])
	else:
		var bp: Array = save.get("backpack", [])
		var idx := int(key)
		if idx >= 0 and idx < bp.size() and bp[idx] is Dictionary:
			return GameStateManager.normalize_item(bp[idx])
	return {}


static func socket_rune(target_is_equipped: bool, target_key: Variant, rune_backpack_index: int) -> String:
	var target := _get_target_item(target_is_equipped, target_key)
	if target.is_empty():
		return "Nie wybrano przedmiotu."
	var slot := str(target.get("slot", ""))
	if not GameStateManager.is_equipment_slot(slot):
		return "Runy można osadzać tylko w broni i zbroi."

	var max_socks := int(target.get("maxSockets", 0))
	var sockets: Array = target.get("sockets", [])
	if max_socks <= 0:
		return "Zwykłe przedmioty nie mają gniazd na runy."
	if sockets.size() >= max_socks:
		return "Wszystkie gniazda (%d/%d) są już zajęte." % [sockets.size(), max_socks]

	var save := GameStateManager.get_save_data()
	var bp: Array = save.get("backpack", [])
	if rune_backpack_index < 0 or rune_backpack_index >= bp.size():
		return "Nieprawidłowa runa."
	var rune: Dictionary = bp[rune_backpack_index]
	if str(rune.get("slot", "")) != "rune":
		return "Wybrany przedmiot nie jest runą."

	sockets.append(rune.duplicate(true))
	target["sockets"] = sockets
	bp.remove_at(rune_backpack_index)
	save["backpack"] = bp

	GameStateManager.recalculate_stats(true)
	GameStateManager.save_to_storage()
	return "OK"


static func get_unsocket_cost(rune: Dictionary) -> int:
	return 150 * maxi(1, int(rune.get("runeTier", 1)))


static func unsocket_rune(target_is_equipped: bool, target_key: Variant, socket_index: int) -> String:
	var target := _get_target_item(target_is_equipped, target_key)
	if target.is_empty():
		return "Nie wybrano przedmiotu."
	var sockets: Array = target.get("sockets", [])
	if socket_index < 0 or socket_index >= sockets.size():
		return "Nieprawidłowe gniazdo."
	var save := GameStateManager.get_save_data()
	var bp: Array = save.get("backpack", [])
	if bp.size() >= MAX_BACKPACK_SLOTS:
		return "Brak miejsca w plecaku na wyjętą runę!"

	var rune: Dictionary = sockets[socket_index]
	var cost := get_unsocket_cost(rune)
	if not GameStateManager.spend_gold(cost):
		return "Za mało złota (wymagane: %d)." % cost

	sockets.remove_at(socket_index)
	target["sockets"] = sockets
	bp.append(rune)
	save["backpack"] = bp
	GameStateManager.recalculate_stats(true)
	GameStateManager.save_to_storage()
	return "OK"


# === BLACKSMITH UPGRADE SYSTEM (+0 to +10, +12% per level) ===
static func get_upgrade_cost(item: Dictionary) -> Dictionary:
	var lvl := int(item.get("upgradeLevel", 0))
	var rarity := str(item.get("rarity", "common"))
	var rar_mult := 1.6 if rarity == "legendary" else (1.3 if rarity == "epic" else (1.1 if rarity == "rare" else 1.0))
	return {
		"gold": int(round(250.0 * float(lvl + 1) * rar_mult)),
		"shards": int(round((2.0 + float(lvl) * 2.0) * rar_mult)),
	}


static func upgrade_item(target_is_equipped: bool, target_key: Variant) -> String:
	var target := _get_target_item(target_is_equipped, target_key)
	if target.is_empty():
		return "Wybierz broń lub element zbroi."
	if not GameStateManager.is_equipment_slot(str(target.get("slot", ""))):
		return "Można ulepszać tylko broń i pancerz."

	var lvl := int(target.get("upgradeLevel", 0))
	if lvl >= MAX_UPGRADE_LEVEL:
		return "Przedmiot osiągnął maksymalny poziom (+%d)!" % MAX_UPGRADE_LEVEL

	var cost := get_upgrade_cost(target)
	if not GameStateManager.spend_resources(int(cost["gold"]), int(cost["shards"])):
		return "Brak surowców! Wymagane: %d złota i %d odłamków." % [int(cost["gold"]), int(cost["shards"])]

	target["upgradeLevel"] = lvl + 1
	GameStateManager.progress_bounty("upgrade_item", 1)
	GameStateManager.recalculate_stats(true)
	GameStateManager.save_to_storage()
	return "OK"


# === RUNE FUSION (3 identical runes -> 1 higher tier rune) ===
static func get_fusable_rune_groups() -> Array:
	var save := GameStateManager.get_save_data()
	var bp: Array = save.get("backpack", [])
	var counts: Dictionary = {} # "type|tier" -> {runeType, runeTier, sample, indices}
	for i in range(bp.size()):
		var it = bp[i]
		if not (it is Dictionary) or str(it.get("slot", "")) != "rune":
			continue
		var rtype := str(it.get("runeType", ""))
		var rtier := int(it.get("runeTier", 1))
		if rtype == "" or rtier >= 5:
			continue
		var key := "%s|%d" % [rtype, rtier]
		if not counts.has(key):
			counts[key] = {"runeType": rtype, "runeTier": rtier, "sample": it, "indices": []}
		(counts[key]["indices"] as Array).append(i)

	var result: Array = []
	for k in counts.keys():
		result.append(counts[k])
	return result


static func fuse_runes(rune_type: String, rune_tier: int) -> Dictionary:
	if rune_tier >= 5:
		return {"ok": false, "msg": "Osiągnięto maksymalny krąg runy (V)!"}
	var save := GameStateManager.get_save_data()
	var bp: Array = save.get("backpack", [])
	var matching_indices: Array[int] = []
	var sample: Dictionary = {}

	for i in range(bp.size()):
		var it = bp[i]
		if it is Dictionary and str(it.get("slot", "")) == "rune":
			if str(it.get("runeType", "")) == rune_type and int(it.get("runeTier", 1)) == rune_tier:
				matching_indices.append(i)
				if sample.is_empty():
					sample = it.duplicate(true)
				if matching_indices.size() == 3:
					break

	if matching_indices.size() < 3:
		return {"ok": false, "msg": "Potrzeba 3 identycznych run tego samego kręgu!"}

	# Remove 3 source runes from highest index down
	matching_indices.sort()
	for j in range(matching_indices.size() - 1, -1, -1):
		bp.remove_at(matching_indices[j])

	var next_tier := rune_tier + 1
	var roman: String = ROMAN_TIERS[mini(next_tier - 1, ROMAN_TIERS.size() - 1)]
	var base_name := str(sample.get("runeBaseName", "Runa"))
	var fused := sample.duplicate(true)
	fused["id"] = "rune_%s_%d_%d" % [rune_type, next_tier, Time.get_ticks_msec()]
	fused["runeTier"] = next_tier
	fused["name"] = "%s %s" % [base_name, roman]
	fused["rarity"] = "legendary" if next_tier >= 3 else "epic"
	fused["sellPrice"] = int(round(float(sample.get("sellPrice", 220)) * 2.4))

	# Scale rune bonuses by +65% per tier!
	var new_mods: Array = []
	for mod in sample.get("modifiers", []):
		if mod is Dictionary:
			var nm: Dictionary = (mod as Dictionary).duplicate(true)
			var st := str(nm.get("stat", ""))
			var v := float(nm.get("value", 0.0)) * 1.65
			if st == "critChance" or st == "attackSpeed" or st == "lifeSteal" or st == "slowChance":
				nm["value"] = snappedf(v, 0.01)
			else:
				nm["value"] = int(round(v))
			new_mods.append(nm)
	fused["modifiers"] = new_mods

	bp.append(fused)
	save["backpack"] = bp
	GameStateManager.recalculate_stats(true)
	GameStateManager.save_to_storage()
	return {"ok": true, "item": fused, "msg": "Połączono w: %s!" % str(fused["name"])}
