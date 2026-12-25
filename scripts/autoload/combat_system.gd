class_name CombatSystem
extends RefCounted

static var _damage_handlers: Array[Callable] = []
static var _notice_handlers: Array[Callable] = []
static var _loot_handlers: Array[Callable] = []
static var _loot_collected_handlers: Array[Callable] = []


static func on_floating_damage(cb: Callable) -> void:
	if not _damage_handlers.has(cb):
		_damage_handlers.append(cb)


static func off_floating_damage(cb: Callable) -> void:
	_damage_handlers.erase(cb)


static func on_floating_notice(cb: Callable) -> void:
	if not _notice_handlers.has(cb):
		_notice_handlers.append(cb)


static func off_floating_notice(cb: Callable) -> void:
	_notice_handlers.erase(cb)


static func on_loot_dropped(cb: Callable) -> void:
	if not _loot_handlers.has(cb):
		_loot_handlers.append(cb)


static func off_loot_dropped(cb: Callable) -> void:
	_loot_handlers.erase(cb)


static func on_loot_collected(cb: Callable) -> void:
	if not _loot_collected_handlers.has(cb):
		_loot_collected_handlers.append(cb)


static func off_loot_collected(cb: Callable) -> void:
	_loot_collected_handlers.erase(cb)


static func calculate_damage(
	attacker_stats: Dictionary,
	target_armor: float,
	skill_multiplier: float = 1.0,
	element: String = "physical"
) -> Dictionary:
	var variance := randf_range(0.9, 1.1)
	var raw := float(attacker_stats.get("baseDamage", 50)) * skill_multiplier * variance

	var crit_chance := float(attacker_stats.get("critChance", 0.05))
	var crit_mult := float(attacker_stats.get("critMultiplier", 1.75))
	var is_crit := randf() < crit_chance
	if is_crit:
		raw *= crit_mult

	var mitigation := (target_armor / (target_armor + 450.0)) if element == "physical" else 0.08
	var final_damage := maxi(1, int(round(raw * (1.0 - mitigation))))

	return {
		"amount": final_damage,
		"isCrit": is_crit,
	}


static func apply_player_attack_to_targets(
	player_stats: Dictionary,
	targets: Array,
	skill_multiplier: float = 1.0,
	element: String = "physical"
) -> int:
	var hit_count := 0
	var total_damage_dealt := 0
	var weapon_elem := str(player_stats.get("weaponElement", ""))
	var eff_element := element
	if eff_element == "physical" and (weapon_elem == "fire" or weapon_elem == "cold" or weapon_elem == "lightning"):
		eff_element = weapon_elem
	var slow_chance := float(player_stats.get("slowChance", 0.0))

	for target in targets:
		if not is_instance_valid(target):
			continue
		if target.get("is_dead"):
			continue
		var target_armor := float(target.get("armor"))
		var species_mult := 1.0
		if target.has_method("get_bestiary_species_id"):
			var sp_id: String = str(target.call("get_bestiary_species_id"))
			species_mult += GameStateManager.get_bestiary_damage_bonus(sp_id)
			var binfo: Dictionary = GameStateManager.BESTIARY_DB.get(sp_id, {})
			if str(binfo.get("weakElement", "")) == eff_element and eff_element != "physical":
				species_mult += 0.20

		var res := calculate_damage(player_stats, target_armor, skill_multiplier * species_mult, eff_element)
		var amount: int = res["amount"]
		var is_crit: bool = res["isCrit"]
		if is_crit:
			GameStateManager.record_crit_damage(amount)
			if bool(GameStateManager.get_settings().get("haptics", true)):
				Input.vibrate_handheld(45)
		if target.has_method("take_damage"):
			target.take_damage(amount, is_crit, eff_element)
		if slow_chance > 0.0 and randf() < slow_chance and target.has_method("apply_slow"):
			target.apply_slow(2.6, 0.55)
		var pos: Vector3 = target.global_position + Vector3(0.0, 1.9, 0.0)
		emit_floating_damage(pos, amount, is_crit, eff_element)
		total_damage_dealt += amount
		hit_count += 1

	# Vampirism Rune life-steal heal on hit!
	var life_steal := float(player_stats.get("lifeSteal", 0.0))
	if total_damage_dealt > 0 and life_steal > 0.0:
		var heal := maxi(1, int(round(float(total_damage_dealt) * life_steal)))
		GameStateManager.modify_hp(heal)
		if not targets.is_empty() and is_instance_valid(targets[0]):
			emit_floating_notice(targets[0].global_position + Vector3(0.0, 2.4, 0.0), "+%d HP" % heal, Color(0.28, 0.96, 0.48))

	return hit_count


static func emit_floating_damage(world_pos: Vector3, amount: int, is_crit: bool, element: String) -> void:
	for i in range(_damage_handlers.size() - 1, -1, -1):
		var cb: Callable = _damage_handlers[i]
		if cb.is_valid():
			cb.call(world_pos, amount, is_crit, element)
		else:
			_damage_handlers.remove_at(i)


static func emit_floating_notice(world_pos: Vector3, text: String, color: Color) -> void:
	for i in range(_notice_handlers.size() - 1, -1, -1):
		var cb: Callable = _notice_handlers[i]
		if cb.is_valid():
			cb.call(world_pos, text, color)
		else:
			_notice_handlers.remove_at(i)


static func emit_loot_drop(world_pos: Vector3, gold: int, item: Dictionary) -> void:
	for i in range(_loot_handlers.size() - 1, -1, -1):
		var cb: Callable = _loot_handlers[i]
		if cb.is_valid():
			cb.call(world_pos, gold, item)
		else:
			_loot_handlers.remove_at(i)


static func emit_loot_collected(gold: int, item: Dictionary) -> void:
	for i in range(_loot_collected_handlers.size() - 1, -1, -1):
		var cb: Callable = _loot_collected_handlers[i]
		if cb.is_valid():
			cb.call(gold, item)
		else:
			_loot_collected_handlers.remove_at(i)
